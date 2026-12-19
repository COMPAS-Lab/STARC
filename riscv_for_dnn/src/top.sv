`timescale 1ns / 1ps
// Top level of the STARC design. Connects the shell block design (PCIe, DMA and HBM)
// to the RISC-V NPU.


module top # (
  parameter [63:0] BX_MEM_BASE_ADDRESS = 64'h8000_0000_0000,
  parameter [63:0] BX_HBM_BASE_ADDRESS = 64'hA000_0000_0000,
  parameter [63:0] BX_HBM_SECTION_SIZE = 64'h1000_0000
) (
  input logic sysclk1_clk_n,
  input logic sysclk1_clk_p,
  input logic sysclk0_clk_n,
  input logic sysclk0_clk_p,
  input logic [15:0]pci_express_x16_rxn,
  input logic [15:0]pci_express_x16_rxp,
  output logic [15:0]pci_express_x16_txn,
  output logic [15:0]pci_express_x16_txp,
  input logic pcie_perstn,
  input logic rs232_uart_rxd,
  output logic rs232_uart_txd,
  input logic pcie_refclk_clk_n,
  input logic pcie_refclk_clk_p,
  input logic resetn
);
  logic RiscvNpu_clk;
  logic RiscvNpu_clk1;
  logic [0:0]RiscvNpu_resetn;
  logic [32:0]SAXI_01_0_araddr;
  logic [1:0]SAXI_01_0_arburst;
  logic [5:0]SAXI_01_0_arid;
  logic [3:0]SAXI_01_0_arlen;
  logic SAXI_01_0_arready;
  logic [2:0]SAXI_01_0_arsize;
  logic SAXI_01_0_arvalid;
  logic [32:0]SAXI_01_0_awaddr;
  logic [1:0]SAXI_01_0_awburst;
  logic [5:0]SAXI_01_0_awid;
  logic [3:0]SAXI_01_0_awlen;
  logic SAXI_01_0_awready;
  logic [2:0]SAXI_01_0_awsize;
  logic SAXI_01_0_awvalid;
  logic [5:0]SAXI_01_0_bid;
  logic SAXI_01_0_bready;
  logic [1:0]SAXI_01_0_bresp;
  logic SAXI_01_0_bvalid;
  logic [255:0]SAXI_01_0_rdata;
  logic [5:0]SAXI_01_0_rid;
  logic SAXI_01_0_rlast;
  logic SAXI_01_0_rready;
  logic [1:0]SAXI_01_0_rresp;
  logic SAXI_01_0_rvalid;
  logic [255:0]SAXI_01_0_wdata;
  logic SAXI_01_0_wlast;
  logic SAXI_01_0_wready;
  logic [31:0]SAXI_01_0_wstrb;
  logic SAXI_01_0_wvalid;
  logic [32:0]SAXI_02_0_araddr;
  logic [1:0]SAXI_02_0_arburst;
  logic [5:0]SAXI_02_0_arid;
  logic [3:0]SAXI_02_0_arlen;
  logic SAXI_02_0_arready;
  logic [2:0]SAXI_02_0_arsize;
  logic SAXI_02_0_arvalid;
  logic [32:0]SAXI_02_0_awaddr;
  logic [1:0]SAXI_02_0_awburst;
  logic [5:0]SAXI_02_0_awid;
  logic [3:0]SAXI_02_0_awlen;
  logic SAXI_02_0_awready;
  logic [2:0]SAXI_02_0_awsize;
  logic SAXI_02_0_awvalid;
  logic [5:0]SAXI_02_0_bid;
  logic SAXI_02_0_bready;
  logic [1:0]SAXI_02_0_bresp;
  logic SAXI_02_0_bvalid;
  logic [255:0]SAXI_02_0_rdata;
  logic [5:0]SAXI_02_0_rid;
  logic SAXI_02_0_rlast;
  logic SAXI_02_0_rready;
  logic [1:0]SAXI_02_0_rresp;
  logic SAXI_02_0_rvalid;
  logic [255:0]SAXI_02_0_wdata;
  logic SAXI_02_0_wlast;
  logic SAXI_02_0_wready;
  logic [31:0]SAXI_02_0_wstrb;
  logic SAXI_02_0_wvalid;
  logic [32:0]SAXI_03_0_araddr;
  logic [1:0]SAXI_03_0_arburst;
  logic [5:0]SAXI_03_0_arid;
  logic [3:0]SAXI_03_0_arlen;
  logic SAXI_03_0_arready;
  logic [2:0]SAXI_03_0_arsize;
  logic SAXI_03_0_arvalid;
  logic [32:0]SAXI_03_0_awaddr;
  logic [1:0]SAXI_03_0_awburst;
  logic [5:0]SAXI_03_0_awid;
  logic [3:0]SAXI_03_0_awlen;
  logic SAXI_03_0_awready;
  logic [2:0]SAXI_03_0_awsize;
  logic SAXI_03_0_awvalid;
  logic [5:0]SAXI_03_0_bid;
  logic SAXI_03_0_bready;
  logic [1:0]SAXI_03_0_bresp;
  logic SAXI_03_0_bvalid;
  logic [255:0]SAXI_03_0_rdata;
  logic [5:0]SAXI_03_0_rid;
  logic SAXI_03_0_rlast;
  logic SAXI_03_0_rready;
  logic [1:0]SAXI_03_0_rresp;
  logic SAXI_03_0_rvalid;
  logic [255:0]SAXI_03_0_wdata;
  logic SAXI_03_0_wlast;
  logic SAXI_03_0_wready;
  logic [31:0]SAXI_03_0_wstrb;
  logic SAXI_03_0_wvalid;
  logic [32:0]SAXI_04_0_araddr;
  logic [1:0]SAXI_04_0_arburst;
  logic [5:0]SAXI_04_0_arid;
  logic [3:0]SAXI_04_0_arlen;
  logic SAXI_04_0_arready;
  logic [2:0]SAXI_04_0_arsize;
  logic SAXI_04_0_arvalid;
  logic [32:0]SAXI_04_0_awaddr;
  logic [1:0]SAXI_04_0_awburst;
  logic [5:0]SAXI_04_0_awid;
  logic [3:0]SAXI_04_0_awlen;
  logic SAXI_04_0_awready;
  logic [2:0]SAXI_04_0_awsize;
  logic SAXI_04_0_awvalid;
  logic [5:0]SAXI_04_0_bid;
  logic SAXI_04_0_bready;
  logic [1:0]SAXI_04_0_bresp;
  logic SAXI_04_0_bvalid;
  logic [255:0]SAXI_04_0_rdata;
  logic [5:0]SAXI_04_0_rid;
  logic SAXI_04_0_rlast;
  logic SAXI_04_0_rready;
  logic [1:0]SAXI_04_0_rresp;
  logic SAXI_04_0_rvalid;
  logic [255:0]SAXI_04_0_wdata;
  logic SAXI_04_0_wlast;
  logic SAXI_04_0_wready;
  logic [31:0]SAXI_04_0_wstrb;
  logic SAXI_04_0_wvalid;
  logic [32:0]SAXI_05_0_araddr;
  logic [1:0]SAXI_05_0_arburst;
  logic [5:0]SAXI_05_0_arid;
  logic [3:0]SAXI_05_0_arlen;
  logic SAXI_05_0_arready;
  logic [2:0]SAXI_05_0_arsize;
  logic SAXI_05_0_arvalid;
  logic [32:0]SAXI_05_0_awaddr;
  logic [1:0]SAXI_05_0_awburst;
  logic [5:0]SAXI_05_0_awid;
  logic [3:0]SAXI_05_0_awlen;
  logic SAXI_05_0_awready;
  logic [2:0]SAXI_05_0_awsize;
  logic SAXI_05_0_awvalid;
  logic [5:0]SAXI_05_0_bid;
  logic SAXI_05_0_bready;
  logic [1:0]SAXI_05_0_bresp;
  logic SAXI_05_0_bvalid;
  logic [255:0]SAXI_05_0_rdata;
  logic [5:0]SAXI_05_0_rid;
  logic SAXI_05_0_rlast;
  logic SAXI_05_0_rready;
  logic [1:0]SAXI_05_0_rresp;
  logic SAXI_05_0_rvalid;
  logic [255:0]SAXI_05_0_wdata;
  logic SAXI_05_0_wlast;
  logic SAXI_05_0_wready;
  logic [31:0]SAXI_05_0_wstrb;
  logic SAXI_05_0_wvalid;
  logic [32:0]SAXI_06_0_araddr;
  logic [1:0]SAXI_06_0_arburst;
  logic [5:0]SAXI_06_0_arid;
  logic [3:0]SAXI_06_0_arlen;
  logic SAXI_06_0_arready;
  logic [2:0]SAXI_06_0_arsize;
  logic SAXI_06_0_arvalid;
  logic [32:0]SAXI_06_0_awaddr;
  logic [1:0]SAXI_06_0_awburst;
  logic [5:0]SAXI_06_0_awid;
  logic [3:0]SAXI_06_0_awlen;
  logic SAXI_06_0_awready;
  logic [2:0]SAXI_06_0_awsize;
  logic SAXI_06_0_awvalid;
  logic [5:0]SAXI_06_0_bid;
  logic SAXI_06_0_bready;
  logic [1:0]SAXI_06_0_bresp;
  logic SAXI_06_0_bvalid;
  logic [255:0]SAXI_06_0_rdata;
  logic [5:0]SAXI_06_0_rid;
  logic SAXI_06_0_rlast;
  logic SAXI_06_0_rready;
  logic [1:0]SAXI_06_0_rresp;
  logic SAXI_06_0_rvalid;
  logic [255:0]SAXI_06_0_wdata;
  logic SAXI_06_0_wlast;
  logic SAXI_06_0_wready;
  logic [31:0]SAXI_06_0_wstrb;
  logic SAXI_06_0_wvalid;
  logic [32:0]SAXI_07_0_araddr;
  logic [1:0]SAXI_07_0_arburst;
  logic [5:0]SAXI_07_0_arid;
  logic [3:0]SAXI_07_0_arlen;
  logic SAXI_07_0_arready;
  logic [2:0]SAXI_07_0_arsize;
  logic SAXI_07_0_arvalid;
  logic [32:0]SAXI_07_0_awaddr;
  logic [1:0]SAXI_07_0_awburst;
  logic [5:0]SAXI_07_0_awid;
  logic [3:0]SAXI_07_0_awlen;
  logic SAXI_07_0_awready;
  logic [2:0]SAXI_07_0_awsize;
  logic SAXI_07_0_awvalid;
  logic [5:0]SAXI_07_0_bid;
  logic SAXI_07_0_bready;
  logic [1:0]SAXI_07_0_bresp;
  logic SAXI_07_0_bvalid;
  logic [255:0]SAXI_07_0_rdata;
  logic [5:0]SAXI_07_0_rid;
  logic SAXI_07_0_rlast;
  logic SAXI_07_0_rready;
  logic [1:0]SAXI_07_0_rresp;
  logic SAXI_07_0_rvalid;
  logic [255:0]SAXI_07_0_wdata;
  logic SAXI_07_0_wlast;
  logic SAXI_07_0_wready;
  logic [31:0]SAXI_07_0_wstrb;
  logic SAXI_07_0_wvalid;
  
  logic [32:0]SAXI_08_0_araddr;
  logic [1:0]SAXI_08_0_arburst;
  logic [5:0]SAXI_08_0_arid;
  logic [3:0]SAXI_08_0_arlen;
  logic SAXI_08_0_arready;
  logic [2:0]SAXI_08_0_arsize;
  logic SAXI_08_0_arvalid;
  logic [32:0]SAXI_08_0_awaddr;
  logic [1:0]SAXI_08_0_awburst;
  logic [5:0]SAXI_08_0_awid;
  logic [3:0]SAXI_08_0_awlen;
  logic SAXI_08_0_awready;
  logic [2:0]SAXI_08_0_awsize;
  logic SAXI_08_0_awvalid;
  logic [5:0]SAXI_08_0_bid;
  logic SAXI_08_0_bready;
  logic [1:0]SAXI_08_0_bresp;
  logic SAXI_08_0_bvalid;
  logic [255:0]SAXI_08_0_rdata;
  logic [5:0]SAXI_08_0_rid;
  logic SAXI_08_0_rlast;
  logic SAXI_08_0_rready;
  logic [1:0]SAXI_08_0_rresp;
  logic SAXI_08_0_rvalid;
  logic [255:0]SAXI_08_0_wdata;
  logic SAXI_08_0_wlast;
  logic SAXI_08_0_wready;
  logic [31:0]SAXI_08_0_wstrb;
  logic SAXI_08_0_wvalid;
  
  logic bx_interrupt;
  logic [63:0]riscv_entry_0;
  logic riscv_resetn_0;
  logic [63:0]riscv_satp_0;
  logic [63:0]riscv_stackptr_0;
  logic [63:0]debug_0;
  logic [63:0]debug_1;
  logic [0:0]RiscvNpu_resetn_pipe0;
  logic [0:0]RiscvNpu_resetn_pipe1;
  logic [0:0]RiscvNpu_resetn_pipe2;
  
  //Some ports are RO or WO
  assign SAXI_02_0_awvalid = 0;
  assign SAXI_02_0_awaddr = 0;
  assign SAXI_02_0_awburst = 0;
  assign SAXI_02_0_awlen = 0;
  assign SAXI_02_0_awsize = 0;
  assign SAXI_02_0_bready = 0;
  assign SAXI_02_0_wdata = 0;
  assign SAXI_02_0_wlast = 0;
  assign SAXI_02_0_wstrb = 0;
  assign SAXI_02_0_wvalid = 0;
  
  assign SAXI_04_0_awvalid = 0;
  assign SAXI_04_0_awaddr = 0;
  assign SAXI_04_0_awburst = 0;
  assign SAXI_04_0_awlen = 0;
  assign SAXI_04_0_awsize = 0;
  assign SAXI_04_0_bready = 0;
  assign SAXI_04_0_wdata = 0;
  assign SAXI_04_0_wlast = 0;
  assign SAXI_04_0_wstrb = 0;
  assign SAXI_04_0_wvalid = 0;
  
  assign SAXI_05_0_awvalid = 0;
  assign SAXI_05_0_awaddr = 0;
  assign SAXI_05_0_awburst = 0;
  assign SAXI_05_0_awlen = 0;
  assign SAXI_05_0_awsize = 0;
  assign SAXI_05_0_bready = 0;
  assign SAXI_05_0_wdata = 0;
  assign SAXI_05_0_wlast = 0;
  assign SAXI_05_0_wstrb = 0;
  assign SAXI_05_0_wvalid = 0;
  
  assign SAXI_06_0_awvalid = 0;
  assign SAXI_06_0_awaddr = 0;
  assign SAXI_06_0_awburst = 0;
  assign SAXI_06_0_awlen = 0;
  assign SAXI_06_0_awsize = 0;
  assign SAXI_06_0_bready = 0;
  assign SAXI_06_0_wdata = 0;
  assign SAXI_06_0_wlast = 0;
  assign SAXI_06_0_wstrb = 0;
  assign SAXI_06_0_wvalid = 0;
  
  assign SAXI_07_0_awvalid = 0;
  assign SAXI_07_0_awaddr = 0;
  assign SAXI_07_0_awburst = 0;
  assign SAXI_07_0_awlen = 0;
  assign SAXI_07_0_awsize = 0;
  assign SAXI_07_0_bready = 0;
  assign SAXI_07_0_wdata = 0;
  assign SAXI_07_0_wlast = 0;
  assign SAXI_07_0_wstrb = 0;
  assign SAXI_07_0_wvalid = 0;
  
  assign SAXI_08_0_awvalid = 0;
  assign SAXI_08_0_awaddr = 0;
  assign SAXI_08_0_awburst = 0;
  assign SAXI_08_0_awlen = 0;
  assign SAXI_08_0_awsize = 0;
  assign SAXI_08_0_bready = 0;
  assign SAXI_08_0_wdata = 0;
  assign SAXI_08_0_wlast = 0;
  assign SAXI_08_0_wstrb = 0;
  assign SAXI_08_0_wvalid = 0;
  
  assign SAXI_03_0_araddr = 0;
  assign SAXI_03_0_arburst = 0;
  assign SAXI_03_0_arlen = 0;
  assign SAXI_03_0_arsize = 0;
  assign SAXI_03_0_arvalid = 0;
  assign SAXI_03_0_rready = 0;
    
  shell_wrapper shell_wrapper_i (.*);

  RiscvNpu_wrapper i_RiscvNpu_wrapper (
    .M06_AXI_0_araddr(      SAXI_01_0_araddr),
    .M06_AXI_0_arburst(     SAXI_01_0_arburst),
    .M06_AXI_0_arcache(  ),   
    .M06_AXI_0_arlen(       SAXI_01_0_arlen),
    .M06_AXI_0_arlock(  ),    
    .M06_AXI_0_arprot(  ),    
    .M06_AXI_0_arqos(  ),     
    .M06_AXI_0_arready(     SAXI_01_0_arready),
    .M06_AXI_0_arsize(      SAXI_01_0_arsize),
    .M06_AXI_0_arvalid(     SAXI_01_0_arvalid),
    .M06_AXI_0_awaddr(      SAXI_01_0_awaddr),
    .M06_AXI_0_awburst(     SAXI_01_0_awburst),
    .M06_AXI_0_awcache( ),    
    .M06_AXI_0_awlen(       SAXI_01_0_awlen),
    .M06_AXI_0_awlock(  ),  
    .M06_AXI_0_awprot(  ),
    .M06_AXI_0_awqos( ),    
    .M06_AXI_0_awready(     SAXI_01_0_awready),
    .M06_AXI_0_awsize(      SAXI_01_0_awsize),
    .M06_AXI_0_awvalid(     SAXI_01_0_awvalid),
    .M06_AXI_0_bready(      SAXI_01_0_bready),
    .M06_AXI_0_bresp(       SAXI_01_0_bresp),
    .M06_AXI_0_bvalid(      SAXI_01_0_bvalid),
    .M06_AXI_0_rdata(       SAXI_01_0_rdata),
    .M06_AXI_0_rlast(       SAXI_01_0_rlast),
    .M06_AXI_0_rready(      SAXI_01_0_rready),
    .M06_AXI_0_rresp(       SAXI_01_0_rresp),
    .M06_AXI_0_rvalid(      SAXI_01_0_rvalid),
    .M06_AXI_0_wdata(       SAXI_01_0_wdata),
    .M06_AXI_0_wlast(       SAXI_01_0_wlast),
    .M06_AXI_0_wready(      SAXI_01_0_wready),
    .M06_AXI_0_wstrb(       SAXI_01_0_wstrb),
    .M06_AXI_0_wvalid(      SAXI_01_0_wvalid),
    .M_AXI_MM2S_0_araddr(   SAXI_04_0_araddr),
    .M_AXI_MM2S_0_arburst(  SAXI_04_0_arburst),
    .M_AXI_MM2S_0_arcache(  ),
    .M_AXI_MM2S_0_arlen(    SAXI_04_0_arlen),
    .M_AXI_MM2S_0_arprot(   ),
    .M_AXI_MM2S_0_arready(  SAXI_04_0_arready),
    .M_AXI_MM2S_0_arsize(   SAXI_04_0_arsize),
    .M_AXI_MM2S_0_arvalid(  SAXI_04_0_arvalid),
    .M_AXI_MM2S_0_rdata(    SAXI_04_0_rdata),
    .M_AXI_MM2S_0_rlast(    SAXI_04_0_rlast),
    .M_AXI_MM2S_0_rready(   SAXI_04_0_rready),
    .M_AXI_MM2S_0_rresp(    SAXI_04_0_rresp),
    .M_AXI_MM2S_0_rvalid(   SAXI_04_0_rvalid),
    .M_AXI_MM2S_1_araddr(   SAXI_05_0_araddr),
    .M_AXI_MM2S_1_arburst(  SAXI_05_0_arburst),
    .M_AXI_MM2S_1_arcache(  ),
    .M_AXI_MM2S_1_arlen(    SAXI_05_0_arlen),
    .M_AXI_MM2S_1_arprot(   ),
    .M_AXI_MM2S_1_arready(  SAXI_05_0_arready),
    .M_AXI_MM2S_1_arsize(   SAXI_05_0_arsize),
    .M_AXI_MM2S_1_arvalid(  SAXI_05_0_arvalid),
    .M_AXI_MM2S_1_rdata(    SAXI_05_0_rdata),
    .M_AXI_MM2S_1_rlast(    SAXI_05_0_rlast),
    .M_AXI_MM2S_1_rready(   SAXI_05_0_rready),
    .M_AXI_MM2S_1_rresp(    SAXI_05_0_rresp),
    .M_AXI_MM2S_1_rvalid(   SAXI_05_0_rvalid),
    .M_AXI_MM2S_2_araddr(   SAXI_06_0_araddr),
    .M_AXI_MM2S_2_arburst(  SAXI_06_0_arburst),
    .M_AXI_MM2S_2_arcache(  ),
    .M_AXI_MM2S_2_arlen(    SAXI_06_0_arlen),
    .M_AXI_MM2S_2_arprot(   ),
    .M_AXI_MM2S_2_arready(  SAXI_06_0_arready),
    .M_AXI_MM2S_2_arsize(   SAXI_06_0_arsize),
    .M_AXI_MM2S_2_arvalid(  SAXI_06_0_arvalid),
    .M_AXI_MM2S_2_rdata(    SAXI_06_0_rdata),
    .M_AXI_MM2S_2_rlast(    SAXI_06_0_rlast),
    .M_AXI_MM2S_2_rready(   SAXI_06_0_rready),
    .M_AXI_MM2S_2_rresp(    SAXI_06_0_rresp),
    .M_AXI_MM2S_2_rvalid(   SAXI_06_0_rvalid),
    .M_AXI_MM2S_3_araddr(   SAXI_07_0_araddr),
    .M_AXI_MM2S_3_arburst(  SAXI_07_0_arburst),
    .M_AXI_MM2S_3_arcache(  ),
    .M_AXI_MM2S_3_arlen(    SAXI_07_0_arlen),
    .M_AXI_MM2S_3_arprot(   ),
    .M_AXI_MM2S_3_arready(  SAXI_07_0_arready),
    .M_AXI_MM2S_3_arsize(   SAXI_07_0_arsize),
    .M_AXI_MM2S_3_arvalid(  SAXI_07_0_arvalid),
    .M_AXI_MM2S_3_rdata(    SAXI_07_0_rdata),
    .M_AXI_MM2S_3_rlast(    SAXI_07_0_rlast),
    .M_AXI_MM2S_3_rready(   SAXI_07_0_rready),
    .M_AXI_MM2S_3_rresp(    SAXI_07_0_rresp),
    .M_AXI_MM2S_3_rvalid(   SAXI_07_0_rvalid),
    
    .M_AXI_MM2S_5_araddr(   SAXI_08_0_araddr),
    .M_AXI_MM2S_5_arburst(  SAXI_08_0_arburst),
    .M_AXI_MM2S_5_arcache(  ),
    .M_AXI_MM2S_5_arlen(    SAXI_08_0_arlen),
    .M_AXI_MM2S_5_arprot(   ),
    .M_AXI_MM2S_5_arready(  SAXI_08_0_arready),
    .M_AXI_MM2S_5_arsize(   SAXI_08_0_arsize),
    .M_AXI_MM2S_5_arvalid(  SAXI_08_0_arvalid),
    .M_AXI_MM2S_5_rdata(    SAXI_08_0_rdata),
    .M_AXI_MM2S_5_rlast(    SAXI_08_0_rlast),
    .M_AXI_MM2S_5_rready(   SAXI_08_0_rready),
    .M_AXI_MM2S_5_rresp(    SAXI_08_0_rresp),
    .M_AXI_MM2S_5_rvalid(   SAXI_08_0_rvalid),
    
    
    
    
    .M_AXI_MM2S_4_araddr(      SAXI_02_0_araddr),
    .M_AXI_MM2S_4_arburst(     SAXI_02_0_arburst),
    .M_AXI_MM2S_4_arcache(     ),
    .M_AXI_MM2S_4_arlen(       SAXI_02_0_arlen),
    .M_AXI_MM2S_4_arprot(      ),
    .M_AXI_MM2S_4_arready(     SAXI_02_0_arready),
    .M_AXI_MM2S_4_arsize(      SAXI_02_0_arsize),
    .M_AXI_MM2S_4_arvalid(     SAXI_02_0_arvalid),
    .M_AXI_MM2S_4_rdata(       SAXI_02_0_rdata),
    .M_AXI_MM2S_4_rlast(       SAXI_02_0_rlast),
    .M_AXI_MM2S_4_rready(      SAXI_02_0_rready),
    .M_AXI_MM2S_4_rresp(       SAXI_02_0_rresp),
    .M_AXI_MM2S_4_rvalid(      SAXI_02_0_rvalid),
    .M_AXI_S2MM_0_awaddr(      SAXI_03_0_awaddr),
    .M_AXI_S2MM_0_awburst(     SAXI_03_0_awburst),
    .M_AXI_S2MM_0_awcache(     ),
    .M_AXI_S2MM_0_awlen(       SAXI_03_0_awlen),
    .M_AXI_S2MM_0_awprot(      ),
    .M_AXI_S2MM_0_awready(     SAXI_03_0_awready),
    .M_AXI_S2MM_0_awsize(      SAXI_03_0_awsize),
    .M_AXI_S2MM_0_awvalid(     SAXI_03_0_awvalid),
    .M_AXI_S2MM_0_bready(      SAXI_03_0_bready),
    .M_AXI_S2MM_0_bresp(       SAXI_03_0_bresp),
    .M_AXI_S2MM_0_bvalid(      SAXI_03_0_bvalid),
    .M_AXI_S2MM_0_wdata(       SAXI_03_0_wdata),
    .M_AXI_S2MM_0_wlast(       SAXI_03_0_wlast),
    .M_AXI_S2MM_0_wready(      SAXI_03_0_wready),
    .M_AXI_S2MM_0_wstrb(       SAXI_03_0_wstrb),
    .M_AXI_S2MM_0_wvalid(      SAXI_03_0_wvalid),
    .Op1_0(riscv_resetn_0),
	.satp_0(riscv_satp_0),
	.stackptr_0(riscv_stackptr_0),
	.debug_0(debug_0),
	.debug_1(debug_1),
	.entry_0(riscv_entry_0),
    .clk(RiscvNpu_clk),
	.clk1(RiscvNpu_clk1),
    .resetn(RiscvNpu_resetn_pipe2)
    );

always @ (posedge RiscvNpu_clk1) begin
	RiscvNpu_resetn_pipe2 <= RiscvNpu_resetn_pipe1;
	RiscvNpu_resetn_pipe1 <= RiscvNpu_resetn_pipe0;
	RiscvNpu_resetn_pipe0 <= RiscvNpu_resetn;
end

endmodule
