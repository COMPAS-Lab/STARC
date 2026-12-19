//Uncommented to support synthesis in Vivado
`include "defs.sv"
import defs::*;

module execute
#(
    ADDR_WIDTH = 64,
    INST_WIDTH = 32,
    DATA_WIDTH = 64,
    CSR_ADDR_WIDTH = 12
) (
    input clk,
    input reset,

    // from id stage
    input logic [ADDR_WIDTH-1:0] id_pc,

    input alu_t                  id_alu,
    input opcode_t               id_opcode,
    input logic [2:0]            id_func3,
    input logic [DATA_WIDTH-1:0] id_rs1,
    input logic [DATA_WIDTH-1:0] id_rs2,
    input logic                  id_is64w,

    input logic                  id_mem_wr_en,
	input logic					 id_mem_flush,
    input logic [DATA_WIDTH-1:0] id_mem_src_data,

    input logic [ADDR_WIDTH-1:0] id_jmp_offset,

    input logic                  id_wb_en,
    input regname_t              id_wb_addr,
    
    input logic                  id_npu_inst, // if the curr_inst is NPU inst
    input [INST_WIDTH-1:0]       id_inst,

    // to mem stage
    output logic [ADDR_WIDTH-1:0] ex_pc,
    output opcode_t               ex_opcode,
    output logic [2:0]            ex_func3,
    output logic [DATA_WIDTH-1:0] ex_data,
    output regname_t              ex_reg_addr,
    output logic                  ex_reg_en,
    output logic                  ex_mem_wr_en,
	output logic                  ex_mem_flush,
    output logic [DATA_WIDTH-1:0] ex_mem_src_data,
    output logic                  ex_npu_inst, 
    output logic [139:0]          ex_npu_inst_packet,

    // to fetch stage
    output logic                  ex_do_jmp,
    output logic [ADDR_WIDTH-1:0] ex_next_pc,

    input logic                  ex_do_jmp_prev,
    input logic                  mem_halt,
    input logic                  wb_ecall_flush,

    input logic                  npu_halt,

    output logic [CSR_ADDR_WIDTH-1:0] csr_addr,
    output logic                      csr_en,
    output logic                      csr_ren,
    input logic [DATA_WIDTH-1:0]      csr_rdata,

    input id_end_sim,
    output logic ex_end_sim
);

    // variables
    logic [DATA_WIDTH-1:0] result;
	logic [DATA_WIDTH-1:0] temp_data;
    logic [DATA_WIDTH*2-1:0] mul_result;
    logic [ADDR_WIDTH-1:0] next_pc;
    logic is_jal, do_jmp, is_trap;
    logic [DATA_WIDTH-1:0]  int_csr_rdata;
    logic                   int_csr_en;
    logic [DATA_WIDTH-1:0] machine_trap_csr [15:0]; //0x300 - 0x307 & 0x340 - 0x347
    logic [DATA_WIDTH-1:0]  cycle_count; //0xC00
    logic [DATA_WIDTH-1:0]  int_csr_wdata;
    logic                   int_csr_wen;

    // 32-bit (*W) instructions use the low word of rs1 and a 5-bit shift amount
    logic is_word_op;
    logic [5:0] shamt;
    assign is_word_op = (id_opcode == OP_32) || (id_opcode == OP_IMM_32);
    assign shamt = is_word_op ? {1'b0, id_rs2[4:0]} : id_rs2[5:0];

    // ALU function
    always_comb begin
        result = 0;
        case(id_alu)
            ALU_ADD:  result = id_rs1 + id_rs2;
            ALU_SUB:  result = id_rs1 - id_rs2;
            ALU_AND:  result = id_rs1 & id_rs2;
            ALU_OR:   result = id_rs1 | id_rs2;
            ALU_XOR:  result = id_rs1 ^ id_rs2;
            ALU_SLT:  result = ($signed(id_rs1) < $signed(id_rs2)) ? 1 : 0;
            ALU_SLTU: result = (id_rs1 < id_rs2) ? 1 : 0;
            ALU_SLL:  result = id_rs1 << shamt;
            ALU_SRL:  result = is_word_op ? (id_rs1[31:0] >> shamt) : (id_rs1 >> shamt);
            ALU_SRA: begin
                // Separate statements, since mixing in an unsigned operand would make >>> a logical shift
                if (is_word_op)
                    result = $signed(id_rs1[31:0]) >>> shamt;
                else
                    result = $signed(id_rs1) >>> shamt;
            end
			ALU_MUL:  begin 
                mul_result = id_rs1 * id_rs2;
                result = mul_result[DATA_WIDTH-1:0];
            end
            ALU_MULH: begin 
                mul_result = $signed(id_rs1) * $signed(id_rs2);
                result = mul_result[DATA_WIDTH*2-1:DATA_WIDTH];
            end
            ALU_MULHU: begin 
                mul_result = $unsigned(id_rs1) * $unsigned(id_rs2);
                result = mul_result[DATA_WIDTH*2-1:DATA_WIDTH];
            end
            ALU_MULHSU: begin 
                mul_result = $signed(id_rs1) * $unsigned(id_rs2);
                result = mul_result[DATA_WIDTH*2-1:DATA_WIDTH];
            end
			ALU_DIV: $display("Unsupported Division instruction: %x @ %x", id_inst, ex_pc);
			ALU_DIVU: $display("Unsupported Division instruction: %x @ %x", id_inst, ex_pc);
			ALU_REM:  $display("Unsupported Division instruction: %x @ %x", id_inst, ex_pc);
			ALU_REMU: $display("Unsupported Division instruction: %x @ %x", id_inst, ex_pc);
			
			// Limitation: DIV, DIVU, REM and REMU are not implemented, in order to meet timing.
			// Supporting them would require dedicated divider IP.
        endcase

        if (is_word_op) begin
            result[DATA_WIDTH-1:32] = {(DATA_WIDTH-32){result[31]}};
        end
    end

    always_comb begin
        next_pc = id_pc + 4;
        is_jal = 0;
		is_trap = 0;
        do_jmp = 0;
        csr_en = 1'b0;
        int_csr_en = 1'b0;
        csr_addr = {(CSR_ADDR_WIDTH){1'b0}};
        int_csr_rdata = {(DATA_WIDTH){1'b0}};
        int_csr_wdata = {(DATA_WIDTH){1'b0}};
		temp_data = {(DATA_WIDTH){1'b0}};
        csr_ren = 1'b0;
        int_csr_wen = 1'b0;

        if (id_opcode == TRAP) begin
			temp_data = machine_trap_csr[5];
            next_pc[31:0] = temp_data[31:0]; //jump to TRAP inst
			is_trap = 1;
            do_jmp = 1;
        end
		else if (id_opcode == RET) begin
			temp_data = machine_trap_csr[9];
            next_pc[31:0] = temp_data[31:0] + 4; //return from TRAP
            do_jmp = 1;
        end
        else if (id_opcode == JAL) begin
            next_pc[31:0] = id_pc[31:0] + id_jmp_offset[31:0];
            is_jal = 1;
            do_jmp = 1;
        end
        else if (id_opcode == JALR) begin
            next_pc[31:0] = id_rs1[31:0] + id_jmp_offset[31:0];
            next_pc[0] = 0;
            is_jal = 1;
            do_jmp = 1;
        end
        else if (id_opcode == BRANCH) begin  //Procedural Assignment in always_comb not allowed
            next_pc[31:0] = id_pc[31:0] + id_jmp_offset[31:0];
            if (id_func3 == 'b000)
                 do_jmp = (id_rs1 == id_rs2); 
            else if (id_func3 == 'b001)
                 do_jmp = (id_rs1 != id_rs2); 
            else if (id_func3 == 'b100)
                 do_jmp = ($signed(id_rs1) < $signed(id_rs2)); 
            else if (id_func3 == 'b101)
                 do_jmp = ($signed(id_rs1) >= $signed(id_rs2)); 
            else if (id_func3 == 'b110) 
                 do_jmp = (id_rs1 < id_rs2); 
            else if (id_func3 == 'b111)
                 do_jmp = (id_rs1 >= id_rs2);
        end
	else if (id_opcode == SYSTEM) begin
        csr_addr = id_inst[31:20];
        if (id_inst[31:26] == 6'b111111) begin //CSR to the NPU registers
            if ((id_func3 == 'b001) || (id_func3 == 'b101)) begin // CSRRW
                csr_en = 1'b1;
                if (id_wb_addr != zero)
                    csr_ren = 1'b1;
            end
            else if (id_func3 == 'b010) begin // CSRRS
                csr_en = 1'b1;
                csr_ren = 1'b1;
            end
            else if (id_func3 == 'b011) begin // CSRRC
                csr_en = 1'b1;
                csr_ren = 1'b1;
            end
            else if (id_func3 == 'b110) begin // CSRRSI
                csr_en = 1'b1;
                csr_ren = 1'b1;
            end
            else if (id_func3 == 'b111) begin // CSRRCI
                csr_en = 1'b1;
                csr_ren = 1'b1;
            end
        end 
        else begin //internal csr
            if (id_inst[31:28] == 4'b0011) begin
                int_csr_rdata = machine_trap_csr[{csr_addr[6], csr_addr[2:0]}];
            end
            if (id_inst[31:24] == 8'b11000000) begin
                int_csr_rdata = cycle_count;
            end
            if ((id_func3 == 'b001) || (id_func3 == 'b101)) begin // CSRRW
                int_csr_en = 1'b1;
                int_csr_wdata = id_rs1;
                int_csr_wen = 1'b1;
            end
            else if (id_func3 == 'b010) begin // CSRRS
                int_csr_en = 1'b1;
                int_csr_wdata = id_rs1 | int_csr_rdata;
                if (id_inst[19:15] != 5'b0) // If rs1 != zero
                    int_csr_wen = 1'b1;
            end
            else if (id_func3 == 'b011) begin // CSRRC
                int_csr_en = 1'b1;
                int_csr_wdata = id_rs1 & (~int_csr_rdata);
                if (id_inst[19:15] != 5'b0) // If rs1 != zero
                    int_csr_wen = 1'b1;
            end
            else if (id_func3 == 'b110) begin // CSRRSI
                int_csr_en = 1'b1;
                int_csr_wdata = id_rs1 | int_csr_rdata;
                if (id_rs1 != {(DATA_WIDTH){1'b0}})
                    int_csr_wen = 1'b1;
            end
            else if (id_func3 == 'b111) begin // CSRRCI
                int_csr_en = 1'b1;
                int_csr_wdata = id_rs1 & (~int_csr_rdata);
                if (id_rs1 != {(DATA_WIDTH){1'b0}})
                    int_csr_wen = 1'b1;
            end
        end
	end
    end

    //Updated for Vivado synthesis.
    //--enum type data assigned with enum type constant
    always_ff @(posedge clk) begin
        if (reset) begin
            ex_pc <= 0;
            cycle_count <= 0;
            ex_opcode <= NOP_INT;
            ex_func3 <= 0;
            ex_data <= 0;
            ex_reg_addr <= zero;
            ex_reg_en <= 0;
            ex_mem_wr_en <= 0;
			ex_mem_flush <= 0;
            ex_next_pc <= 0;
            ex_do_jmp <= 0;
            ex_mem_src_data <= 0;
            ex_end_sim <= 0;
			ex_npu_inst <= 0;
			ex_npu_inst_packet <= 0;
            for(int i = 0; i < 16; i++) begin //This is the Opcode set of CSRs (RO to proc)
               machine_trap_csr[i] <= 'd0;
            end
        end
        else begin
            cycle_count <= cycle_count + 1;
            if (wb_ecall_flush) begin
                ex_pc <= 0;
                ex_opcode <= NOP_INT;
                ex_func3 <= 0;
                ex_data <= 0;
                ex_reg_addr <= zero;
                ex_reg_en <= 0;
                ex_mem_wr_en <= 0;
				ex_mem_flush <=0;
                ex_next_pc <= 0;
                ex_do_jmp <= 0;
                ex_mem_src_data <= 0;
                ex_end_sim <= 0;
                ex_npu_inst <= 1'b0;
                ex_npu_inst_packet <= 0;
            end
            else if (!mem_halt && !ex_do_jmp_prev && !wb_ecall_flush && !npu_halt) begin
                ex_pc <= id_pc;
                ex_opcode <= id_opcode;
                ex_func3 <= id_func3;
                ex_data <= (is_jal) ? (id_pc + 4) : ( (int_csr_en) ? int_csr_rdata : ( (csr_en) ? csr_rdata : result));
                ex_reg_addr <= id_wb_addr;
                ex_reg_en <= id_wb_en;
                ex_mem_wr_en <= id_mem_wr_en;
				ex_mem_flush <= id_mem_flush;
                ex_mem_src_data <= id_mem_src_data;
                ex_next_pc <= next_pc;
                ex_do_jmp <= do_jmp;
                ex_end_sim <= id_end_sim;
				if(is_trap) begin
					machine_trap_csr[9] <= id_pc[31:0];
					machine_trap_csr[10] <= 32'h20;
				end				
                if(int_csr_wen) begin
                    if((id_inst[31:28] == 4'b0011) && (csr_addr[11:7] == 5'b00110) && (csr_addr[5:3] == 3'b000)) begin //machine trap csr
                        machine_trap_csr[{csr_addr[6], csr_addr[2:0]}] <= int_csr_wdata;
                    end
                end
      			if (id_opcode == NPU_REG_IMM) begin
					ex_npu_inst_packet[63:0]  <= id_rs1[63:0];
					ex_npu_inst_packet[139:76] <= id_rs2[63:0];
                    ex_npu_inst_packet[75:64] <= id_mem_src_data[11:0];
                    ex_npu_inst               <= 1'b1;
                end else begin
                    ex_npu_inst_packet <= 0;
                    ex_npu_inst   <= 1'b0;
				end
            end
            else if (ex_do_jmp_prev) begin
                ex_pc <= 0;
                ex_opcode <= NOP_INT;
                ex_func3 <= 0;
                ex_data <= 0;
                ex_reg_addr <= zero;
                ex_reg_en <= 0;
                ex_mem_wr_en <= 0;
				ex_mem_flush <= 0;
                ex_next_pc <= 0;
                ex_do_jmp <= 0;
                ex_mem_src_data <= 0;
                ex_end_sim <= 0;
                ex_npu_inst <= 1'b0;
                ex_npu_inst_packet <= 0;
            end
            else begin
                ex_pc <= ex_pc;
                ex_opcode <= ex_opcode;
                ex_func3 <= ex_func3;
                ex_data <= ex_data;
                ex_reg_addr <= ex_reg_addr;
                ex_reg_en <= ex_reg_en;
                ex_mem_wr_en <= ex_mem_wr_en;
				ex_mem_flush <= ex_mem_flush;
                ex_mem_src_data <= ex_mem_src_data;
                ex_next_pc <= ex_next_pc;
                ex_do_jmp <= ex_do_jmp;
                ex_end_sim <= ex_end_sim;
                ex_npu_inst <= ex_npu_inst;
                ex_npu_inst_packet <= ex_npu_inst_packet;
            end
        end
    end

endmodule

