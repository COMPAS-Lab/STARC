`include "Sysbus.defs"
`include "defs.sv"

import defs::*;

module riscv_top
#(
  TAG_WIDTH = 13,
  ADDR_WIDTH = 64,
  INST_WIDTH = 32,
  DATA_WIDTH = 64,
  STRB_WIDTH = DATA_WIDTH/8,
  ID_WIDTH = 13,
  CSR_ADDR_WIDTH = 12
)
(
  input  clk,
         reset,
         hz32768timer,
  input  [63:0] mtime,

  // 64-bit addresses of the program entry point and initial stack pointer
  input  [ADDR_WIDTH-1:0] entry,
  input  [ADDR_WIDTH-1:0] stackptr,
  input  [ADDR_WIDTH-1:0] satp,
  
  // AXI interface to the bus
  output  wire [ID_WIDTH-1:0]     m_axi_awid,
  output  wire [ADDR_WIDTH-1:0]   m_axi_awaddr,
  output  wire [7:0]              m_axi_awlen,
  output  wire [2:0]              m_axi_awsize,
  output  wire [1:0]              m_axi_awburst,
  output  wire                    m_axi_awlock,
  output  wire [3:0]              m_axi_awcache,
  output  wire [2:0]              m_axi_awprot,
  output  wire                    m_axi_awvalid,
  input   wire                    m_axi_awready,

  output  wire [DATA_WIDTH-1:0]   m_axi_wdata,
  output  wire [STRB_WIDTH-1:0]   m_axi_wstrb,
  output  wire                    m_axi_wlast,
  output  wire                    m_axi_wvalid,
  input   wire                    m_axi_wready,

  input   wire [ID_WIDTH-1:0]     m_axi_bid,
  input   wire [1:0]              m_axi_bresp,
  input   wire                    m_axi_bvalid,
  output  wire                    m_axi_bready,

  output  wire [ID_WIDTH-1:0]     m_axi_arid,
  output  wire [ADDR_WIDTH-1:0]   m_axi_araddr,
  output  wire [7:0]              m_axi_arlen,
  output  wire [2:0]              m_axi_arsize,
  output  wire [1:0]              m_axi_arburst,
  output  wire                    m_axi_arlock,
  output  wire [3:0]              m_axi_arcache,
  output  wire [2:0]              m_axi_arprot,
  output  wire                    m_axi_arvalid,
  input   wire                    m_axi_arready,

  input   wire [ID_WIDTH-1:0]     m_axi_rid,
  input   wire [DATA_WIDTH-1:0]   m_axi_rdata,
  input   wire [1:0]              m_axi_rresp,
  input   wire                    m_axi_rlast,
  input   wire                    m_axi_rvalid,
  output  wire                    m_axi_rready,

  input   wire                    m_axi_acvalid,
  output  wire                    m_axi_acready,
  input   wire [ADDR_WIDTH-1:0]   m_axi_acaddr,
  input   wire [3:0]              m_axi_acsnoop,


  // NPU Intruction Interface
  output logic                    npu_inst_valid,
  output logic [127:0]            npu_inst_data,
  input  logic                    npu_inst_ready,
  
  // DataMover Intruction Interface
  output logic                    datamover_inst_valid,
  output logic [127:0]            datamover_inst_data,
  input  logic                    datamover_inst_ready,

  // CSR Interface
  output logic [CSR_ADDR_WIDTH-1:0] csr_addr,
  output logic                      csr_en,
  output logic                      csr_ren,
  input logic [DATA_WIDTH-1:0]      csr_rdata

);

  logic [ADDR_WIDTH-1:0] if_pc, id_pc, ex_pc, mem_pc;
  logic [INST_WIDTH-1:0] if_inst;
  opcode_t id_opcode, ex_opcode, mem_opcode;
  logic [2:0] id_func3, ex_func3, mem_npu_func3;
  alu_t id_alu;
  logic [DATA_WIDTH-1:0] id_rs1, id_rs2;
  logic id_is64w;       
  regname_t id_wb_addr, ex_reg_addr, mem_reg_addr, wb_reg_addr;
  logic [DATA_WIDTH-1:0] ex_data, mem_data, wb_data;
  logic id_wb_en, ex_reg_en, mem_reg_en, wb_reg_en;
  logic if_end_sim, id_end_sim, ex_end_sim, mem_end_sim, wb_end_sim;
  regname_t id_rs1_addr, id_rs2_addr;
  logic hzrd_halt;
  logic ex_do_jmp;
  logic [ADDR_WIDTH-1:0] ex_next_pc, id_jmp_offset;
  logic [DATA_WIDTH-1:0] id_mem_src_data, ex_mem_src_data;
  logic [DATA_WIDTH-1:0] id_ecall_a0, id_ecall_a1, id_ecall_a2;
  logic [DATA_WIDTH-1:0] id_ecall_a3, id_ecall_a4, id_ecall_a5;
  logic [DATA_WIDTH-1:0] id_ecall_a6, id_ecall_a7;
  logic wb_ecall_flush;
  logic [ADDR_WIDTH-1:0] wb_ecall_pc;
  logic [139:0] ex_npu_inst_packet, mem_npu_inst_packet;
  logic [INST_WIDTH-1:0] id_inst;

    logic [ID_WIDTH-1:0]    icache_m_axi_arid;
    logic [ADDR_WIDTH-1:0]  icache_m_axi_araddr;
    logic [7:0]             icache_m_axi_arlen;
    logic [2:0]             icache_m_axi_arsize;
    logic [1:0]             icache_m_axi_arburst;
    logic                   icache_m_axi_arlock;
    logic [3:0]             icache_m_axi_arcache;
    logic [2:0]             icache_m_axi_arprot;
    logic                   icache_m_axi_arvalid;
    logic                   icache_m_axi_arready;
    logic [ID_WIDTH-1:0]    icache_m_axi_rid;
    logic [DATA_WIDTH-1:0]  icache_m_axi_rdata;
    logic [1:0]             icache_m_axi_rresp;
    logic                   icache_m_axi_rlast;
    logic                   icache_m_axi_rvalid;
    logic                   icache_m_axi_rready;
    logic                   icache_m_axi_acvalid;
    logic                   icache_m_axi_acready;
    logic [ADDR_WIDTH-1:0]  icache_m_axi_acaddr;
    logic [3:0]             icache_m_axi_acsnoop;

    logic [ID_WIDTH-1:0]     dcache_m_axi_awid;
    logic [ADDR_WIDTH-1:0]   dcache_m_axi_awaddr;
    logic [7:0]              dcache_m_axi_awlen;
    logic [2:0]              dcache_m_axi_awsize;
    logic [1:0]              dcache_m_axi_awburst;
    logic                    dcache_m_axi_awlock;
    logic [3:0]              dcache_m_axi_awcache;
    logic [2:0]              dcache_m_axi_awprot;
    logic                    dcache_m_axi_awvalid;
    logic                    dcache_m_axi_awready;
    logic [DATA_WIDTH-1:0]   dcache_m_axi_wdata;
    logic [STRB_WIDTH-1:0]   dcache_m_axi_wstrb;
    logic                    dcache_m_axi_wlast;
    logic                    dcache_m_axi_wvalid;
    logic                    dcache_m_axi_wready;
    logic [ID_WIDTH-1:0]     dcache_m_axi_bid;
    logic [1:0]              dcache_m_axi_bresp;
    logic                    dcache_m_axi_bvalid;
    logic                    dcache_m_axi_bready;
    logic [ID_WIDTH-1:0]     dcache_m_axi_arid;
    logic [ADDR_WIDTH-1:0]   dcache_m_axi_araddr;
    logic [7:0]              dcache_m_axi_arlen;
    logic [2:0]              dcache_m_axi_arsize;
    logic [1:0]              dcache_m_axi_arburst;
    logic                    dcache_m_axi_arlock;
    logic [3:0]              dcache_m_axi_arcache;
    logic [2:0]              dcache_m_axi_arprot;
    logic                    dcache_m_axi_arvalid;
    logic                    dcache_m_axi_arready;
    logic [ID_WIDTH-1:0]     dcache_m_axi_rid;
    logic [DATA_WIDTH-1:0]   dcache_m_axi_rdata;
    logic [1:0]              dcache_m_axi_rresp;
    logic                    dcache_m_axi_rlast;
    logic                    dcache_m_axi_rvalid;
    logic                    dcache_m_axi_rready;
    logic                    dcache_m_axi_acvalid;
    logic                    dcache_m_axi_acready;
    logic [ADDR_WIDTH-1:0]   dcache_m_axi_acaddr;
    logic [3:0]              dcache_m_axi_acsnoop;
    
    logic [ID_WIDTH-1:0]     mmio_m_axi_awid;
    logic [ADDR_WIDTH-1:0]   mmio_m_axi_awaddr;
    logic [7:0]              mmio_m_axi_awlen;
    logic [2:0]              mmio_m_axi_awsize;
    logic [1:0]              mmio_m_axi_awburst;
    logic                    mmio_m_axi_awlock;
    logic [3:0]              mmio_m_axi_awcache;
    logic [2:0]              mmio_m_axi_awprot;
    logic                    mmio_m_axi_awvalid;
    logic                    mmio_m_axi_awready;
    logic [DATA_WIDTH-1:0]   mmio_m_axi_wdata;
    logic [STRB_WIDTH-1:0]   mmio_m_axi_wstrb;
    logic                    mmio_m_axi_wlast;
    logic                    mmio_m_axi_wvalid;
    logic                    mmio_m_axi_wready;
    logic [ID_WIDTH-1:0]     mmio_m_axi_bid;
    logic [1:0]              mmio_m_axi_bresp;
    logic                    mmio_m_axi_bvalid;
    logic                    mmio_m_axi_bready;
    logic [ID_WIDTH-1:0]     mmio_m_axi_arid;
    logic [ADDR_WIDTH-1:0]   mmio_m_axi_araddr;
    logic [7:0]              mmio_m_axi_arlen;
    logic [2:0]              mmio_m_axi_arsize;
    logic [1:0]              mmio_m_axi_arburst;
    logic                    mmio_m_axi_arlock;
    logic [3:0]              mmio_m_axi_arcache;
    logic [2:0]              mmio_m_axi_arprot;
    logic                    mmio_m_axi_arvalid;
    logic                    mmio_m_axi_arready;
    logic [ID_WIDTH-1:0]     mmio_m_axi_rid;
    logic [DATA_WIDTH-1:0]   mmio_m_axi_rdata;
    logic [1:0]              mmio_m_axi_rresp;
    logic                    mmio_m_axi_rlast;
    logic                    mmio_m_axi_rvalid;
    logic                    mmio_m_axi_rready;
  
  // instantiations
  fetch #(
      .ADDR_WIDTH(ADDR_WIDTH),
      .INST_WIDTH(INST_WIDTH),
      .DATA_WIDTH(DATA_WIDTH)
  ) fetch_inst (
      .clk (clk),
      .reset (reset),

      .ex_do_jmp(ex_do_jmp),
      .ex_next_pc(ex_next_pc),

      .wb_ecall_flush(wb_ecall_flush),
      .wb_ecall_pc(wb_ecall_pc),

      .inst_entry(entry),
      .mem_halt(mem_halt),
      .npu_halt(npu_halt),
      .hzrd_halt(hzrd_halt),

      .if_pc(if_pc),
      .if_inst(if_inst),
      .if_end_sim(if_end_sim),

      .*
  );

  axi_interconnect i_axi_interconnect (
	  .*
  );

  decode #(
      .ADDR_WIDTH(ADDR_WIDTH),
      .INST_WIDTH(INST_WIDTH),
      .DATA_WIDTH(DATA_WIDTH)
  ) decode_inst (
      .clk (clk),
      .reset (reset),

      .stackptr(stackptr),

      .if_pc(if_pc),
      .if_inst(if_inst),

      .wb_data(wb_data),
      .wb_addr(wb_reg_addr),
      .wb_en(wb_reg_en),

      .id_ecall_a7(id_ecall_a7),
      .id_ecall_a0(id_ecall_a0),
      .id_ecall_a1(id_ecall_a1),
      .id_ecall_a2(id_ecall_a2),
      .id_ecall_a3(id_ecall_a3),
      .id_ecall_a4(id_ecall_a4),
      .id_ecall_a5(id_ecall_a5),
      .id_ecall_a6(id_ecall_a6),

      .id_pc(id_pc),       
      .id_opcode(id_opcode),
      .id_func3(id_func3),
      .id_rs1_addr(id_rs1_addr),
      .id_rs2_addr(id_rs2_addr),
      .id_alu(id_alu),
      .id_rs1(id_rs1),
      .id_rs2(id_rs2),
      .id_wb_en(id_wb_en),
      .id_wb_addr(id_wb_addr),
      .id_mem_wr_en(id_mem_wr_en),
	  .id_mem_flush(id_mem_flush),
      .id_mem_src_data(id_mem_src_data),

      .id_jmp_offset(id_jmp_offset),

      .id_inst(id_inst),

      .ex_do_jmp(ex_do_jmp),
      .mem_halt(mem_halt),
      .npu_halt(npu_halt),
      .hzrd_halt(hzrd_halt),
      .wb_ecall_flush(wb_ecall_flush),

      .if_end_sim(if_end_sim),
      .id_end_sim(id_end_sim),
      .wb_end_sim(wb_end_sim)
  );

  execute #(
      .ADDR_WIDTH(ADDR_WIDTH),
      .INST_WIDTH(INST_WIDTH),
      .DATA_WIDTH(DATA_WIDTH)
  ) exec_inst (
      .clk(clk),
      .reset(reset),

      .id_pc(id_pc),       
      .id_opcode(id_opcode),
      .id_func3(id_func3),
      .id_alu(id_alu),
      .id_rs1(id_rs1),
      .id_rs2(id_rs2),
      .id_wb_en(id_wb_en),
      .id_wb_addr(id_wb_addr),
      .id_mem_wr_en(id_mem_wr_en),
	  .id_mem_flush(id_mem_flush),
      .id_mem_src_data(id_mem_src_data),
      .id_jmp_offset(id_jmp_offset),

      .id_inst(id_inst),

      .ex_do_jmp_prev(ex_do_jmp),

      .ex_pc(ex_pc),
      .ex_opcode(ex_opcode),
      .ex_func3(ex_func3),
      .ex_data(ex_data),
      .ex_reg_addr(ex_reg_addr),
      .ex_reg_en(ex_reg_en),
      .ex_mem_wr_en(ex_mem_wr_en),
	  .ex_mem_flush(ex_mem_flush),
      .ex_mem_src_data(ex_mem_src_data),
      .ex_npu_inst(ex_npu_inst),
      .ex_npu_inst_packet(ex_npu_inst_packet),

      .ex_do_jmp(ex_do_jmp),
      .ex_next_pc(ex_next_pc),
      
      .mem_halt(mem_halt),
      .npu_halt(npu_halt),
      .wb_ecall_flush(wb_ecall_flush),

      .csr_addr(csr_addr),
      .csr_en(csr_en),
      .csr_ren(csr_ren),
      .csr_rdata(csr_rdata),

      .id_end_sim(id_end_sim),
      .ex_end_sim(ex_end_sim)
  );

  memory # (
      .ADDR_WIDTH(ADDR_WIDTH),
      .DATA_WIDTH(DATA_WIDTH),
      .INST_WIDTH(INST_WIDTH)
  ) mem_inst (
      .clk(clk),
      .reset(reset),
     
      .ex_pc(ex_pc),
      .ex_opcode(ex_opcode),
      .ex_func3(ex_func3),
      .ex_data(ex_data),
      .ex_reg_addr(ex_reg_addr),
      .ex_reg_en(ex_reg_en),
      .ex_mem_wr_en(ex_mem_wr_en),
	  .ex_mem_flush(ex_mem_flush),
      .ex_mem_src_data(ex_mem_src_data),
      .ex_npu_inst(ex_npu_inst),
      .ex_npu_inst_packet(ex_npu_inst_packet),
      .ex_npu_func3(ex_func3),

      .mem_pc(mem_pc),
      .mem_opcode(mem_opcode),
      .mem_data(mem_data),
      .mem_reg_addr(mem_reg_addr),
      .mem_reg_en(mem_reg_en),
      .mem_npu_inst(mem_npu_inst),
      .mem_npu_inst_packet(mem_npu_inst_packet),
      .mem_npu_func3(mem_npu_func3),

      .mem_halt(mem_halt),
      .npu_halt(npu_halt),
      .wb_ecall_flush(wb_ecall_flush),

      .ex_end_sim(ex_end_sim),
      .mem_end_sim(mem_end_sim),

      .*
  );


  write_back #(
      .DATA_WIDTH(DATA_WIDTH),
      .ADDR_WIDTH(ADDR_WIDTH),
      .INST_WIDTH(INST_WIDTH)
  ) wb_inst (
      .clk(clk),
      .reset(reset),
  
      .mem_pc(mem_pc),
      .mem_opcode(mem_opcode),
      .mem_data(mem_data),
      .mem_reg_addr(mem_reg_addr),
      .mem_reg_en(mem_reg_en),
      .mem_npu_inst(mem_npu_inst),
      .mem_npu_inst_packet(mem_npu_inst_packet),
      .mem_npu_func3(mem_npu_func3),
  
      .id_ecall_a7(id_ecall_a7),
      .id_ecall_a0(id_ecall_a0),
      .id_ecall_a1(id_ecall_a1),
      .id_ecall_a2(id_ecall_a2),
      .id_ecall_a3(id_ecall_a3),
      .id_ecall_a4(id_ecall_a4),
      .id_ecall_a5(id_ecall_a5),
      .id_ecall_a6(id_ecall_a6),
      .wb_ecall_flush(wb_ecall_flush),
      .wb_ecall_pc(wb_ecall_pc),

      .wb_data(wb_data),
      .wb_reg_addr(wb_reg_addr),
      .wb_reg_en(wb_reg_en),

      .wb_npu_inst(npu_inst_valid),
      .wb_npu_inst_packet(npu_inst_data),
      .npu_fifo_full(!npu_inst_ready),
      
      .wb_dm_inst(datamover_inst_valid),
      .wb_dm_inst_packet(datamover_inst_data),
      .dm_fifo_full(!datamover_inst_ready),
  
      .mem_end_sim(mem_end_sim),
      .wb_end_sim(wb_end_sim),
      
      .npu_halt(npu_halt)
  );

  hzrd_fwd #(
      .DATA_WIDTH(DATA_WIDTH)
  ) hzrd_fwd_inst (

       .id_rs1_addr(id_rs1_addr),
       .id_rs2_addr(id_rs2_addr),
       .ex_rd_addr(id_wb_addr),
       .ex_wb_en(id_wb_en),
       .mem_rd_addr(ex_reg_addr),
       .mem_wb_en(ex_reg_en),
       .wb_rd_addr(mem_reg_addr),
       .wb_wb_en(mem_reg_en),

       .hzrd_halt(hzrd_halt)
  );

  initial begin
        $display("Initializing top, entry point = 0x%x", entry);
  end
endmodule

