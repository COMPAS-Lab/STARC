`include "Sysbus.defs"

module write_back
#(
    DATA_WIDTH = 64,
    ADDR_WIDTH = 64,
    INST_WIDTH = 32
) (
    input clk,
    input reset,

    /* from wb stage */
    input logic [ADDR_WIDTH-1:0] mem_pc,
    input opcode_t               mem_opcode,
    input logic [DATA_WIDTH-1:0] mem_data,
    input regname_t              mem_reg_addr,
    input logic                  mem_reg_en,
    
    input logic                  mem_npu_inst,
    input logic [139:0]          mem_npu_inst_packet,
    input func3_system_t [2:0]   mem_npu_func3,

    /* to write back stage */
    output logic [DATA_WIDTH-1:0] wb_data,
    output regname_t              wb_reg_addr,
    output logic                  wb_reg_en,

    /* to NPU */
    output logic                  wb_npu_inst,
    output logic [127:0]          wb_npu_inst_packet,
    input logic                   npu_fifo_full,
    
    /* to DataMover */
    output logic                  wb_dm_inst,
    output logic [127:0]          wb_dm_inst_packet,
    input logic                   dm_fifo_full,
    

    /* for ecall */
    input  logic [DATA_WIDTH-1:0] id_ecall_a7,
    input  logic [DATA_WIDTH-1:0] id_ecall_a0,
    input  logic [DATA_WIDTH-1:0] id_ecall_a1,
    input  logic [DATA_WIDTH-1:0] id_ecall_a2,
    input  logic [DATA_WIDTH-1:0] id_ecall_a3,
    input  logic [DATA_WIDTH-1:0] id_ecall_a4,
    input  logic [DATA_WIDTH-1:0] id_ecall_a5,
    input  logic [DATA_WIDTH-1:0] id_ecall_a6,
    output logic                  wb_ecall_flush,
    output logic [ADDR_WIDTH-1:0] wb_ecall_pc,

    input logic mem_end_sim,
    output logic wb_end_sim,
    
    output logic npu_halt
);
    logic [DATA_WIDTH-1:0] wb_data_dummy;
    logic wb_wr_en_dummy;
    regname_t wb_addr_dummy;
    logic [4:0] rd_addr_dummy;

    assign rd_addr_dummy = mem_reg_addr;

    always_comb begin
        wb_data_dummy = mem_data;
        wb_addr_dummy = mem_reg_addr;
        wb_wr_en_dummy = mem_reg_en;
        wb_ecall_flush = 0;
        wb_ecall_pc = 0;
        
	// inst[11:8] or rd_addr[4:1] == 'b1000 refers to CSR user space
	// thus no need to perform ecall for user space CSR accesses
        if (mem_opcode == SYSTEM && (rd_addr_dummy[4:1] != 4'b1000)) begin
	`ifndef VIVADO_SYNTH_EN
         do_ecall(id_ecall_a7, id_ecall_a0, id_ecall_a1, 
                 id_ecall_a2, id_ecall_a3, id_ecall_a4, 
                 id_ecall_a5, id_ecall_a6, wb_data_dummy);
        
           wb_wr_en_dummy = 1;
           wb_addr_dummy = a0;
            
           wb_ecall_flush = 1;
           wb_ecall_pc = mem_pc + 4;
    `endif
        end
    end

    always_comb begin
        wb_data = wb_data_dummy;
        wb_reg_addr = wb_addr_dummy;
        wb_reg_en = (wb_addr_dummy == 0) ? 0 : wb_wr_en_dummy;
        wb_end_sim = mem_end_sim;
        wb_npu_inst_packet = mem_npu_inst_packet[127:0];
        wb_dm_inst_packet = mem_npu_inst_packet[127:0];

        case (mem_npu_func3)
            NPU_OP: begin
                wb_npu_inst = mem_npu_inst;
                npu_halt = npu_fifo_full && mem_npu_inst; // When valid and fifo is full
                wb_dm_inst = 0;
            end
            
            DM_OP : begin
                wb_dm_inst = mem_npu_inst;
                npu_halt = dm_fifo_full && mem_npu_inst; // When valid and fifo is full
                wb_npu_inst = 0;
            end
            
            default : begin
                wb_dm_inst = 0;
                npu_halt = 0;
                wb_npu_inst = 0;
            end   
        endcase   
    end

endmodule
