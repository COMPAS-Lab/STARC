//Copyright 1986-2020 Xilinx, Inc. All Rights Reserved.
//--------------------------------------------------------------------------------
//Tool Version: Vivado v.2020.1 (lin64) Build 2902540 Wed May 27 19:54:35 MDT 2020
//Date        : Sat Oct 15 18:54:47 2022
//Command     : generate_target shell_wrapper.bd
//Design      : shell_wrapper
//Purpose     : IP block netlist
//--------------------------------------------------------------------------------
`timescale 1 ps / 1 ps

module shell_wrapper
   (RiscvNpu_clk,
    RiscvNpu_clk1,
    RiscvNpu_resetn,
    SAXI_01_0_araddr,
    SAXI_01_0_arburst,
    //SAXI_01_0_arid,
    SAXI_01_0_arlen,
    SAXI_01_0_arready,
    SAXI_01_0_arsize,
    SAXI_01_0_arvalid,
    SAXI_01_0_awaddr,
    SAXI_01_0_awburst,
    //SAXI_01_0_awid,
    SAXI_01_0_awlen,
    SAXI_01_0_awready,
    SAXI_01_0_awsize,
    SAXI_01_0_awvalid,
    //SAXI_01_0_bid,
    SAXI_01_0_bready,
    SAXI_01_0_bresp,
    SAXI_01_0_bvalid,
    SAXI_01_0_rdata,
    //SAXI_01_0_rid,
    SAXI_01_0_rlast,
    SAXI_01_0_rready,
    SAXI_01_0_rresp,
    SAXI_01_0_rvalid,
    SAXI_01_0_wdata,
    SAXI_01_0_wlast,
    SAXI_01_0_wready,
    SAXI_01_0_wstrb,
    SAXI_01_0_wvalid,
    SAXI_02_0_araddr,
    SAXI_02_0_arburst,
    //SAXI_02_0_arid,
    SAXI_02_0_arlen,
    SAXI_02_0_arready,
    SAXI_02_0_arsize,
    SAXI_02_0_arvalid,
    SAXI_02_0_awaddr,
    SAXI_02_0_awburst,
    //SAXI_02_0_awid,
    SAXI_02_0_awlen,
    SAXI_02_0_awready,
    SAXI_02_0_awsize,
    SAXI_02_0_awvalid,
    //SAXI_02_0_bid,
    SAXI_02_0_bready,
    SAXI_02_0_bresp,
    SAXI_02_0_bvalid,
    SAXI_02_0_rdata,
    //SAXI_02_0_rid,
    SAXI_02_0_rlast,
    SAXI_02_0_rready,
    SAXI_02_0_rresp,
    SAXI_02_0_rvalid,
    SAXI_02_0_wdata,
    SAXI_02_0_wlast,
    SAXI_02_0_wready,
    SAXI_02_0_wstrb,
    SAXI_02_0_wvalid,
    SAXI_03_0_araddr,
    SAXI_03_0_arburst,
    //SAXI_03_0_arid,
    SAXI_03_0_arlen,
    SAXI_03_0_arready,
    SAXI_03_0_arsize,
    SAXI_03_0_arvalid,
    SAXI_03_0_awaddr,
    SAXI_03_0_awburst,
    //SAXI_03_0_awid,
    SAXI_03_0_awlen,
    SAXI_03_0_awready,
    SAXI_03_0_awsize,
    SAXI_03_0_awvalid,
    //SAXI_03_0_bid,
    SAXI_03_0_bready,
    SAXI_03_0_bresp,
    SAXI_03_0_bvalid,
    SAXI_03_0_rdata,
    //SAXI_03_0_rid,
    SAXI_03_0_rlast,
    SAXI_03_0_rready,
    SAXI_03_0_rresp,
    SAXI_03_0_rvalid,
    SAXI_03_0_wdata,
    SAXI_03_0_wlast,
    SAXI_03_0_wready,
    SAXI_03_0_wstrb,
    SAXI_03_0_wvalid,
    SAXI_04_0_araddr,
    SAXI_04_0_arburst,
    //SAXI_04_0_arid,
    SAXI_04_0_arlen,
    SAXI_04_0_arready,
    SAXI_04_0_arsize,
    SAXI_04_0_arvalid,
    SAXI_04_0_awaddr,
    SAXI_04_0_awburst,
    //SAXI_04_0_awid,
    SAXI_04_0_awlen,
    SAXI_04_0_awready,
    SAXI_04_0_awsize,
    SAXI_04_0_awvalid,
    //SAXI_04_0_bid,
    SAXI_04_0_bready,
    SAXI_04_0_bresp,
    SAXI_04_0_bvalid,
    SAXI_04_0_rdata,
    //SAXI_04_0_rid,
    SAXI_04_0_rlast,
    SAXI_04_0_rready,
    SAXI_04_0_rresp,
    SAXI_04_0_rvalid,
    SAXI_04_0_wdata,
    SAXI_04_0_wlast,
    SAXI_04_0_wready,
    SAXI_04_0_wstrb,
    SAXI_04_0_wvalid,
    SAXI_05_0_araddr,
    SAXI_05_0_arburst,
    //SAXI_05_0_arid,
    SAXI_05_0_arlen,
    SAXI_05_0_arready,
    SAXI_05_0_arsize,
    SAXI_05_0_arvalid,
    SAXI_05_0_awaddr,
    SAXI_05_0_awburst,
    //SAXI_05_0_awid,
    SAXI_05_0_awlen,
    SAXI_05_0_awready,
    SAXI_05_0_awsize,
    SAXI_05_0_awvalid,
    //SAXI_05_0_bid,
    SAXI_05_0_bready,
    SAXI_05_0_bresp,
    SAXI_05_0_bvalid,
    SAXI_05_0_rdata,
    //SAXI_05_0_rid,
    SAXI_05_0_rlast,
    SAXI_05_0_rready,
    SAXI_05_0_rresp,
    SAXI_05_0_rvalid,
    SAXI_05_0_wdata,
    SAXI_05_0_wlast,
    SAXI_05_0_wready,
    SAXI_05_0_wstrb,
    SAXI_05_0_wvalid,
    SAXI_06_0_araddr,
    SAXI_06_0_arburst,
    //SAXI_06_0_arid,
    SAXI_06_0_arlen,
    SAXI_06_0_arready,
    SAXI_06_0_arsize,
    SAXI_06_0_arvalid,
    SAXI_06_0_awaddr,
    SAXI_06_0_awburst,
    //SAXI_06_0_awid,
    SAXI_06_0_awlen,
    SAXI_06_0_awready,
    SAXI_06_0_awsize,
    SAXI_06_0_awvalid,
    //SAXI_06_0_bid,
    SAXI_06_0_bready,
    SAXI_06_0_bresp,
    SAXI_06_0_bvalid,
    SAXI_06_0_rdata,
    //SAXI_06_0_rid,
    SAXI_06_0_rlast,
    SAXI_06_0_rready,
    SAXI_06_0_rresp,
    SAXI_06_0_rvalid,
    SAXI_06_0_wdata,
    SAXI_06_0_wlast,
    SAXI_06_0_wready,
    SAXI_06_0_wstrb,
    SAXI_06_0_wvalid,
    SAXI_07_0_araddr,
    SAXI_07_0_arburst,
    //SAXI_07_0_arid,
    SAXI_07_0_arlen,
    SAXI_07_0_arready,
    SAXI_07_0_arsize,
    SAXI_07_0_arvalid,
    SAXI_07_0_awaddr,
    SAXI_07_0_awburst,
    //SAXI_07_0_awid,
    SAXI_07_0_awlen,
    SAXI_07_0_awready,
    SAXI_07_0_awsize,
    SAXI_07_0_awvalid,
    //SAXI_07_0_bid,
    SAXI_07_0_bready,
    SAXI_07_0_bresp,
    SAXI_07_0_bvalid,
    SAXI_07_0_rdata,
    //SAXI_07_0_rid,
    SAXI_07_0_rlast,
    SAXI_07_0_rready,
    SAXI_07_0_rresp,
    SAXI_07_0_rvalid,
    SAXI_07_0_wdata,
    SAXI_07_0_wlast,
    SAXI_07_0_wready,
    SAXI_07_0_wstrb,
    SAXI_07_0_wvalid,
    SAXI_08_0_araddr,
    SAXI_08_0_arburst,
    //SAXI_08_0_arid,
    SAXI_08_0_arlen,
    SAXI_08_0_arready,
    SAXI_08_0_arsize,
    SAXI_08_0_arvalid,
    SAXI_08_0_awaddr,
    SAXI_08_0_awburst,
    //SAXI_08_0_awid,
    SAXI_08_0_awlen,
    SAXI_08_0_awready,
    SAXI_08_0_awsize,
    SAXI_08_0_awvalid,
    //SAXI_08_0_bid,
    SAXI_08_0_bready,
    SAXI_08_0_bresp,
    SAXI_08_0_bvalid,
    SAXI_08_0_rdata,
    //SAXI_08_0_rid,
    SAXI_08_0_rlast,
    SAXI_08_0_rready,
    SAXI_08_0_rresp,
    SAXI_08_0_rvalid,
    SAXI_08_0_wdata,
    SAXI_08_0_wlast,
    SAXI_08_0_wready,
    SAXI_08_0_wstrb,
    SAXI_08_0_wvalid,
    bx_interrupt,
    pci_express_x16_rxn,
    pci_express_x16_rxp,
    pci_express_x16_txn,
    pci_express_x16_txp,
    pcie_perstn,
    pcie_refclk_clk_n,
    pcie_refclk_clk_p,
    resetn,
    riscv_entry_0,
    riscv_resetn_0,
	debug_0,
    debug_1,
    riscv_satp_0,
    riscv_stackptr_0,
	rs232_uart_rxd,
    rs232_uart_txd,
    sysclk1_clk_n,
    sysclk1_clk_p);
  output RiscvNpu_clk;
  output RiscvNpu_clk1;
  output [0:0]RiscvNpu_resetn;
  input [32:0]SAXI_01_0_araddr;
  input [1:0]SAXI_01_0_arburst;
  //input [5:0]SAXI_01_0_arid;
  input [3:0]SAXI_01_0_arlen;
  output SAXI_01_0_arready;
  input [2:0]SAXI_01_0_arsize;
  input SAXI_01_0_arvalid;
  input [32:0]SAXI_01_0_awaddr;
  input [1:0]SAXI_01_0_awburst;
  //input [5:0]SAXI_01_0_awid;
  input [3:0]SAXI_01_0_awlen;
  output SAXI_01_0_awready;
  input [2:0]SAXI_01_0_awsize;
  input SAXI_01_0_awvalid;
  //output [5:0]SAXI_01_0_bid;
  input SAXI_01_0_bready;
  output [1:0]SAXI_01_0_bresp;
  output SAXI_01_0_bvalid;
  output [255:0]SAXI_01_0_rdata;
  //output [5:0]SAXI_01_0_rid;
  output SAXI_01_0_rlast;
  input SAXI_01_0_rready;
  output [1:0]SAXI_01_0_rresp;
  output SAXI_01_0_rvalid;
  input [255:0]SAXI_01_0_wdata;
  input SAXI_01_0_wlast;
  output SAXI_01_0_wready;
  input [31:0]SAXI_01_0_wstrb;
  input SAXI_01_0_wvalid;
  input [32:0]SAXI_02_0_araddr;
  input [1:0]SAXI_02_0_arburst;
  //input [5:0]SAXI_02_0_arid;
  input [3:0]SAXI_02_0_arlen;
  output SAXI_02_0_arready;
  input [2:0]SAXI_02_0_arsize;
  input SAXI_02_0_arvalid;
  input [32:0]SAXI_02_0_awaddr;
  input [1:0]SAXI_02_0_awburst;
//  input [5:0]SAXI_02_0_awid;
  input [3:0]SAXI_02_0_awlen;
  output SAXI_02_0_awready;
  input [2:0]SAXI_02_0_awsize;
  input SAXI_02_0_awvalid;
  //output [5:0]SAXI_02_0_bid;
  input SAXI_02_0_bready;
  output [1:0]SAXI_02_0_bresp;
  output SAXI_02_0_bvalid;
  output [255:0]SAXI_02_0_rdata;
//  output [5:0]SAXI_02_0_rid;
  output SAXI_02_0_rlast;
  input SAXI_02_0_rready;
  output [1:0]SAXI_02_0_rresp;
  output SAXI_02_0_rvalid;
  input [255:0]SAXI_02_0_wdata;
  input SAXI_02_0_wlast;
  output SAXI_02_0_wready;
  input [31:0]SAXI_02_0_wstrb;
  input SAXI_02_0_wvalid;
  input [32:0]SAXI_03_0_araddr;
  input [1:0]SAXI_03_0_arburst;
  //input [5:0]SAXI_03_0_arid;
  input [3:0]SAXI_03_0_arlen;
  output SAXI_03_0_arready;
  input [2:0]SAXI_03_0_arsize;
  input SAXI_03_0_arvalid;
  input [32:0]SAXI_03_0_awaddr;
  input [1:0]SAXI_03_0_awburst;
  //input [5:0]SAXI_03_0_awid;
  input [3:0]SAXI_03_0_awlen;
  output SAXI_03_0_awready;
  input [2:0]SAXI_03_0_awsize;
  input SAXI_03_0_awvalid;
  //output [5:0]SAXI_03_0_bid;
  input SAXI_03_0_bready;
  output [1:0]SAXI_03_0_bresp;
  output SAXI_03_0_bvalid;
  output [255:0]SAXI_03_0_rdata;
  //output [5:0]SAXI_03_0_rid;
  output SAXI_03_0_rlast;
  input SAXI_03_0_rready;
  output [1:0]SAXI_03_0_rresp;
  output SAXI_03_0_rvalid;
  input [255:0]SAXI_03_0_wdata;
  input SAXI_03_0_wlast;
  output SAXI_03_0_wready;
  input [31:0]SAXI_03_0_wstrb;
  input SAXI_03_0_wvalid;
  input [32:0]SAXI_04_0_araddr;
  input [1:0]SAXI_04_0_arburst;
  //input [5:0]SAXI_04_0_arid;
  input [3:0]SAXI_04_0_arlen;
  output SAXI_04_0_arready;
  input [2:0]SAXI_04_0_arsize;
  input SAXI_04_0_arvalid;
  input [32:0]SAXI_04_0_awaddr;
  input [1:0]SAXI_04_0_awburst;
  //input [5:0]SAXI_04_0_awid;
  input [3:0]SAXI_04_0_awlen;
  output SAXI_04_0_awready;
  input [2:0]SAXI_04_0_awsize;
  input SAXI_04_0_awvalid;
//  output [5:0]SAXI_04_0_bid;
  input SAXI_04_0_bready;
  output [1:0]SAXI_04_0_bresp;
  output SAXI_04_0_bvalid;
  output [255:0]SAXI_04_0_rdata;
  //output [5:0]SAXI_04_0_rid;
  output SAXI_04_0_rlast;
  input SAXI_04_0_rready;
  output [1:0]SAXI_04_0_rresp;
  output SAXI_04_0_rvalid;
  input [255:0]SAXI_04_0_wdata;
  input SAXI_04_0_wlast;
  output SAXI_04_0_wready;
  input [31:0]SAXI_04_0_wstrb;
  input SAXI_04_0_wvalid;
  input [32:0]SAXI_05_0_araddr;
  input [1:0]SAXI_05_0_arburst;
  //input [5:0]SAXI_05_0_arid;
  input [3:0]SAXI_05_0_arlen;
  output SAXI_05_0_arready;
  input [2:0]SAXI_05_0_arsize;
  input SAXI_05_0_arvalid;
  input [32:0]SAXI_05_0_awaddr;
  input [1:0]SAXI_05_0_awburst;
//  input [5:0]SAXI_05_0_awid;
  input [3:0]SAXI_05_0_awlen;
  output SAXI_05_0_awready;
  input [2:0]SAXI_05_0_awsize;
  input SAXI_05_0_awvalid;
  //output [5:0]SAXI_05_0_bid;
  input SAXI_05_0_bready;
  output [1:0]SAXI_05_0_bresp;
  output SAXI_05_0_bvalid;
  output [255:0]SAXI_05_0_rdata;
  //output [5:0]SAXI_05_0_rid;
  output SAXI_05_0_rlast;
  input SAXI_05_0_rready;
  output [1:0]SAXI_05_0_rresp;
  output SAXI_05_0_rvalid;
  input [255:0]SAXI_05_0_wdata;
  input SAXI_05_0_wlast;
  output SAXI_05_0_wready;
  input [31:0]SAXI_05_0_wstrb;
  input SAXI_05_0_wvalid;
  input [32:0]SAXI_06_0_araddr;
  input [1:0]SAXI_06_0_arburst;
  //input [5:0]SAXI_06_0_arid;
  input [3:0]SAXI_06_0_arlen;
  output SAXI_06_0_arready;
  input [2:0]SAXI_06_0_arsize;
  input SAXI_06_0_arvalid;
  input [32:0]SAXI_06_0_awaddr;
  input [1:0]SAXI_06_0_awburst;
//  input [5:0]SAXI_06_0_awid;
  input [3:0]SAXI_06_0_awlen;
  output SAXI_06_0_awready;
  input [2:0]SAXI_06_0_awsize;
  input SAXI_06_0_awvalid;
  //output [5:0]SAXI_06_0_bid;
  input SAXI_06_0_bready;
  output [1:0]SAXI_06_0_bresp;
  output SAXI_06_0_bvalid;
  output [255:0]SAXI_06_0_rdata;
  //output [5:0]SAXI_06_0_rid;
  output SAXI_06_0_rlast;
  input SAXI_06_0_rready;
  output [1:0]SAXI_06_0_rresp;
  output SAXI_06_0_rvalid;
  input [255:0]SAXI_06_0_wdata;
  input SAXI_06_0_wlast;
  output SAXI_06_0_wready;
  input [31:0]SAXI_06_0_wstrb;
  input SAXI_06_0_wvalid;
  input [32:0]SAXI_07_0_araddr;
  input [1:0]SAXI_07_0_arburst;
  //input [5:0]SAXI_07_0_arid;
  input [3:0]SAXI_07_0_arlen;
  output SAXI_07_0_arready;
  input [2:0]SAXI_07_0_arsize;
  input SAXI_07_0_arvalid;
  input [32:0]SAXI_07_0_awaddr;
  input [1:0]SAXI_07_0_awburst;
//  input [5:0]SAXI_07_0_awid;
  input [3:0]SAXI_07_0_awlen;
  output SAXI_07_0_awready;
  input [2:0]SAXI_07_0_awsize;
  input SAXI_07_0_awvalid;
  //output [5:0]SAXI_07_0_bid;
  input SAXI_07_0_bready;
  output [1:0]SAXI_07_0_bresp;
  output SAXI_07_0_bvalid;
  output [255:0]SAXI_07_0_rdata;
  //output [5:0]SAXI_07_0_rid;
  output SAXI_07_0_rlast;
  input SAXI_07_0_rready;
  output [1:0]SAXI_07_0_rresp;
  output SAXI_07_0_rvalid;
  input [255:0]SAXI_07_0_wdata;
  input SAXI_07_0_wlast;
  output SAXI_07_0_wready;
  input [31:0]SAXI_07_0_wstrb;
  input SAXI_07_0_wvalid;
  
  input [32:0]SAXI_08_0_araddr;
  input [1:0]SAXI_08_0_arburst;
  //input [5:0]SAXI_08_0_arid;
  input [3:0]SAXI_08_0_arlen;
  output SAXI_08_0_arready;
  input [2:0]SAXI_08_0_arsize;
  input SAXI_08_0_arvalid;
  input [32:0]SAXI_08_0_awaddr;
  input [1:0]SAXI_08_0_awburst;
//  input [5:0]SAXI_08_0_awid;
  input [3:0]SAXI_08_0_awlen;
  output SAXI_08_0_awready;
  input [2:0]SAXI_08_0_awsize;
  input SAXI_08_0_awvalid;
  //output [5:0]SAXI_08_0_bid;
  input SAXI_08_0_bready;
  output [1:0]SAXI_08_0_bresp;
  output SAXI_08_0_bvalid;
  output [255:0]SAXI_08_0_rdata;
  //output [5:0]SAXI_08_0_rid;
  output SAXI_08_0_rlast;
  input SAXI_08_0_rready;
  output [1:0]SAXI_08_0_rresp;
  output SAXI_08_0_rvalid;
  input [255:0]SAXI_08_0_wdata;
  input SAXI_08_0_wlast;
  output SAXI_08_0_wready;
  input [31:0]SAXI_08_0_wstrb;
  input SAXI_08_0_wvalid;
  
  input bx_interrupt;
  input [15:0]pci_express_x16_rxn;
  input [15:0]pci_express_x16_rxp;
  output [15:0]pci_express_x16_txn;
  output [15:0]pci_express_x16_txp;
  input pcie_perstn;
  input pcie_refclk_clk_n;
  input pcie_refclk_clk_p;
  input resetn;
  output [63:0]riscv_entry_0;
  output riscv_resetn_0;
  output [63:0]riscv_satp_0;
  output [63:0]riscv_stackptr_0;
  input [63:0]debug_0;
  input [63:0]debug_1;
  input rs232_uart_rxd;
  output rs232_uart_txd;
  input sysclk1_clk_n;
  input sysclk1_clk_p;

  wire RiscvNpu_clk;
  wire RiscvNpu_clk1;
  wire [0:0]RiscvNpu_resetn;
  wire [32:0]SAXI_01_0_araddr;
  wire [1:0]SAXI_01_0_arburst;
  wire [5:0]SAXI_01_0_arid;
  wire [3:0]SAXI_01_0_arlen;
  wire SAXI_01_0_arready;
  wire [2:0]SAXI_01_0_arsize;
  wire SAXI_01_0_arvalid;
  wire [32:0]SAXI_01_0_awaddr;
  wire [1:0]SAXI_01_0_awburst;
  wire [5:0]SAXI_01_0_awid;
  wire [3:0]SAXI_01_0_awlen;
  wire SAXI_01_0_awready;
  wire [2:0]SAXI_01_0_awsize;
  wire SAXI_01_0_awvalid;
  wire [5:0]SAXI_01_0_bid;
  wire SAXI_01_0_bready;
  wire [1:0]SAXI_01_0_bresp;
  wire SAXI_01_0_bvalid;
  wire [255:0]SAXI_01_0_rdata;
  wire [5:0]SAXI_01_0_rid;
  wire SAXI_01_0_rlast;
  wire SAXI_01_0_rready;
  wire [1:0]SAXI_01_0_rresp;
  wire SAXI_01_0_rvalid;
  wire [255:0]SAXI_01_0_wdata;
  wire SAXI_01_0_wlast;
  wire SAXI_01_0_wready;
  wire [31:0]SAXI_01_0_wstrb;
  wire SAXI_01_0_wvalid;
  wire [32:0]SAXI_02_0_araddr;
  wire [1:0]SAXI_02_0_arburst;
  wire [5:0]SAXI_02_0_arid;
  wire [3:0]SAXI_02_0_arlen;
  wire SAXI_02_0_arready;
  wire [2:0]SAXI_02_0_arsize;
  wire SAXI_02_0_arvalid;
  wire [32:0]SAXI_02_0_awaddr;
  wire [1:0]SAXI_02_0_awburst;
  wire [5:0]SAXI_02_0_awid;
  wire [3:0]SAXI_02_0_awlen;
  wire SAXI_02_0_awready;
  wire [2:0]SAXI_02_0_awsize;
  wire SAXI_02_0_awvalid;
  wire [5:0]SAXI_02_0_bid;
  wire SAXI_02_0_bready;
  wire [1:0]SAXI_02_0_bresp;
  wire SAXI_02_0_bvalid;
  wire [255:0]SAXI_02_0_rdata;
  wire [5:0]SAXI_02_0_rid;
  wire SAXI_02_0_rlast;
  wire SAXI_02_0_rready;
  wire [1:0]SAXI_02_0_rresp;
  wire SAXI_02_0_rvalid;
  wire [255:0]SAXI_02_0_wdata;
  wire SAXI_02_0_wlast;
  wire SAXI_02_0_wready;
  wire [31:0]SAXI_02_0_wstrb;
  wire SAXI_02_0_wvalid;
  wire [32:0]SAXI_03_0_araddr;
  wire [1:0]SAXI_03_0_arburst;
  wire [5:0]SAXI_03_0_arid;
  wire [3:0]SAXI_03_0_arlen;
  wire SAXI_03_0_arready;
  wire [2:0]SAXI_03_0_arsize;
  wire SAXI_03_0_arvalid;
  wire [32:0]SAXI_03_0_awaddr;
  wire [1:0]SAXI_03_0_awburst;
  wire [5:0]SAXI_03_0_awid;
  wire [3:0]SAXI_03_0_awlen;
  wire SAXI_03_0_awready;
  wire [2:0]SAXI_03_0_awsize;
  wire SAXI_03_0_awvalid;
  wire [5:0]SAXI_03_0_bid;
  wire SAXI_03_0_bready;
  wire [1:0]SAXI_03_0_bresp;
  wire SAXI_03_0_bvalid;
  wire [255:0]SAXI_03_0_rdata;
  wire [5:0]SAXI_03_0_rid;
  wire SAXI_03_0_rlast;
  wire SAXI_03_0_rready;
  wire [1:0]SAXI_03_0_rresp;
  wire SAXI_03_0_rvalid;
  wire [255:0]SAXI_03_0_wdata;
  wire SAXI_03_0_wlast;
  wire SAXI_03_0_wready;
  wire [31:0]SAXI_03_0_wstrb;
  wire SAXI_03_0_wvalid;
  wire [32:0]SAXI_04_0_araddr;
  wire [1:0]SAXI_04_0_arburst;
  wire [5:0]SAXI_04_0_arid;
  wire [3:0]SAXI_04_0_arlen;
  wire SAXI_04_0_arready;
  wire [2:0]SAXI_04_0_arsize;
  wire SAXI_04_0_arvalid;
  wire [32:0]SAXI_04_0_awaddr;
  wire [1:0]SAXI_04_0_awburst;
  wire [5:0]SAXI_04_0_awid;
  wire [3:0]SAXI_04_0_awlen;
  wire SAXI_04_0_awready;
  wire [2:0]SAXI_04_0_awsize;
  wire SAXI_04_0_awvalid;
  wire [5:0]SAXI_04_0_bid;
  wire SAXI_04_0_bready;
  wire [1:0]SAXI_04_0_bresp;
  wire SAXI_04_0_bvalid;
  wire [255:0]SAXI_04_0_rdata;
  wire [5:0]SAXI_04_0_rid;
  wire SAXI_04_0_rlast;
  wire SAXI_04_0_rready;
  wire [1:0]SAXI_04_0_rresp;
  wire SAXI_04_0_rvalid;
  wire [255:0]SAXI_04_0_wdata;
  wire SAXI_04_0_wlast;
  wire SAXI_04_0_wready;
  wire [31:0]SAXI_04_0_wstrb;
  wire SAXI_04_0_wvalid;
  wire [32:0]SAXI_05_0_araddr;
  wire [1:0]SAXI_05_0_arburst;
  wire [5:0]SAXI_05_0_arid;
  wire [3:0]SAXI_05_0_arlen;
  wire SAXI_05_0_arready;
  wire [2:0]SAXI_05_0_arsize;
  wire SAXI_05_0_arvalid;
  wire [32:0]SAXI_05_0_awaddr;
  wire [1:0]SAXI_05_0_awburst;
  wire [5:0]SAXI_05_0_awid;
  wire [3:0]SAXI_05_0_awlen;
  wire SAXI_05_0_awready;
  wire [2:0]SAXI_05_0_awsize;
  wire SAXI_05_0_awvalid;
  wire [5:0]SAXI_05_0_bid;
  wire SAXI_05_0_bready;
  wire [1:0]SAXI_05_0_bresp;
  wire SAXI_05_0_bvalid;
  wire [255:0]SAXI_05_0_rdata;
  wire [5:0]SAXI_05_0_rid;
  wire SAXI_05_0_rlast;
  wire SAXI_05_0_rready;
  wire [1:0]SAXI_05_0_rresp;
  wire SAXI_05_0_rvalid;
  wire [255:0]SAXI_05_0_wdata;
  wire SAXI_05_0_wlast;
  wire SAXI_05_0_wready;
  wire [31:0]SAXI_05_0_wstrb;
  wire SAXI_05_0_wvalid;
  wire [32:0]SAXI_06_0_araddr;
  wire [1:0]SAXI_06_0_arburst;
  wire [5:0]SAXI_06_0_arid;
  wire [3:0]SAXI_06_0_arlen;
  wire SAXI_06_0_arready;
  wire [2:0]SAXI_06_0_arsize;
  wire SAXI_06_0_arvalid;
  wire [32:0]SAXI_06_0_awaddr;
  wire [1:0]SAXI_06_0_awburst;
  wire [5:0]SAXI_06_0_awid;
  wire [3:0]SAXI_06_0_awlen;
  wire SAXI_06_0_awready;
  wire [2:0]SAXI_06_0_awsize;
  wire SAXI_06_0_awvalid;
  wire [5:0]SAXI_06_0_bid;
  wire SAXI_06_0_bready;
  wire [1:0]SAXI_06_0_bresp;
  wire SAXI_06_0_bvalid;
  wire [255:0]SAXI_06_0_rdata;
  wire [5:0]SAXI_06_0_rid;
  wire SAXI_06_0_rlast;
  wire SAXI_06_0_rready;
  wire [1:0]SAXI_06_0_rresp;
  wire SAXI_06_0_rvalid;
  wire [255:0]SAXI_06_0_wdata;
  wire SAXI_06_0_wlast;
  wire SAXI_06_0_wready;
  wire [31:0]SAXI_06_0_wstrb;
  wire SAXI_06_0_wvalid;
  wire [32:0]SAXI_07_0_araddr;
  wire [1:0]SAXI_07_0_arburst;
  wire [5:0]SAXI_07_0_arid;
  wire [3:0]SAXI_07_0_arlen;
  wire SAXI_07_0_arready;
  wire [2:0]SAXI_07_0_arsize;
  wire SAXI_07_0_arvalid;
  wire [32:0]SAXI_07_0_awaddr;
  wire [1:0]SAXI_07_0_awburst;
  wire [5:0]SAXI_07_0_awid;
  wire [3:0]SAXI_07_0_awlen;
  wire SAXI_07_0_awready;
  wire [2:0]SAXI_07_0_awsize;
  wire SAXI_07_0_awvalid;
  wire [5:0]SAXI_07_0_bid;
  wire SAXI_07_0_bready;
  wire [1:0]SAXI_07_0_bresp;
  wire SAXI_07_0_bvalid;
  wire [255:0]SAXI_07_0_rdata;
  wire [5:0]SAXI_07_0_rid;
  wire SAXI_07_0_rlast;
  wire SAXI_07_0_rready;
  wire [1:0]SAXI_07_0_rresp;
  wire SAXI_07_0_rvalid;
  wire [255:0]SAXI_07_0_wdata;
  wire SAXI_07_0_wlast;
  wire SAXI_07_0_wready;
  wire [31:0]SAXI_07_0_wstrb;
  wire SAXI_07_0_wvalid;
  
  wire [32:0]SAXI_08_0_araddr;
  wire [1:0]SAXI_08_0_arburst;
  wire [5:0]SAXI_08_0_arid;
  wire [3:0]SAXI_08_0_arlen;
  wire SAXI_08_0_arready;
  wire [2:0]SAXI_08_0_arsize;
  wire SAXI_08_0_arvalid;
  wire [32:0]SAXI_08_0_awaddr;
  wire [1:0]SAXI_08_0_awburst;
  wire [5:0]SAXI_08_0_awid;
  wire [3:0]SAXI_08_0_awlen;
  wire SAXI_08_0_awready;
  wire [2:0]SAXI_08_0_awsize;
  wire SAXI_08_0_awvalid;
  wire [5:0]SAXI_08_0_bid;
  wire SAXI_08_0_bready;
  wire [1:0]SAXI_08_0_bresp;
  wire SAXI_08_0_bvalid;
  wire [255:0]SAXI_08_0_rdata;
  wire [5:0]SAXI_08_0_rid;
  wire SAXI_08_0_rlast;
  wire SAXI_08_0_rready;
  wire [1:0]SAXI_08_0_rresp;
  wire SAXI_08_0_rvalid;
  wire [255:0]SAXI_08_0_wdata;
  wire SAXI_08_0_wlast;
  wire SAXI_08_0_wready;
  wire [31:0]SAXI_08_0_wstrb;
  wire SAXI_08_0_wvalid;
  
  wire bx_interrupt;
  wire [15:0]pci_express_x16_rxn;
  wire [15:0]pci_express_x16_rxp;
  wire [15:0]pci_express_x16_txn;
  wire [15:0]pci_express_x16_txp;
  wire pcie_perstn;
  wire pcie_refclk_clk_n;
  wire pcie_refclk_clk_p;
  wire resetn;
  wire [63:0]riscv_entry_0;
  wire riscv_resetn_0;
  wire [63:0]riscv_satp_0;
  wire [63:0]riscv_stackptr_0;
  wire [63:0]debug_0;
  wire [63:0]debug_1;
  wire rs232_uart_rxd;
  wire rs232_uart_txd;
  wire sysclk1_clk_n;
  wire sysclk1_clk_p;

  shell shell_i
       (.RiscvNpu_clk(RiscvNpu_clk),
        .RiscvNpu_clk1(RiscvNpu_clk1),
        .RiscvNpu_resetn(RiscvNpu_resetn),
        .SAXI_01_0_araddr(SAXI_01_0_araddr),
        .SAXI_01_0_arburst(SAXI_01_0_arburst),
        //.SAXI_01_0_arid(SAXI_01_0_arid),
        .SAXI_01_0_arlen(SAXI_01_0_arlen),
        .SAXI_01_0_arready(SAXI_01_0_arready),
        .SAXI_01_0_arsize(SAXI_01_0_arsize),
        .SAXI_01_0_arvalid(SAXI_01_0_arvalid),
        .SAXI_01_0_awaddr(SAXI_01_0_awaddr),
        .SAXI_01_0_awburst(SAXI_01_0_awburst),
        //.SAXI_01_0_awid(SAXI_01_0_awid),
        .SAXI_01_0_awlen(SAXI_01_0_awlen),
        .SAXI_01_0_awready(SAXI_01_0_awready),
        .SAXI_01_0_awsize(SAXI_01_0_awsize),
        .SAXI_01_0_awvalid(SAXI_01_0_awvalid),
        //.SAXI_01_0_bid(SAXI_01_0_bid),
        .SAXI_01_0_bready(SAXI_01_0_bready),
        .SAXI_01_0_bresp(SAXI_01_0_bresp),
        .SAXI_01_0_bvalid(SAXI_01_0_bvalid),
        .SAXI_01_0_rdata(SAXI_01_0_rdata),
        //.SAXI_01_0_rid(SAXI_01_0_rid),
        .SAXI_01_0_rlast(SAXI_01_0_rlast),
        .SAXI_01_0_rready(SAXI_01_0_rready),
        .SAXI_01_0_rresp(SAXI_01_0_rresp),
        .SAXI_01_0_rvalid(SAXI_01_0_rvalid),
        .SAXI_01_0_wdata(SAXI_01_0_wdata),
        .SAXI_01_0_wlast(SAXI_01_0_wlast),
        .SAXI_01_0_wready(SAXI_01_0_wready),
        .SAXI_01_0_wstrb(SAXI_01_0_wstrb),
        .SAXI_01_0_wvalid(SAXI_01_0_wvalid),
        .SAXI_02_0_araddr(SAXI_02_0_araddr),
        .SAXI_02_0_arburst(SAXI_02_0_arburst),
        //.SAXI_02_0_arid(SAXI_02_0_arid),
        .SAXI_02_0_arlen(SAXI_02_0_arlen),
        .SAXI_02_0_arready(SAXI_02_0_arready),
        .SAXI_02_0_arsize(SAXI_02_0_arsize),
        .SAXI_02_0_arvalid(SAXI_02_0_arvalid),
        .SAXI_02_0_awaddr(SAXI_02_0_awaddr),
        .SAXI_02_0_awburst(SAXI_02_0_awburst),
        //.SAXI_02_0_awid(SAXI_02_0_awid),
        .SAXI_02_0_awlen(SAXI_02_0_awlen),
        .SAXI_02_0_awready(SAXI_02_0_awready),
        .SAXI_02_0_awsize(SAXI_02_0_awsize),
        .SAXI_02_0_awvalid(SAXI_02_0_awvalid),
        //.SAXI_02_0_bid(SAXI_02_0_bid),
        .SAXI_02_0_bready(SAXI_02_0_bready),
        .SAXI_02_0_bresp(SAXI_02_0_bresp),
        .SAXI_02_0_bvalid(SAXI_02_0_bvalid),
        .SAXI_02_0_rdata(SAXI_02_0_rdata),
        //.SAXI_02_0_rid(SAXI_02_0_rid),
        .SAXI_02_0_rlast(SAXI_02_0_rlast),
        .SAXI_02_0_rready(SAXI_02_0_rready),
        .SAXI_02_0_rresp(SAXI_02_0_rresp),
        .SAXI_02_0_rvalid(SAXI_02_0_rvalid),
        .SAXI_02_0_wdata(SAXI_02_0_wdata),
        .SAXI_02_0_wlast(SAXI_02_0_wlast),
        .SAXI_02_0_wready(SAXI_02_0_wready),
        .SAXI_02_0_wstrb(SAXI_02_0_wstrb),
        .SAXI_02_0_wvalid(SAXI_02_0_wvalid),
        .SAXI_03_0_araddr(SAXI_03_0_araddr),
        .SAXI_03_0_arburst(SAXI_03_0_arburst),
        //.SAXI_03_0_arid(SAXI_03_0_arid),
        .SAXI_03_0_arlen(SAXI_03_0_arlen),
        .SAXI_03_0_arready(SAXI_03_0_arready),
        .SAXI_03_0_arsize(SAXI_03_0_arsize),
        .SAXI_03_0_arvalid(SAXI_03_0_arvalid),
        .SAXI_03_0_awaddr(SAXI_03_0_awaddr),
        .SAXI_03_0_awburst(SAXI_03_0_awburst),
        //.SAXI_03_0_awid(SAXI_03_0_awid),
        .SAXI_03_0_awlen(SAXI_03_0_awlen),
        .SAXI_03_0_awready(SAXI_03_0_awready),
        .SAXI_03_0_awsize(SAXI_03_0_awsize),
        .SAXI_03_0_awvalid(SAXI_03_0_awvalid),
        //.SAXI_03_0_bid(SAXI_03_0_bid),
        .SAXI_03_0_bready(SAXI_03_0_bready),
        .SAXI_03_0_bresp(SAXI_03_0_bresp),
        .SAXI_03_0_bvalid(SAXI_03_0_bvalid),
        .SAXI_03_0_rdata(SAXI_03_0_rdata),
        //.SAXI_03_0_rid(SAXI_03_0_rid),
        .SAXI_03_0_rlast(SAXI_03_0_rlast),
        .SAXI_03_0_rready(SAXI_03_0_rready),
        .SAXI_03_0_rresp(SAXI_03_0_rresp),
        .SAXI_03_0_rvalid(SAXI_03_0_rvalid),
        .SAXI_03_0_wdata(SAXI_03_0_wdata),
        .SAXI_03_0_wlast(SAXI_03_0_wlast),
        .SAXI_03_0_wready(SAXI_03_0_wready),
        .SAXI_03_0_wstrb(SAXI_03_0_wstrb),
        .SAXI_03_0_wvalid(SAXI_03_0_wvalid),
        .SAXI_04_0_araddr(SAXI_04_0_araddr),
        .SAXI_04_0_arburst(SAXI_04_0_arburst),
        //.SAXI_04_0_arid(SAXI_04_0_arid),
        .SAXI_04_0_arlen(SAXI_04_0_arlen),
        .SAXI_04_0_arready(SAXI_04_0_arready),
        .SAXI_04_0_arsize(SAXI_04_0_arsize),
        .SAXI_04_0_arvalid(SAXI_04_0_arvalid),
        .SAXI_04_0_awaddr(SAXI_04_0_awaddr),
        .SAXI_04_0_awburst(SAXI_04_0_awburst),
        //.SAXI_04_0_awid(SAXI_04_0_awid),
        .SAXI_04_0_awlen(SAXI_04_0_awlen),
        .SAXI_04_0_awready(SAXI_04_0_awready),
        .SAXI_04_0_awsize(SAXI_04_0_awsize),
        .SAXI_04_0_awvalid(SAXI_04_0_awvalid),
        //.SAXI_04_0_bid(SAXI_04_0_bid),
        .SAXI_04_0_bready(SAXI_04_0_bready),
        .SAXI_04_0_bresp(SAXI_04_0_bresp),
        .SAXI_04_0_bvalid(SAXI_04_0_bvalid),
        .SAXI_04_0_rdata(SAXI_04_0_rdata),
        //.SAXI_04_0_rid(SAXI_04_0_rid),
        .SAXI_04_0_rlast(SAXI_04_0_rlast),
        .SAXI_04_0_rready(SAXI_04_0_rready),
        .SAXI_04_0_rresp(SAXI_04_0_rresp),
        .SAXI_04_0_rvalid(SAXI_04_0_rvalid),
        .SAXI_04_0_wdata(SAXI_04_0_wdata),
        .SAXI_04_0_wlast(SAXI_04_0_wlast),
        .SAXI_04_0_wready(SAXI_04_0_wready),
        .SAXI_04_0_wstrb(SAXI_04_0_wstrb),
        .SAXI_04_0_wvalid(SAXI_04_0_wvalid),
        .SAXI_05_0_araddr(SAXI_05_0_araddr),
        .SAXI_05_0_arburst(SAXI_05_0_arburst),
        //.SAXI_05_0_arid(SAXI_05_0_arid),
        .SAXI_05_0_arlen(SAXI_05_0_arlen),
        .SAXI_05_0_arready(SAXI_05_0_arready),
        .SAXI_05_0_arsize(SAXI_05_0_arsize),
        .SAXI_05_0_arvalid(SAXI_05_0_arvalid),
        .SAXI_05_0_awaddr(SAXI_05_0_awaddr),
        .SAXI_05_0_awburst(SAXI_05_0_awburst),
        //.SAXI_05_0_awid(SAXI_05_0_awid),
        .SAXI_05_0_awlen(SAXI_05_0_awlen),
        .SAXI_05_0_awready(SAXI_05_0_awready),
        .SAXI_05_0_awsize(SAXI_05_0_awsize),
        .SAXI_05_0_awvalid(SAXI_05_0_awvalid),
        //.SAXI_05_0_bid(SAXI_05_0_bid),
        .SAXI_05_0_bready(SAXI_05_0_bready),
        .SAXI_05_0_bresp(SAXI_05_0_bresp),
        .SAXI_05_0_bvalid(SAXI_05_0_bvalid),
        .SAXI_05_0_rdata(SAXI_05_0_rdata),
        //.SAXI_05_0_rid(SAXI_05_0_rid),
        .SAXI_05_0_rlast(SAXI_05_0_rlast),
        .SAXI_05_0_rready(SAXI_05_0_rready),
        .SAXI_05_0_rresp(SAXI_05_0_rresp),
        .SAXI_05_0_rvalid(SAXI_05_0_rvalid),
        .SAXI_05_0_wdata(SAXI_05_0_wdata),
        .SAXI_05_0_wlast(SAXI_05_0_wlast),
        .SAXI_05_0_wready(SAXI_05_0_wready),
        .SAXI_05_0_wstrb(SAXI_05_0_wstrb),
        .SAXI_05_0_wvalid(SAXI_05_0_wvalid),
        .SAXI_06_0_araddr(SAXI_06_0_araddr),
        .SAXI_06_0_arburst(SAXI_06_0_arburst),
        //.SAXI_06_0_arid(SAXI_06_0_arid),
        .SAXI_06_0_arlen(SAXI_06_0_arlen),
        .SAXI_06_0_arready(SAXI_06_0_arready),
        .SAXI_06_0_arsize(SAXI_06_0_arsize),
        .SAXI_06_0_arvalid(SAXI_06_0_arvalid),
        .SAXI_06_0_awaddr(SAXI_06_0_awaddr),
        .SAXI_06_0_awburst(SAXI_06_0_awburst),
        //.SAXI_06_0_awid(SAXI_06_0_awid),
        .SAXI_06_0_awlen(SAXI_06_0_awlen),
        .SAXI_06_0_awready(SAXI_06_0_awready),
        .SAXI_06_0_awsize(SAXI_06_0_awsize),
        .SAXI_06_0_awvalid(SAXI_06_0_awvalid),
        //.SAXI_06_0_bid(SAXI_06_0_bid),
        .SAXI_06_0_bready(SAXI_06_0_bready),
        .SAXI_06_0_bresp(SAXI_06_0_bresp),
        .SAXI_06_0_bvalid(SAXI_06_0_bvalid),
        .SAXI_06_0_rdata(SAXI_06_0_rdata),
        //.SAXI_06_0_rid(SAXI_06_0_rid),
        .SAXI_06_0_rlast(SAXI_06_0_rlast),
        .SAXI_06_0_rready(SAXI_06_0_rready),
        .SAXI_06_0_rresp(SAXI_06_0_rresp),
        .SAXI_06_0_rvalid(SAXI_06_0_rvalid),
        .SAXI_06_0_wdata(SAXI_06_0_wdata),
        .SAXI_06_0_wlast(SAXI_06_0_wlast),
        .SAXI_06_0_wready(SAXI_06_0_wready),
        .SAXI_06_0_wstrb(SAXI_06_0_wstrb),
        .SAXI_06_0_wvalid(SAXI_06_0_wvalid),
        .SAXI_07_0_araddr(SAXI_07_0_araddr),
        .SAXI_07_0_arburst(SAXI_07_0_arburst),
        //.SAXI_07_0_arid(SAXI_07_0_arid),
        .SAXI_07_0_arlen(SAXI_07_0_arlen),
        .SAXI_07_0_arready(SAXI_07_0_arready),
        .SAXI_07_0_arsize(SAXI_07_0_arsize),
        .SAXI_07_0_arvalid(SAXI_07_0_arvalid),
        .SAXI_07_0_awaddr(SAXI_07_0_awaddr),
        .SAXI_07_0_awburst(SAXI_07_0_awburst),
        //.SAXI_07_0_awid(SAXI_07_0_awid),
        .SAXI_07_0_awlen(SAXI_07_0_awlen),
        .SAXI_07_0_awready(SAXI_07_0_awready),
        .SAXI_07_0_awsize(SAXI_07_0_awsize),
        .SAXI_07_0_awvalid(SAXI_07_0_awvalid),
        //.SAXI_07_0_bid(SAXI_07_0_bid),
        .SAXI_07_0_bready(SAXI_07_0_bready),
        .SAXI_07_0_bresp(SAXI_07_0_bresp),
        .SAXI_07_0_bvalid(SAXI_07_0_bvalid),
        .SAXI_07_0_rdata(SAXI_07_0_rdata),
        //.SAXI_07_0_rid(SAXI_07_0_rid),
        .SAXI_07_0_rlast(SAXI_07_0_rlast),
        .SAXI_07_0_rready(SAXI_07_0_rready),
        .SAXI_07_0_rresp(SAXI_07_0_rresp),
        .SAXI_07_0_rvalid(SAXI_07_0_rvalid),
        .SAXI_07_0_wdata(SAXI_07_0_wdata),
        .SAXI_07_0_wlast(SAXI_07_0_wlast),
        .SAXI_07_0_wready(SAXI_07_0_wready),
        .SAXI_07_0_wstrb(SAXI_07_0_wstrb),
        .SAXI_07_0_wvalid(SAXI_07_0_wvalid),
        
        .SAXI_08_0_araddr(SAXI_08_0_araddr),
        .SAXI_08_0_arburst(SAXI_08_0_arburst),
        //.SAXI_08_0_arid(SAXI_08_0_arid),
        .SAXI_08_0_arlen(SAXI_08_0_arlen),
        .SAXI_08_0_arready(SAXI_08_0_arready),
        .SAXI_08_0_arsize(SAXI_08_0_arsize),
        .SAXI_08_0_arvalid(SAXI_08_0_arvalid),
        .SAXI_08_0_awaddr(SAXI_08_0_awaddr),
        .SAXI_08_0_awburst(SAXI_08_0_awburst),
        //.SAXI_08_0_awid(SAXI_08_0_awid),
        .SAXI_08_0_awlen(SAXI_08_0_awlen),
        .SAXI_08_0_awready(SAXI_08_0_awready),
        .SAXI_08_0_awsize(SAXI_08_0_awsize),
        .SAXI_08_0_awvalid(SAXI_08_0_awvalid),
        //.SAXI_08_0_bid(SAXI_08_0_bid),
        .SAXI_08_0_bready(SAXI_08_0_bready),
        .SAXI_08_0_bresp(SAXI_08_0_bresp),
        .SAXI_08_0_bvalid(SAXI_08_0_bvalid),
        .SAXI_08_0_rdata(SAXI_08_0_rdata),
        //.SAXI_08_0_rid(SAXI_08_0_rid),
        .SAXI_08_0_rlast(SAXI_08_0_rlast),
        .SAXI_08_0_rready(SAXI_08_0_rready),
        .SAXI_08_0_rresp(SAXI_08_0_rresp),
        .SAXI_08_0_rvalid(SAXI_08_0_rvalid),
        .SAXI_08_0_wdata(SAXI_08_0_wdata),
        .SAXI_08_0_wlast(SAXI_08_0_wlast),
        .SAXI_08_0_wready(SAXI_08_0_wready),
        .SAXI_08_0_wstrb(SAXI_08_0_wstrb),
        .SAXI_08_0_wvalid(SAXI_08_0_wvalid),
        
        .bx_interrupt(bx_interrupt),
        .pci_express_x16_rxn(pci_express_x16_rxn),
        .pci_express_x16_rxp(pci_express_x16_rxp),
        .pci_express_x16_txn(pci_express_x16_txn),
        .pci_express_x16_txp(pci_express_x16_txp),
        .pcie_perstn(pcie_perstn),
        .pcie_refclk_clk_n(pcie_refclk_clk_n),
        .pcie_refclk_clk_p(pcie_refclk_clk_p),
        .resetn(resetn),
        .riscv_entry_0(riscv_entry_0),
        .riscv_resetn_0(riscv_resetn_0),
        .riscv_satp_0(riscv_satp_0),
        .riscv_stackptr_0(riscv_stackptr_0),
		.debug_0(debug_0),
        .debug_1(debug_1),
		.rs232_uart_rxd(rs232_uart_rxd),
		.rs232_uart_txd(rs232_uart_txd),
        .sysclk1_clk_n(sysclk1_clk_n),
        .sysclk1_clk_p(sysclk1_clk_p));
endmodule
