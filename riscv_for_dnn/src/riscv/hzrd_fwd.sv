`include "defs.sv"
import defs::*;

module hzrd_fwd
# (
    DATA_WIDTH = 64,
    INST_WIDTH = 32
) (
   input regname_t                 id_rs1_addr,
   input regname_t                 id_rs2_addr,

   input regname_t                 ex_rd_addr,
   input logic                     ex_wb_en,
   input regname_t                 mem_rd_addr,
   input logic                     mem_wb_en,
   input regname_t                 wb_rd_addr,
   input logic                     wb_wb_en,

   output logic                    hzrd_halt
);

    always_comb begin
       hzrd_halt = 0;

       if ((id_rs1_addr != zero) && (((id_rs1_addr == ex_rd_addr) && (ex_wb_en)) || 
                                     ((id_rs1_addr == mem_rd_addr) && (mem_wb_en)) || 
                                     ((id_rs1_addr == wb_rd_addr) && (wb_wb_en))))
           hzrd_halt = 1;

       if ((id_rs2_addr != zero) && (((id_rs2_addr == ex_rd_addr) && (ex_wb_en)) || 
                                     ((id_rs2_addr == mem_rd_addr) && (mem_wb_en)) ||
                                     ((id_rs2_addr == wb_rd_addr) && (wb_wb_en))))
           hzrd_halt = 1;

    end

endmodule

