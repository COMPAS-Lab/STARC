//Uncommented to support synthesis in Vivado
`include "defs.sv"
import defs::*;

module decode
# (
    ADDR_WIDTH = 64,
    INST_WIDTH = 32,
    DATA_WIDTH = 64,
    REG_ADDR_WIDTH = 5
) (
    input clk,
    input reset,

    input  logic [ADDR_WIDTH-1:0] stackptr,
    
    // from fetch
    input [INST_WIDTH-1:0] if_inst,
    input [ADDR_WIDTH-1:0] if_pc,

    // from write back
    input [DATA_WIDTH-1:0] wb_data,
    input regname_t        wb_addr,
    input                  wb_en,

    // to writeback for ecall
    output  logic [DATA_WIDTH-1:0] id_ecall_a7,
    output  logic [DATA_WIDTH-1:0] id_ecall_a0,
    output  logic [DATA_WIDTH-1:0] id_ecall_a1,
    output  logic [DATA_WIDTH-1:0] id_ecall_a2,
    output  logic [DATA_WIDTH-1:0] id_ecall_a3,
    output  logic [DATA_WIDTH-1:0] id_ecall_a4,
    output  logic [DATA_WIDTH-1:0] id_ecall_a5,
    output  logic [DATA_WIDTH-1:0] id_ecall_a6,

    // ID/EX reg
    output logic [ADDR_WIDTH-1:0] id_pc,
    output opcode_t               id_opcode,
    output logic [2:0]            id_func3,
    output regname_t              id_rs1_addr,
    output regname_t              id_rs2_addr,
    
    output alu_t                  id_alu,
    output logic [DATA_WIDTH-1:0] id_rs1,
    output logic [DATA_WIDTH-1:0] id_rs2,

    output logic                  id_wb_en,
    output regname_t              id_wb_addr,

    output logic                  id_mem_wr_en,
	output logic				  id_mem_flush,
    output logic [DATA_WIDTH-1:0] id_mem_src_data,

    output logic [ADDR_WIDTH-1:0] id_jmp_offset,

    output logic [INST_WIDTH-1:0] id_inst,
    
    // halts
    input logic                   wb_ecall_flush,
    input logic                   ex_do_jmp,
    input logic                   mem_halt,
    input logic                   npu_halt,
    input logic                   hzrd_halt,

    input if_end_sim,
    input wb_end_sim,
    output logic id_end_sim
);

    // variables
    opcode_t opcode;
    func3_arith_t func3;
    func3_system_t func3_sys;
    logic [6:0] func7;
    regname_t rs1_addr, rs2_addr, rd_addr;
    alu_t alu_func, temp_func;
    logic [DATA_WIDTH-1:0] rs1_data_rf, rs2_data_rf;
    logic [DATA_WIDTH-1:0] rs1_data, rs2_data;
    logic [DATA_WIDTH-1:0] immdiate;
    logic reg_wr_en, mem_wr_en, flush;
    logic [DATA_WIDTH-1:0] mem_src_data;
    logic [ADDR_WIDTH-1:0] jmp_offset;
    logic is_jmp;

    // reg file instansiation
    regfile #(
        .ADDR_WIDTH(ADDR_WIDTH),
        .DATA_WIDTH(DATA_WIDTH),
	.REG_ADDR_WIDTH(REG_ADDR_WIDTH)
    ) reg_inst (
        .clk(clk),
        .reset(reset),
        .stackptr(stackptr),
       
        .ecall_a7(id_ecall_a7),
        .ecall_a0(id_ecall_a0),
        .ecall_a1(id_ecall_a1),
        .ecall_a2(id_ecall_a2),
        .ecall_a3(id_ecall_a3),
        .ecall_a4(id_ecall_a4),
        .ecall_a5(id_ecall_a5),
        .ecall_a6(id_ecall_a6),

        .r_addr1(rs1_addr[REG_ADDR_WIDTH-1:0]),
        .r_data1(rs1_data_rf),

        .r_addr2(rs2_addr[REG_ADDR_WIDTH-1:0]),
        .r_data2(rs2_data_rf),

        .wr_en(wb_en),
        .w_addr(wb_addr[REG_ADDR_WIDTH-1:0]),
        .w_data(wb_data),

        .wb_end_sim(wb_end_sim)
    );


    // divide instruction
    // Changes to support synthesis on Vivado
    // -- enumeration typecasting done on assignment operations
    assign opcode     = opcode_t'(if_inst[6:0]);   
    assign func3      = func3_arith_t'(if_inst[14:12]);
    assign func3_sys  = func3_system_t'(if_inst[14:12]);
    assign func7      = if_inst[31:25];
    assign rs1_addr   = regname_t'(if_inst[19:15]);
    assign rs2_addr   = regname_t'(if_inst[24:20]);
    assign rd_addr    = regname_t'(if_inst[11:7]);

    // decode inst
    always_comb begin
        alu_func = alu_t'(0);
        temp_func = alu_t'(0);
        rs1_data = 0;
        rs2_data = 0;
        reg_wr_en = 0;
        mem_wr_en = 0;
		flush = 0;
        mem_src_data = 0;
        id_rs1_addr = zero;
        id_rs2_addr = zero;
        is_jmp = 0;
	jmp_offset = 0;  //Inferred latch removed

        case (opcode)
            OP_IMM: begin
                if ((func3 == SLL) || (func3 == SRL)) begin
                    alu_func = alu_t'({1'b0, func7[5], func3[2:0]});
                    rs2_data = {{(DATA_WIDTH-6){1'b0}}, if_inst[25:20]};
                end
                else begin
                    alu_func = alu_t'({2'b00, func3[2:0]});
                    rs2_data = {{(DATA_WIDTH-12){if_inst[31]}}, if_inst[31:20]};
                end
                rs1_data = rs1_data_rf;
                reg_wr_en = 1;
                
                id_rs1_addr = rs1_addr;
            end

            OP: begin
                alu_func = alu_t'({func7[0], func7[5], func3[2:0]});
                rs1_data = rs1_data_rf;
                rs2_data = rs2_data_rf;
                reg_wr_en = 1;
                
                id_rs1_addr = rs1_addr;
                id_rs2_addr = rs2_addr;
            end
            
            
            NPU_REG_IMM: begin
                alu_func = alu_t'({2'b00, func3[2:0]});
                rs1_data = rs1_data_rf;
                rs2_data = rs2_data_rf;
                
                mem_src_data = {{(DATA_WIDTH-12){1'b0}}, if_inst[31:25], if_inst[11:7]}; //store the immediate from NPU opcode
                
                id_rs1_addr = rs1_addr;
                id_rs2_addr = rs2_addr;
            end
            
            

            OP_IMM_32: begin
                if ((func3 == SLL) || (func3 == SRL)) begin
                    alu_func = alu_t'({1'b0, func7[5], func3[2:0]});
                    rs2_data = {{(DATA_WIDTH-5){1'b0}}, if_inst[24:20]};
                end
                else begin
                    alu_func = alu_t'({2'b00, func3[2:0]});
                    rs2_data = {{(DATA_WIDTH-12){if_inst[31]}}, if_inst[31:20]};
                end
                rs1_data = rs1_data_rf;
                reg_wr_en = 1;
                
                id_rs1_addr = rs1_addr;
            end

            OP_32: begin
                alu_func = alu_t'({func7[0], func7[5], func3[2:0]});
                rs1_data = rs1_data_rf;
                rs2_data = rs2_data_rf;
                reg_wr_en = 1;
                
                id_rs1_addr = rs1_addr;
                id_rs2_addr = rs2_addr;
            end

            LUI: begin
                alu_func = ALU_ADD;
                rs1_data = 0;
                rs2_data = {{(DATA_WIDTH-32){if_inst[31]}}, if_inst[31:12], 12'h000};
                reg_wr_en = 1;
            end

            AUIPC: begin
                alu_func = ALU_ADD;
                rs1_data = if_pc;
                rs2_data = {{(DATA_WIDTH-32){if_inst[31]}}, if_inst[31:12], 12'h000};
                reg_wr_en = 1;
            end
            
            JAL: begin
                jmp_offset = {{(DATA_WIDTH-21){if_inst[31]}}, if_inst[31], 
                              if_inst[19:12], if_inst[20], if_inst[30:21], 1'b0};
                reg_wr_en = 1;
                is_jmp = 1;
            end
			
			TRAP: begin
                is_jmp = 1;
            end
			
			RET: begin
                is_jmp = 1;
            end
            
            JALR: begin
                rs1_data = rs1_data_rf;
                jmp_offset = {{(DATA_WIDTH-12){if_inst[31]}}, if_inst[31:20]};
                reg_wr_en = 1;
                is_jmp = 1;
                
                id_rs1_addr = rs1_addr;
            end
           
            BRANCH: begin
                rs1_data = rs1_data_rf;
                rs2_data = rs2_data_rf;
                jmp_offset = {{(DATA_WIDTH-13){if_inst[31]}}, if_inst[31], if_inst[7], 
                              if_inst[30:25], if_inst[11:8], 1'b0};
                is_jmp = 1;

                id_rs1_addr = rs1_addr;
                id_rs2_addr = rs2_addr;
            end

            LOAD: begin
                alu_func = ALU_ADD;
                rs1_data = rs1_data_rf;
                rs2_data = {{(DATA_WIDTH-12){if_inst[31]}}, if_inst[31:20]};
                reg_wr_en = 1;
                
                id_rs1_addr = rs1_addr;
            end

            STORE: begin
                alu_func = ALU_ADD;
                rs1_data = rs1_data_rf;
                rs2_data = {{(DATA_WIDTH-12){if_inst[31]}}, if_inst[31:25], if_inst[11:7]};
                mem_wr_en = 1;
                mem_src_data = rs2_data_rf;
                
                id_rs1_addr = rs1_addr;
                id_rs2_addr = rs2_addr;
            end

            SYSTEM: begin
                if ((func3_sys == CSRRWI) || (func3_sys == CSRRSI) || (func3_sys == CSRRCI)) begin
					rs1_data = {{(DATA_WIDTH-5){1'b0}}, if_inst[19:15]};
				end else begin
					rs1_data = rs1_data_rf;
				end
                reg_wr_en = 1;

                id_rs1_addr = rs1_addr;
                id_rs2_addr = zero;
            end

            MISC_MEM: begin
				id_rs2_addr = zero;
				if(func3 == 3'b010) begin
					alu_func = ALU_ADD;
					rs1_data = rs1_data_rf;
					id_rs1_addr = rs1_addr;
					if(if_inst[31:20] == 12'b000000000010) begin //cbo.flush from Base Cache Management Extensions
						flush = 1;
					end
				end else begin
					id_rs1_addr = zero;
				end
            end

            default:
                if ((opcode != NOP_INT) && (!ex_do_jmp)) begin
                    $display("unknown instruction: %x @ %x", if_inst, if_pc);
                end
        endcase
    end

    // ID/EX pipe
    // Updated for Vivado synthesis
    // --enum type data assigned with enum type constants
    always_ff @(posedge clk) begin
        if (reset) begin
            id_pc <= 0;
            id_alu <= ALU_ADD;
            id_rs1 <= 0;
            id_rs2 <= 0;
            id_opcode <= NOP_INT;
            id_func3 <= 0;
            id_wb_en <= 0;
            id_wb_addr <= zero;
            id_mem_wr_en <= 0;
			id_mem_flush <= 0;
            id_mem_src_data <= 0;
            id_jmp_offset <= 0;
            id_end_sim <= 0;
			id_inst    <= {INST_WIDTH{1'b0}};
        end
        else begin
            if (wb_ecall_flush) begin
                id_pc <= id_pc;
                id_alu <= ALU_ADD;
                id_rs1 <= 0;
                id_rs2 <= 0;
                id_opcode <= NOP_INT;
                id_func3 <= 0;
                id_wb_en <= 0;
                id_wb_addr <= zero;
                id_mem_wr_en <= 0;
				id_mem_flush <= 0;
                id_mem_src_data <= 0;
                id_jmp_offset <= 0;
                id_end_sim <= 0;
            end
            else if (!mem_halt && !hzrd_halt && !ex_do_jmp && !wb_ecall_flush && !npu_halt) begin
                id_pc <= if_pc;
                id_alu <= alu_func;
                id_rs1 <= rs1_data;
                id_rs2 <= rs2_data;
                id_opcode <= opcode;
                id_func3 <= func3;
                id_wb_en <= reg_wr_en;
                id_wb_addr <= rd_addr;
                id_mem_wr_en <= mem_wr_en;
				id_mem_flush <= flush;
                id_mem_src_data <= mem_src_data;
                id_jmp_offset <= jmp_offset;
                id_end_sim <= if_end_sim;
				id_inst <= if_inst;
            end
            else if (mem_halt || npu_halt) begin
                id_pc <= id_pc;
                id_alu <= id_alu;
                id_rs1 <= id_rs1;
                id_rs2 <= id_rs2;
                id_opcode <= id_opcode;
                id_func3 <= id_func3;
                id_wb_en <= id_wb_en;
                id_wb_addr <= id_wb_addr;
                id_mem_wr_en <= id_mem_wr_en;
				id_mem_flush <= id_mem_flush;
                id_mem_src_data <= id_mem_src_data;
                id_jmp_offset <= id_jmp_offset;
                id_end_sim <= id_end_sim;
				id_inst <= id_inst;
            end
            else if (hzrd_halt || ex_do_jmp) begin
                id_pc <= id_pc;
                id_alu <= ALU_ADD;
                id_rs1 <= 0;
                id_rs2 <= 0;
                id_opcode <= NOP_INT;
                id_func3 <= 0;
                id_wb_en <= 0;
                id_wb_addr <= zero;
                id_mem_wr_en <= 0;
				id_mem_flush <= 0;
                id_mem_src_data <= 0;
                id_jmp_offset <= 0;
                id_end_sim <= 0;
            end
            else begin
                id_pc <= id_pc;
                id_alu <= id_alu;
                id_rs1 <= id_rs1;
                id_rs2 <= id_rs2;
                id_opcode <= id_opcode;
                id_func3 <= id_func3;
                id_wb_en <= id_wb_en;
                id_wb_addr <= id_wb_addr;
                id_mem_wr_en <= id_mem_wr_en;
				id_mem_flush <= id_mem_flush;
                id_mem_src_data <= id_mem_src_data;
                id_jmp_offset <= id_jmp_offset;
                id_end_sim <= id_end_sim;
            end
        end
   end

endmodule
