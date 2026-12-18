#include <sys/ioctl.h>
#include <fcntl.h>
#include <unistd.h>
#include <stdint.h>
#include <sys/stat.h>

#include <iostream>
#include <vector>
#include <array>
#include <string>
#include <exception>
#include <chrono>

#include "riscv_npu_device.h"

// Override at build time, e.g. cmake -DREADELF_PATH=... -DSTARC_WEIGHTS_DIR=...
#ifndef READELF_PATH
#define READELF_PATH        "riscv64-unknown-elf-readelf"
#endif
#define RUNTIME_DIR         "../../runtime"
#define STARC_BINARY        RUNTIME_DIR "/build/starc/run"
#ifndef STARC_WEIGHTS_DIR
#define STARC_WEIGHTS_DIR   "../../compiled-models"
#endif
#define STARC_IR            "tosa"
#define STARC_MODEL         "bert"
#define STARC_WEIGHTS       STARC_WEIGHTS_DIR "/" STARC_MODEL "/" STARC_IR "/weights.bin"

// Must match IDENTITY_SIZE / IDENTITY_LOC in runtime/src/hardware/starc/hw.h
constexpr size_t   IDENTITY_SIZE = 1000;
constexpr uint64_t IDENTITY_ADDR = 0x40000000;

struct LoadSegment {
    size_t offset;
    size_t vaddr;
    size_t filesz;
    size_t memsz;
};

int MLISA_Test(int weight_start, int weight_len);
std::string execute_command(std::string command);
std::vector<std::string> split_string(const std::string& s, const std::string& delimiter);

int main(int argc, char *argv[]) {
    try {
        std::cout << "Binary path: " << STARC_BINARY << std::endl;
        std::cout << "Weight path: " << STARC_WEIGHTS << std::endl;

        std::string res = execute_command(
            READELF_PATH " -W -S " STARC_BINARY " | grep .weights"
            " | awk '{ sub(/^0+/, \"\", $4); print $4 }'");
        if (res.empty()) {
            throw std::runtime_error("Failed to get weight start address");
        }
        int weight_start = std::stoi(res, nullptr, 16);

        res = execute_command(
            READELF_PATH " -W -S " STARC_BINARY " | grep .weights"
            " | awk '{ sub(/^0+/, \"\", $6); print $6 }'");
        if (res.empty()) {
            throw std::runtime_error("Failed to get weight length");
        }
        int weight_length = std::stoi(res, nullptr, 16);

        return MLISA_Test(weight_start, weight_length);
    }
    catch (std::exception &e) {
        std::cerr << "Exception: " << e.what() << std::endl;
        return 1;
    }
}

int MLISA_Test(int weight_start, int weight_len) {
    constexpr int STATUS_ADDR = 0x7FFF0000;
    constexpr int EXEC_BEGIN = 0x48751000; (void)EXEC_BEGIN;
    constexpr int TIME_STOP = 0x48751001;
    constexpr int EXEC_STOP = 0x48751002;
    constexpr int FORWARD_BEGIN = 0x48751003;
    constexpr int FORWARD_DONE = 0x48751004; (void)FORWARD_DONE;
    constexpr int REPLAY_BEGIN = 0x48751005;
    constexpr int REPLAY_DONE = 0x48751006;
    const int TIMEOUT_SECONDS = 50;
    const int N_BATCHES = 1;
    const int SEQ_LEN = 256;
    const int W_WIDTH = 768;
    const int TOTAL_OUTPUT_BYTES = N_BATCHES * SEQ_LEN * W_WIDTH * sizeof(int);

    std::printf("MLISA Test: weight_start=0x%X, weight_len=0x%X\n", weight_start, weight_len);
    Riscv_NPU_device NPU_device("/dev/compas-fpga");
    NPU_device.end_exec();

    for(int i = 0; i < 0x1000; i++) {
        NPU_device.init_fixed_data(524288, i*0x00080000, 0);
    }

    std::string res = execute_command(READELF_PATH " -W -l " STARC_BINARY);
    if (res.empty()) {
        throw std::runtime_error("Failed to get program headers");
    }

    auto parse_val = [](const std::string& str) -> size_t {
        return str.find("0x") == 0 ? std::stoul(str, nullptr, 16) : std::stoul(str);
    };

    std::vector<LoadSegment> segments;

    for (const auto& line : split_string(res, "\n")) {
        if (line.find("LOAD") == std::string::npos) {
            continue;
        }
        auto tokens = split_string(line, " ");
        if (tokens.size() < 6) {
            continue;
        }
        LoadSegment seg;
        seg.offset = parse_val(tokens[1]);
        seg.vaddr  = parse_val(tokens[2]);
        seg.filesz = parse_val(tokens[4]);
        seg.memsz  = parse_val(tokens[5]);
        segments.push_back(seg);
        std::printf("[SEG-PARSE] Found: offset=0x%lx, vaddr=0x%lx, filesz=0x%lx, memsz=0x%lx\n",
                    seg.offset, seg.vaddr, seg.filesz, seg.memsz);
    }

    for (const auto& seg : segments) {
        std::printf("Loading segment: offset=0x%lx, vaddr=0x%lx, filesz=0x%lx, memsz=0x%lx\n",
                    seg.offset, seg.vaddr, seg.filesz, seg.memsz);
        if (seg.filesz > 0) {
            NPU_device.init_riscv_data(seg.filesz, seg.vaddr, STARC_BINARY, seg.offset);
        }
        if (seg.memsz > seg.filesz) {
            size_t bss_addr = seg.vaddr + seg.filesz;
            size_t bss_size = seg.memsz - seg.filesz;
            if (bss_addr + bss_size <= 0x80000000ULL) {
                std::printf("  Skipping BSS zero (pre-zeroed): %lu bytes at 0x%lx\n", bss_size, bss_addr);
                continue;
            }
            size_t chunk_size = 1024 * 1024;
            std::printf("  Zeroing BSS: %lu bytes at 0x%lx\n", bss_size, bss_addr);
            while (bss_size > 0) {
                size_t init_size = std::min(chunk_size, bss_size);
                NPU_device.init_fixed_data(init_size, bss_addr, 0);
                bss_addr += init_size;
                bss_size -= init_size;
            }
        }
    }

    res = execute_command(READELF_PATH " -h " STARC_BINARY " | grep 'Entry point' | awk '{ print $4 }'");
    if (res.empty()) {
        throw std::runtime_error("Failed to get entry point");
    }
    size_t prog_start = std::stoul(res, nullptr, 16);
    std::printf("Program entry point at: 0x%lx\n", prog_start);

    std::vector<float> identity(IDENTITY_SIZE * IDENTITY_SIZE, 0.0f);
    for (size_t i = 0; i < IDENTITY_SIZE; i++) {
        identity[i * IDENTITY_SIZE + i] = 1.0f;
    }
    NPU_device.init_riscv_buffer(identity.data(), identity.size() * sizeof(float), IDENTITY_ADDR);
    NPU_device.init_riscv_data(weight_len, weight_start, STARC_WEIGHTS);

    using clock = std::chrono::steady_clock;
    using ms_t = std::chrono::duration<double, std::milli>;

    constexpr int POLL_US = 1000;
    constexpr int PRINT_INTERVAL_MS = 250;

    enum Phase { INIT, FORWARD, BETWEEN, REPLAY, DONE };

    Phase phase = INIT;
    unsigned int status = 0;
    unsigned int prev_status = 0;
    double t_forward_start = 0, t_forward_end = 0;
    double t_replay_start = 0, t_replay_end = 0;

    auto t_start = clock::now();
    auto t_timeout = t_start + std::chrono::seconds(TIMEOUT_SECONDS);
    auto t_last_print = t_start;

    auto elapsed_ms = [&]() {
        return std::chrono::duration_cast<ms_t>(clock::now() - t_start).count();
    };

    auto end_forward = [&](double now_ms) {
        if (phase == FORWARD) {
            t_forward_end = now_ms;
            std::printf("[HOST] Forward pass done at %.1f ms (forward: %.1f ms)\n",
                now_ms, t_forward_end - t_forward_start);
            phase = BETWEEN;
        }
    };

    NPU_device.begin_exec(prog_start);
    std::printf("[HOST] Execution started\n");

    while (status != EXEC_STOP && clock::now() < t_timeout) {
        usleep(POLL_US);
        status = NPU_device.check_riscv_status(STATUS_ADDR);

        auto now = clock::now();
        bool state_changed = (status != prev_status);
        bool print_due = std::chrono::duration_cast<ms_t>(now - t_last_print).count() >= PRINT_INTERVAL_MS;

        if (state_changed) {
            double now_ms = elapsed_ms();

            switch (status) {
            case FORWARD_BEGIN:
                t_forward_start = now_ms;
                phase = FORWARD;
                std::printf("[HOST] Forward pass started at %.1f ms\n", now_ms);
                break;
            case TIME_STOP:
                end_forward(now_ms);
                break;
            case REPLAY_BEGIN:
                end_forward(now_ms);
                t_replay_start = now_ms;
                phase = REPLAY;
                std::printf("[HOST] Replay started at %.1f ms\n", now_ms);
                break;
            case REPLAY_DONE:
                t_replay_end = now_ms;
                phase = DONE;
                std::printf("[HOST] Replay done at %.1f ms (replay: %.1f ms)\n",
                    now_ms, t_replay_end - t_replay_start);
                break;
            default:
                std::printf("[HOST] Status: %08x at %.1f ms\n", status, now_ms);
                break;
            }
            t_last_print = now;
        }
        else if (print_due) {
            std::printf("[HOST] Status: %08x at %.1f ms\n", status, elapsed_ms());
            t_last_print = now;
        }

        prev_status = status;
    }

    double elapsed_total = elapsed_ms();
    usleep(5000000);

    if (status == EXEC_STOP) {
        std::printf("[HOST] Execution finished at %.1f ms\n", elapsed_total);
    }
    else {
        std::printf("[HOST] TIMEOUT after %.1f ms (last status: %08x)\n", elapsed_total, status);
    }

    std::printf("\n[HOST] === Timing Summary ===\n");
    if (phase >= BETWEEN) {
        std::printf("[HOST] Forward pass: %.1f ms\n", t_forward_end - t_forward_start);
    }
    if (phase >= DONE) {
        std::printf("[HOST] Replay:       %.1f ms\n", t_replay_end - t_replay_start);
        std::printf("[HOST] Speedup:      %.2fx\n",
            (t_forward_end - t_forward_start) / (t_replay_end - t_replay_start));
    }
    std::printf("[HOST] Total:        %.1f ms\n", elapsed_total);

    constexpr uint64_t OUTPUT_ADDR = 0x3e000000;
    uint32_t output_aligned = (TOTAL_OUTPUT_BYTES + 63) & ~63;
    char* output_buf = new char[output_aligned];
    NPU_device.read_raw(OUTPUT_ADDR, output_aligned, output_buf);
    float* output_floats = (float*)output_buf;

    FILE* fout = fopen(STARC_MODEL ".res", "w");
    if (fout) {
        for (int b = 0; b < N_BATCHES; b++) {
            std::fprintf(fout, "Batch %d:\n", b);
            for (int s = 0; s < SEQ_LEN; s++) {
                std::fprintf(fout, "  Seq %d: [", s);
                int base = (b * SEQ_LEN + s) * W_WIDTH;
                for (int v = 0; v < W_WIDTH; v++) {
                    std::fprintf(fout, "%f", output_floats[base + v]);
                    if (v + 1 < W_WIDTH) std::fprintf(fout, ", ");
                }
                std::fprintf(fout, "]\n");
            }
            std::fprintf(fout, "\n");
        }
        fclose(fout);
        std::printf("[HOST] Output saved to %s.res (%d floats)\n",
            STARC_MODEL, N_BATCHES * SEQ_LEN * W_WIDTH);
    }
    delete[] output_buf;

    constexpr uint64_t BUF_ADDR = 0x78000000;
    constexpr int RECORD_SIZE = 64;
    constexpr int HDR_SIZE = 64;

    uint32_t hdr[HDR_SIZE / sizeof(uint32_t)];
    NPU_device.read_raw(BUF_ADDR, HDR_SIZE, hdr);
    uint32_t magic = hdr[0], count = hdr[1];
    std::printf("\n[HOST] === Broadcast Dump ===\n");
    std::printf("[HOST] magic=0x%08x count=%u\n", magic, count);

    if (magic == 0x42435354 && count > 0 && count <= 4096) {
        const char* type_names[] = {
            "MATMUL", "CONV", "MUL", "ADD", "LD", "ST", "RESHAPE", "GATHER", "TRANSPOSE",
            "LAYERNORM", "SOFTMAX", "GELU", "TILE", "SLICE", "CONCAT", "COS", "SIN", "NEG", "SILU",
            "RMSNORM"
        };

        FILE* f = fopen("bcast_dump_starc.log", "w");

        for (uint32_t i = 0; i < count; i++) {
            uint64_t rec_addr = BUF_ADDR + HDR_SIZE + (uint64_t)i * RECORD_SIZE;
            uint32_t rec[RECORD_SIZE / sizeof(uint32_t)];
            NPU_device.read_raw(rec_addr, RECORD_SIZE, rec);

            uint32_t inst_idx = rec[1];
            uint32_t data_offset = rec[2];
            uint32_t total_elems = rec[3];
            uint32_t type = rec[4];
            uint32_t shape_n = rec[5];
            const char* tname = type < 20 ? type_names[type] : "UNKNOWN";

            std::fprintf(f, "%u %s (", inst_idx, tname);
            for (uint32_t d = 0; d < shape_n && d < 4; d++) {
                if (d > 0) std::fprintf(f, "x");
                std::fprintf(f, "%u", rec[6 + d]);
            }
            std::fprintf(f, "): [");

            if (data_offset != 0 && total_elems > 0) {
                uint64_t data_addr = BUF_ADDR + (uint64_t)data_offset;
                uint32_t bytes = total_elems * 4;
                uint32_t aligned = (bytes + 255) & ~255;
                char* tensor = new char[aligned];
                NPU_device.read_raw(data_addr, aligned, tensor);
                float* fdata = (float*)tensor;
                for (uint32_t j = 0; j < total_elems; j++) {
                    if (j > 0) std::fprintf(f, ", ");
                    std::fprintf(f, "%f", fdata[j]);
                }
                std::printf("[HOST]   [%u] inst=%u %s (%ux%ux%ux%u) elems=%u first=[%.4f, %.4f, %.4f, %.4f]\n",
                    i, inst_idx, tname, rec[6], rec[7], rec[8], rec[9], total_elems,
                    fdata[0], fdata[1], fdata[2], fdata[3]);
                delete[] tensor;
            }
            std::fprintf(f, "]\n");
        }

        fclose(f);
        std::printf("[HOST] Saved %u records to bcast_dump_starc.log\n", count);
    }

    std::printf("[HOST] Calling end_exec...\n");
    NPU_device.end_exec();
    std::printf("[HOST] end_exec completed, exiting\n");
    return 0;
}

std::vector<std::string> split_string(const std::string& s, const std::string& delimiter) {
    std::vector<std::string> tokens;
    size_t start = 0;
    size_t end = s.find(delimiter);

    while (end != std::string::npos) {
        tokens.push_back(s.substr(start, end - start));
        start = end + delimiter.length();
        end = s.find(delimiter, start);
    }
    tokens.push_back(s.substr(start));

    for (auto it = tokens.begin(); it != tokens.end(); ) {
        if (it->empty()) {
            it = tokens.erase(it);
        }
        else {
            ++it;
        }
    }
    return tokens;
}

std::string execute_command(std::string command) {
    std::array<char, 256> buffer;
    std::string result;
    FILE* pipe = popen(command.c_str(), "r");

    if (!pipe) {
        std::cerr << "Failed to run command: " << command << std::endl;
        return std::string("");
    }

    while (fgets(buffer.data(), buffer.size(), pipe) != nullptr) {
        result += buffer.data();
    }
    pclose(pipe);

    while (!result.empty() && result.back() != '\n') {
        result.pop_back();
    }

    return result;
}
