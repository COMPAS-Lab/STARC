//Copyright 1986-2020 Xilinx, Inc. All Rights Reserved.
//--------------------------------------------------------------------------------
//Tool Version: Vivado v.2020.1 (lin64) Build 2902540 Wed May 27 19:54:35 MDT 2020
//Date        : Tue Oct 18 10:21:42 2022
//Command     : generate_target RiscvNpu_wrapper.bd
//Design      : RiscvNpu_wrapper
//Purpose     : IP block netlist
//--------------------------------------------------------------------------------
`timescale 1 ps / 1 ps

module RiscvNpu_wrapper
   (M06_AXI_0_araddr,
    M06_AXI_0_arburst,
    M06_AXI_0_arcache,
    M06_AXI_0_arlen,
    M06_AXI_0_arlock,
    M06_AXI_0_arprot,
    M06_AXI_0_arqos,
    M06_AXI_0_arready,
    M06_AXI_0_arsize,
    M06_AXI_0_arvalid,
    M06_AXI_0_awaddr,
    M06_AXI_0_awburst,
    M06_AXI_0_awcache,
    M06_AXI_0_awlen,
    M06_AXI_0_awlock,
    M06_AXI_0_awprot,
    M06_AXI_0_awqos,
    M06_AXI_0_awready,
    M06_AXI_0_awsize,
    M06_AXI_0_awvalid,
    M06_AXI_0_bready,
    M06_AXI_0_bresp,
    M06_AXI_0_bvalid,
    M06_AXI_0_rdata,
    M06_AXI_0_rlast,
    M06_AXI_0_rready,
    M06_AXI_0_rresp,
    M06_AXI_0_rvalid,
    M06_AXI_0_wdata,
    M06_AXI_0_wlast,
    M06_AXI_0_wready,
    M06_AXI_0_wstrb,
    M06_AXI_0_wvalid,
    M_AXI_MM2S_0_araddr,
    M_AXI_MM2S_0_arburst,
    M_AXI_MM2S_0_arcache,
    M_AXI_MM2S_0_arlen,
    M_AXI_MM2S_0_arprot,
    M_AXI_MM2S_0_arready,
    M_AXI_MM2S_0_arsize,
    M_AXI_MM2S_0_arvalid,
    M_AXI_MM2S_0_rdata,
    M_AXI_MM2S_0_rlast,
    M_AXI_MM2S_0_rready,
    M_AXI_MM2S_0_rresp,
    M_AXI_MM2S_0_rvalid,
    M_AXI_MM2S_1_araddr,
    M_AXI_MM2S_1_arburst,
    M_AXI_MM2S_1_arcache,
    M_AXI_MM2S_1_arlen,
    M_AXI_MM2S_1_arprot,
    M_AXI_MM2S_1_arready,
    M_AXI_MM2S_1_arsize,
    M_AXI_MM2S_1_arvalid,
    M_AXI_MM2S_1_rdata,
    M_AXI_MM2S_1_rlast,
    M_AXI_MM2S_1_rready,
    M_AXI_MM2S_1_rresp,
    M_AXI_MM2S_1_rvalid,
    M_AXI_MM2S_2_araddr,
    M_AXI_MM2S_2_arburst,
    M_AXI_MM2S_2_arcache,
    M_AXI_MM2S_2_arlen,
    M_AXI_MM2S_2_arprot,
    M_AXI_MM2S_2_arready,
    M_AXI_MM2S_2_arsize,
    M_AXI_MM2S_2_arvalid,
    M_AXI_MM2S_2_rdata,
    M_AXI_MM2S_2_rlast,
    M_AXI_MM2S_2_rready,
    M_AXI_MM2S_2_rresp,
    M_AXI_MM2S_2_rvalid,
    M_AXI_MM2S_3_araddr,
    M_AXI_MM2S_3_arburst,
    M_AXI_MM2S_3_arcache,
    M_AXI_MM2S_3_arlen,
    M_AXI_MM2S_3_arprot,
    M_AXI_MM2S_3_arready,
    M_AXI_MM2S_3_arsize,
    M_AXI_MM2S_3_arvalid,
    M_AXI_MM2S_3_rdata,
    M_AXI_MM2S_3_rlast,
    M_AXI_MM2S_3_rready,
    M_AXI_MM2S_3_rresp,
    M_AXI_MM2S_3_rvalid,
    M_AXI_MM2S_4_araddr,
    M_AXI_MM2S_4_arburst,
    M_AXI_MM2S_4_arcache,
    M_AXI_MM2S_4_arlen,
    M_AXI_MM2S_4_arprot,
    M_AXI_MM2S_4_arready,
    M_AXI_MM2S_4_arsize,
    M_AXI_MM2S_4_arvalid,
    M_AXI_MM2S_4_rdata,
    M_AXI_MM2S_4_rlast,
    M_AXI_MM2S_4_rready,
    M_AXI_MM2S_4_rresp,
    M_AXI_MM2S_4_rvalid,
    
    M_AXI_MM2S_5_araddr,
    M_AXI_MM2S_5_arburst,
    M_AXI_MM2S_5_arcache,
    M_AXI_MM2S_5_arlen,
    M_AXI_MM2S_5_arprot,
    M_AXI_MM2S_5_arready,
    M_AXI_MM2S_5_arsize,
    M_AXI_MM2S_5_arvalid,
    M_AXI_MM2S_5_rdata,
    M_AXI_MM2S_5_rlast,
    M_AXI_MM2S_5_rready,
    M_AXI_MM2S_5_rresp,
    M_AXI_MM2S_5_rvalid,
    
    M_AXI_S2MM_0_awaddr,
    M_AXI_S2MM_0_awburst,
    M_AXI_S2MM_0_awcache,
    M_AXI_S2MM_0_awlen,
    M_AXI_S2MM_0_awprot,
    M_AXI_S2MM_0_awready,
    M_AXI_S2MM_0_awsize,
    //M_AXI_S2MM_0_awuser,
    M_AXI_S2MM_0_awvalid,
    M_AXI_S2MM_0_bready,
    M_AXI_S2MM_0_bresp,
    M_AXI_S2MM_0_bvalid,
    M_AXI_S2MM_0_wdata,
    M_AXI_S2MM_0_wlast,
    M_AXI_S2MM_0_wready,
    M_AXI_S2MM_0_wstrb,
    M_AXI_S2MM_0_wvalid,
    Op1_0,
    entry_0,
    satp_0,
    stackptr_0,
	debug_0,
	debug_1,
    clk,
    clk1,
    resetn);
  input  [0:0]Op1_0;
  output [31:0]M06_AXI_0_araddr;
  output [1:0]M06_AXI_0_arburst;
  output [3:0]M06_AXI_0_arcache;
  output [7:0]M06_AXI_0_arlen;
  output [0:0]M06_AXI_0_arlock;
  output [2:0]M06_AXI_0_arprot;
  output [3:0]M06_AXI_0_arqos;
  input M06_AXI_0_arready;
  output [2:0]M06_AXI_0_arsize;
  output M06_AXI_0_arvalid;
  output [31:0]M06_AXI_0_awaddr;
  output [1:0]M06_AXI_0_awburst;
  output [3:0]M06_AXI_0_awcache;
  output [7:0]M06_AXI_0_awlen;
  output [0:0]M06_AXI_0_awlock;
  output [2:0]M06_AXI_0_awprot;
  output [3:0]M06_AXI_0_awqos;
  input M06_AXI_0_awready;
  output [2:0]M06_AXI_0_awsize;
  output M06_AXI_0_awvalid;
  output M06_AXI_0_bready;
  input [1:0]M06_AXI_0_bresp;
  input M06_AXI_0_bvalid;
  input [255:0]M06_AXI_0_rdata;
  input M06_AXI_0_rlast;
  output M06_AXI_0_rready;
  input [1:0]M06_AXI_0_rresp;
  input M06_AXI_0_rvalid;
  output [255:0]M06_AXI_0_wdata;
  output M06_AXI_0_wlast;
  input M06_AXI_0_wready;
  output [31:0]M06_AXI_0_wstrb;
  output M06_AXI_0_wvalid;
  output [63:0]M_AXI_MM2S_0_araddr;
  output [1:0]M_AXI_MM2S_0_arburst;
  output [3:0]M_AXI_MM2S_0_arcache;
  output [7:0]M_AXI_MM2S_0_arlen;
  output [2:0]M_AXI_MM2S_0_arprot;
  input M_AXI_MM2S_0_arready;
  output [2:0]M_AXI_MM2S_0_arsize;
  output M_AXI_MM2S_0_arvalid;
  input [255:0]M_AXI_MM2S_0_rdata;
  input M_AXI_MM2S_0_rlast;
  output M_AXI_MM2S_0_rready;
  input [1:0]M_AXI_MM2S_0_rresp;
  input M_AXI_MM2S_0_rvalid;
  output [63:0]M_AXI_MM2S_1_araddr;
  output [1:0]M_AXI_MM2S_1_arburst;
  output [3:0]M_AXI_MM2S_1_arcache;
  output [7:0]M_AXI_MM2S_1_arlen;
  output [2:0]M_AXI_MM2S_1_arprot;
  input M_AXI_MM2S_1_arready;
  output [2:0]M_AXI_MM2S_1_arsize;
  output M_AXI_MM2S_1_arvalid;
  input [255:0]M_AXI_MM2S_1_rdata;
  input M_AXI_MM2S_1_rlast;
  output M_AXI_MM2S_1_rready;
  input [1:0]M_AXI_MM2S_1_rresp;
  input M_AXI_MM2S_1_rvalid;
  output [63:0]M_AXI_MM2S_2_araddr;
  output [1:0]M_AXI_MM2S_2_arburst;
  output [3:0]M_AXI_MM2S_2_arcache;
  output [7:0]M_AXI_MM2S_2_arlen;
  output [2:0]M_AXI_MM2S_2_arprot;
  input M_AXI_MM2S_2_arready;
  output [2:0]M_AXI_MM2S_2_arsize;
  output M_AXI_MM2S_2_arvalid;
  input [255:0]M_AXI_MM2S_2_rdata;
  input M_AXI_MM2S_2_rlast;
  output M_AXI_MM2S_2_rready;
  input [1:0]M_AXI_MM2S_2_rresp;
  input M_AXI_MM2S_2_rvalid;
  output [63:0]M_AXI_MM2S_3_araddr;
  output [1:0]M_AXI_MM2S_3_arburst;
  output [3:0]M_AXI_MM2S_3_arcache;
  output [7:0]M_AXI_MM2S_3_arlen;
  output [2:0]M_AXI_MM2S_3_arprot;
  input M_AXI_MM2S_3_arready;
  output [2:0]M_AXI_MM2S_3_arsize;
  output M_AXI_MM2S_3_arvalid;
  input [255:0]M_AXI_MM2S_3_rdata;
  input M_AXI_MM2S_3_rlast;
  output M_AXI_MM2S_3_rready;
  input [1:0]M_AXI_MM2S_3_rresp;
  input M_AXI_MM2S_3_rvalid;
  
  output [63:0]M_AXI_MM2S_5_araddr;
  output [1:0]M_AXI_MM2S_5_arburst;
  output [3:0]M_AXI_MM2S_5_arcache;
  output [7:0]M_AXI_MM2S_5_arlen;
  output [2:0]M_AXI_MM2S_5_arprot;
  input M_AXI_MM2S_5_arready;
  output [2:0]M_AXI_MM2S_5_arsize;
  output M_AXI_MM2S_5_arvalid;
  input [255:0]M_AXI_MM2S_5_rdata;
  input M_AXI_MM2S_5_rlast;
  output M_AXI_MM2S_5_rready;
  input [1:0]M_AXI_MM2S_5_rresp;
  input M_AXI_MM2S_5_rvalid;
  
  output [63:0]M_AXI_MM2S_4_araddr;
  output [1:0]M_AXI_MM2S_4_arburst;
  output [3:0]M_AXI_MM2S_4_arcache;
  output [7:0]M_AXI_MM2S_4_arlen;
  output [2:0]M_AXI_MM2S_4_arprot;
  input M_AXI_MM2S_4_arready;
  output [2:0]M_AXI_MM2S_4_arsize;
  output M_AXI_MM2S_4_arvalid;
  input [255:0]M_AXI_MM2S_4_rdata;
  input M_AXI_MM2S_4_rlast;
  output M_AXI_MM2S_4_rready;
  input [1:0]M_AXI_MM2S_4_rresp;
  input M_AXI_MM2S_4_rvalid;
  output [63:0]M_AXI_S2MM_0_awaddr;
  output [1:0]M_AXI_S2MM_0_awburst;
  output [3:0]M_AXI_S2MM_0_awcache;
  output [7:0]M_AXI_S2MM_0_awlen;
  output [2:0]M_AXI_S2MM_0_awprot;
  input M_AXI_S2MM_0_awready;
  output [2:0]M_AXI_S2MM_0_awsize;
  //output [3:0]M_AXI_S2MM_0_awuser;
  output M_AXI_S2MM_0_awvalid;
  output M_AXI_S2MM_0_bready;
  input [1:0]M_AXI_S2MM_0_bresp;
  input M_AXI_S2MM_0_bvalid;
  output [255:0]M_AXI_S2MM_0_wdata;
  output M_AXI_S2MM_0_wlast;
  input M_AXI_S2MM_0_wready;
  output [31:0]M_AXI_S2MM_0_wstrb;
  output M_AXI_S2MM_0_wvalid;
  input clk;
  input clk1;
  input resetn;
  input [63:0]entry_0;
  input [63:0]satp_0;
  input [63:0]stackptr_0; 
  output [63:0]debug_0;
  output [63:0]debug_1;  

  wire [0:0]Op1_0;
  wire [31:0]M06_AXI_0_araddr;
  wire [1:0]M06_AXI_0_arburst;
  wire [3:0]M06_AXI_0_arcache;
  wire [7:0]M06_AXI_0_arlen;
  wire [0:0]M06_AXI_0_arlock;
  wire [2:0]M06_AXI_0_arprot;
  wire [3:0]M06_AXI_0_arqos;
  wire M06_AXI_0_arready;
  wire [2:0]M06_AXI_0_arsize;
  wire M06_AXI_0_arvalid;
  wire [31:0]M06_AXI_0_awaddr;
  wire [1:0]M06_AXI_0_awburst;
  wire [3:0]M06_AXI_0_awcache;
  wire [7:0]M06_AXI_0_awlen;
  wire [0:0]M06_AXI_0_awlock;
  wire [2:0]M06_AXI_0_awprot;
  wire [3:0]M06_AXI_0_awqos;
  wire M06_AXI_0_awready;
  wire [2:0]M06_AXI_0_awsize;
  wire M06_AXI_0_awvalid;
  wire M06_AXI_0_bready;
  wire [1:0]M06_AXI_0_bresp;
  wire M06_AXI_0_bvalid;
  wire [255:0]M06_AXI_0_rdata;
  wire M06_AXI_0_rlast;
  wire M06_AXI_0_rready;
  wire [1:0]M06_AXI_0_rresp;
  wire M06_AXI_0_rvalid;
  wire [255:0]M06_AXI_0_wdata;
  wire M06_AXI_0_wlast;
  wire M06_AXI_0_wready;
  wire [31:0]M06_AXI_0_wstrb;
  wire M06_AXI_0_wvalid;
  wire [255:0]M_AXIS_MM2S_0_tdata;
  wire M_AXIS_MM2S_0_tlast;
  wire M_AXIS_MM2S_0_tready;
  wire M_AXIS_MM2S_0_tvalid;
  wire [255:0]M_AXIS_MM2S_1_tdata;
  wire M_AXIS_MM2S_1_tlast;
  wire M_AXIS_MM2S_1_tready;
  wire M_AXIS_MM2S_1_tvalid;
  wire [255:0]M_AXIS_MM2S_2_tdata;
  wire M_AXIS_MM2S_2_tlast;
  wire M_AXIS_MM2S_2_tready;
  wire M_AXIS_MM2S_2_tvalid;
  wire [255:0]M_AXIS_MM2S_3_tdata;
  wire M_AXIS_MM2S_3_tlast;
  wire M_AXIS_MM2S_3_tready;
  wire M_AXIS_MM2S_3_tvalid;
  
  wire [255:0]M_AXIS_MM2S_4_tdata;
  wire [4:0]M_AXIS_MM2S_4_tid;
  wire [4:0]M_AXIS_MM2S_4_tdest;
  wire M_AXIS_MM2S_4_tlast;
  wire M_AXIS_MM2S_4_tready;
  wire M_AXIS_MM2S_4_tvalid;
  
  wire [7:0]M_AXIS_MM2S_STS_0_tdata;
  wire M_AXIS_MM2S_STS_0_tvalid;
  wire M_AXIS_MM2S_STS_0_tready;
  
  wire [4:0]M_AXIS_MM2S_0_tid;
  wire [4:0]M_AXIS_MM2S_0_tdest;
  
  wire [63:0]M_AXI_MM2S_0_araddr;
  wire [1:0]M_AXI_MM2S_0_arburst;
  wire [3:0]M_AXI_MM2S_0_arcache;
  wire [7:0]M_AXI_MM2S_0_arlen;
  wire [2:0]M_AXI_MM2S_0_arprot;
  wire M_AXI_MM2S_0_arready;
  wire [2:0]M_AXI_MM2S_0_arsize;
  wire M_AXI_MM2S_0_arvalid;
  wire [255:0]M_AXI_MM2S_0_rdata;
  wire M_AXI_MM2S_0_rlast;
  wire M_AXI_MM2S_0_rready;
  wire [1:0]M_AXI_MM2S_0_rresp;
  wire M_AXI_MM2S_0_rvalid;
  wire [63:0]M_AXI_MM2S_1_araddr;
  wire [1:0]M_AXI_MM2S_1_arburst;
  wire [3:0]M_AXI_MM2S_1_arcache;
  wire [7:0]M_AXI_MM2S_1_arlen;
  wire [2:0]M_AXI_MM2S_1_arprot;
  wire M_AXI_MM2S_1_arready;
  wire [2:0]M_AXI_MM2S_1_arsize;
  wire M_AXI_MM2S_1_arvalid;
  wire [255:0]M_AXI_MM2S_1_rdata;
  wire M_AXI_MM2S_1_rlast;
  wire M_AXI_MM2S_1_rready;
  wire [1:0]M_AXI_MM2S_1_rresp;
  wire M_AXI_MM2S_1_rvalid;
  wire [63:0]M_AXI_MM2S_2_araddr;
  wire [1:0]M_AXI_MM2S_2_arburst;
  wire [3:0]M_AXI_MM2S_2_arcache;
  wire [7:0]M_AXI_MM2S_2_arlen;
  wire [0:0]M_AXI_MM2S_2_arlock;
  wire [2:0]M_AXI_MM2S_2_arprot;
  wire [3:0]M_AXI_MM2S_2_arqos;
  wire M_AXI_MM2S_2_arready;
  wire [3:0]M_AXI_MM2S_2_arregion;
  wire [2:0]M_AXI_MM2S_2_arsize;
  wire M_AXI_MM2S_2_arvalid;
  wire [255:0]M_AXI_MM2S_2_rdata;
  wire M_AXI_MM2S_2_rlast;
  wire M_AXI_MM2S_2_rready;
  wire [1:0]M_AXI_MM2S_2_rresp;
  wire M_AXI_MM2S_2_rvalid;
  wire [63:0]M_AXI_MM2S_3_araddr;
  wire [1:0]M_AXI_MM2S_3_arburst;
  wire [3:0]M_AXI_MM2S_3_arcache;
  wire [7:0]M_AXI_MM2S_3_arlen;
  wire [2:0]M_AXI_MM2S_3_arprot;
  wire M_AXI_MM2S_3_arready;
  wire [2:0]M_AXI_MM2S_3_arsize;
  wire M_AXI_MM2S_3_arvalid;
  wire [255:0]M_AXI_MM2S_3_rdata;
  wire M_AXI_MM2S_3_rlast;
  wire M_AXI_MM2S_3_rready;
  wire [1:0]M_AXI_MM2S_3_rresp;
  wire M_AXI_MM2S_3_rvalid;
  
  wire [63:0]M_AXI_MM2S_5_araddr;
  wire [1:0]M_AXI_MM2S_5_arburst;
  wire [3:0]M_AXI_MM2S_5_arcache;
  wire [7:0]M_AXI_MM2S_5_arlen;
  wire [2:0]M_AXI_MM2S_5_arprot;
  wire M_AXI_MM2S_5_arready;
  wire [2:0]M_AXI_MM2S_5_arsize;
  wire M_AXI_MM2S_5_arvalid;
  wire [255:0]M_AXI_MM2S_5_rdata;
  wire M_AXI_MM2S_5_rlast;
  wire M_AXI_MM2S_5_rready;
  wire [1:0]M_AXI_MM2S_5_rresp;
  wire M_AXI_MM2S_5_rvalid;
  
  wire [63:0]M_AXI_MM2S_4_araddr;
  wire [1:0]M_AXI_MM2S_4_arburst;
  wire [3:0]M_AXI_MM2S_4_arcache;
  wire [7:0]M_AXI_MM2S_4_arlen;
  wire [2:0]M_AXI_MM2S_4_arprot;
  wire M_AXI_MM2S_4_arready;
  wire [2:0]M_AXI_MM2S_4_arsize;
  wire M_AXI_MM2S_4_arvalid;
  wire [255:0]M_AXI_MM2S_4_rdata;
  wire M_AXI_MM2S_4_rlast;
  wire M_AXI_MM2S_4_rready;
  wire [1:0]M_AXI_MM2S_4_rresp;
  wire M_AXI_MM2S_4_rvalid;
  wire [63:0]M_AXI_S2MM_0_awaddr;
  wire [1:0]M_AXI_S2MM_0_awburst;
  wire [3:0]M_AXI_S2MM_0_awcache;
  wire [7:0]M_AXI_S2MM_0_awlen;
  wire [2:0]M_AXI_S2MM_0_awprot;
  wire M_AXI_S2MM_0_awready;
  wire [2:0]M_AXI_S2MM_0_awsize;
  //wire [3:0]M_AXI_S2MM_0_awuser;
  wire M_AXI_S2MM_0_awvalid;
  wire M_AXI_S2MM_0_bready;
  wire [1:0]M_AXI_S2MM_0_bresp;
  wire M_AXI_S2MM_0_bvalid;
  wire [255:0]M_AXI_S2MM_0_wdata;
  wire M_AXI_S2MM_0_wlast;
  wire M_AXI_S2MM_0_wready;
  wire [31:0]M_AXI_S2MM_0_wstrb;
  wire M_AXI_S2MM_0_wvalid;
  wire [255:0]axi_dma_0_M_AXIS_MM2S_tdata;
  wire [4:0]axi_dma_0_M_AXIS_MM2S_tdest;
  wire [4:0]axi_dma_0_M_AXIS_MM2S_tid;
  wire axi_dma_0_M_AXIS_MM2S_tlast;
  wire axi_dma_0_M_AXIS_MM2S_tready;
  wire axi_dma_0_M_AXIS_MM2S_tvalid;
  wire clk;
  wire clk1;
  wire [255:0]npu_top_0_npu2dma_axis_tdata;
  wire [4:0]npu_top_0_npu2dma_axis_tdest;
  wire [4:0]npu_top_0_npu2dma_axis_tid;
  wire npu_top_0_npu2dma_axis_tlast;
  wire npu_top_0_npu2dma_axis_tready;
  wire [3:0]npu_top_0_npu2dma_axis_tuser;
  wire npu_top_0_npu2dma_axis_tvalid;
  wire resetn;
  wire [63:0]riscv_top_0_m_axi_araddr;
  wire [1:0]riscv_top_0_m_axi_arburst;
  wire [3:0]riscv_top_0_m_axi_arcache;
  wire [12:0]riscv_top_0_m_axi_arid;
  wire [7:0]riscv_top_0_m_axi_arlen;
  wire [0:0]riscv_top_0_m_axi_arlock;
  wire [2:0]riscv_top_0_m_axi_arprot;
  wire [3:0]riscv_top_0_m_axi_arqos;
  wire riscv_top_0_m_axi_arready;
  wire [2:0]riscv_top_0_m_axi_arsize;
  wire riscv_top_0_m_axi_arvalid;
  wire [63:0]riscv_top_0_m_axi_awaddr;
  wire [1:0]riscv_top_0_m_axi_awburst;
  wire [3:0]riscv_top_0_m_axi_awcache;
  wire [12:0]riscv_top_0_m_axi_awid;
  wire [7:0]riscv_top_0_m_axi_awlen;
  wire [0:0]riscv_top_0_m_axi_awlock;
  wire [2:0]riscv_top_0_m_axi_awprot;
  wire [3:0]riscv_top_0_m_axi_awqos;
  wire riscv_top_0_m_axi_awready;
  wire [2:0]riscv_top_0_m_axi_awsize;
  wire riscv_top_0_m_axi_awvalid;
  wire [12:0]riscv_top_0_m_axi_bid;
  wire riscv_top_0_m_axi_bready;
  wire [1:0]riscv_top_0_m_axi_bresp;
  wire riscv_top_0_m_axi_bvalid;
  wire [63:0]riscv_top_0_m_axi_rdata;
  wire [12:0]riscv_top_0_m_axi_rid;
  wire riscv_top_0_m_axi_rlast;
  wire riscv_top_0_m_axi_rready;
  wire [1:0]riscv_top_0_m_axi_rresp;
  wire riscv_top_0_m_axi_rvalid;
  wire [63:0]riscv_top_0_m_axi_wdata;
  wire riscv_top_0_m_axi_wlast;
  wire riscv_top_0_m_axi_wready;
  wire [7:0]riscv_top_0_m_axi_wstrb;
  wire riscv_top_0_m_axi_wvalid;
  wire [63:0]entry_0;
  wire [63:0]satp_0;
  wire [63:0]stackptr_0;
  wire [63:0]debug_0;
  wire [63:0]debug_1;
  wire npu_top_0_npu_inst_ready;  
  wire [63:0]npu_top_0_csr_rdata;
  wire [71:0]riscv_top_0_npu_inst_data;
  wire riscv_top_0_npu_inst_valid;
  wire npu_top_0_datamove_inst_ready; 
  wire [71:0]riscv_top_0_datamove_inst_data;
  wire riscv_top_0_datamove_inst_valid;
  wire [11:0]riscv_top_0_csr_addr;
  wire riscv_top_0_csr_en;
  wire riscv_top_0_csr_ren;
  //wire [63:0]riscv_top_0_csr_wdata;
  //wire riscv_top_0_csr_wen;
  
  wire  [71:0] S_AXIS_MM2S_CMD_MISC_tdata;
  wire S_AXIS_MM2S_CMD_MISC_tready;
  wire  S_AXIS_MM2S_CMD_MISC_tvalid;
  wire  [71:0] S_AXIS_MM2S_CMD_MRF_tdata;
  wire S_AXIS_MM2S_CMD_MRF_tready;
  wire  S_AXIS_MM2S_CMD_MRF_tvalid;
  wire  [71:0] S_AXIS_MM2S_CMD_ROW1_tdata;
  wire S_AXIS_MM2S_CMD_ROW1_tready;
  wire  S_AXIS_MM2S_CMD_ROW1_tvalid;
  wire  [71:0] S_AXIS_MM2S_CMD_ROW2_tdata;
  wire S_AXIS_MM2S_CMD_ROW2_tready;
  wire  S_AXIS_MM2S_CMD_ROW2_tvalid;
  wire  [71:0] S_AXIS_MM2S_CMD_ROW3_tdata;
  wire S_AXIS_MM2S_CMD_ROW3_tready;
  wire  S_AXIS_MM2S_CMD_ROW3_tvalid;
  wire  [71:0] S_AXIS_MM2S_CMD_ROW4_tdata;
  wire S_AXIS_MM2S_CMD_ROW4_tready;
  wire  S_AXIS_MM2S_CMD_ROW4_tvalid;
  wire  [71:0] S_AXIS_S2MM_CMD_OUTPUT_tdata;
  wire S_AXIS_S2MM_CMD_OUTPUT_tready;
  wire  S_AXIS_S2MM_CMD_OUTPUT_tvalid;
  wire [71:0] datamove_inst;
  wire  datamove_inst_ready;
  wire datamove_inst_valid;
  
  perf_monitor perf_monitor_0
  (
  .clk(clk),
   .npu_inst(riscv_top_0_npu_inst_data),
   .npu_inst_ready(npu_top_0_npu_inst_ready),
   .npu_inst_valid(riscv_top_0_npu_inst_valid),
   .resetn(resetn),
   
   //Row input 1
   .M_AXIS_MM2S_0_tvalid(M_AXIS_MM2S_0_tvalid),
   .M_AXIS_MM2S_0_tready(M_AXIS_MM2S_0_tready),
   //Row input 2
   .M_AXIS_MM2S_1_tvalid(M_AXIS_MM2S_1_tvalid),
   .M_AXIS_MM2S_1_tready(M_AXIS_MM2S_1_tready),
   //Row input 3
   .M_AXIS_MM2S_2_tvalid(M_AXIS_MM2S_2_tvalid),
   .M_AXIS_MM2S_2_tready(M_AXIS_MM2S_2_tready),
   //Row input 4
   .M_AXIS_MM2S_3_tvalid(M_AXIS_MM2S_3_tvalid),
   .M_AXIS_MM2S_3_tready(M_AXIS_MM2S_3_tready),
   //MRF input
   .M_AXIS_MM2S_4_tvalid(M_AXIS_MM2S_4_tvalid),
   .M_AXIS_MM2S_4_tready(M_AXIS_MM2S_4_tready),
   //MFU & misc input
   .dma2npu_axis_tready(axi_dma_0_M_AXIS_MM2S_tready),
   .dma2npu_axis_tvalid(axi_dma_0_M_AXIS_MM2S_tvalid),
   //NPU output
   .npu2dma_axis_tready(npu_top_0_npu2dma_axis_tready),
   .npu2dma_axis_tvalid(npu_top_0_npu2dma_axis_tvalid),
   
   .debug_0(debug_0),
   .debug_1(debug_1)
   );
  
  data_controller data_controller_0
  (.clk(clk),
  .slow_clk(clk1),
  
   .S_AXIS_MM2S_CMD_MISC_tdata      (S_AXIS_MM2S_CMD_MISC_tdata   ),
   .S_AXIS_MM2S_CMD_MISC_tready     (S_AXIS_MM2S_CMD_MISC_tready  ),
   .S_AXIS_MM2S_CMD_MISC_tvalid     (S_AXIS_MM2S_CMD_MISC_tvalid  ),
   .S_AXIS_MM2S_CMD_MRF_tdata       (S_AXIS_MM2S_CMD_MRF_tdata    ),
   .S_AXIS_MM2S_CMD_MRF_tready      (S_AXIS_MM2S_CMD_MRF_tready   ),
   .S_AXIS_MM2S_CMD_MRF_tvalid      (S_AXIS_MM2S_CMD_MRF_tvalid   ),
   .S_AXIS_MM2S_CMD_ROW1_tdata      (S_AXIS_MM2S_CMD_ROW1_tdata   ),
   .S_AXIS_MM2S_CMD_ROW1_tready     (S_AXIS_MM2S_CMD_ROW1_tready  ),
   .S_AXIS_MM2S_CMD_ROW1_tvalid     (S_AXIS_MM2S_CMD_ROW1_tvalid  ),
   .S_AXIS_MM2S_CMD_ROW2_tdata      (S_AXIS_MM2S_CMD_ROW2_tdata   ),
   .S_AXIS_MM2S_CMD_ROW2_tready     (S_AXIS_MM2S_CMD_ROW2_tready  ),
   .S_AXIS_MM2S_CMD_ROW2_tvalid     (S_AXIS_MM2S_CMD_ROW2_tvalid  ),
   .S_AXIS_MM2S_CMD_ROW3_tdata      (S_AXIS_MM2S_CMD_ROW3_tdata   ),
   .S_AXIS_MM2S_CMD_ROW3_tready     (S_AXIS_MM2S_CMD_ROW3_tready  ),
   .S_AXIS_MM2S_CMD_ROW3_tvalid     (S_AXIS_MM2S_CMD_ROW3_tvalid  ),
   .S_AXIS_MM2S_CMD_ROW4_tdata      (S_AXIS_MM2S_CMD_ROW4_tdata   ),
   .S_AXIS_MM2S_CMD_ROW4_tready     (S_AXIS_MM2S_CMD_ROW4_tready  ),
   .S_AXIS_MM2S_CMD_ROW4_tvalid     (S_AXIS_MM2S_CMD_ROW4_tvalid  ),
   .S_AXIS_S2MM_CMD_OUTPUT_tdata    (S_AXIS_S2MM_CMD_OUTPUT_tdata ),
   .S_AXIS_S2MM_CMD_OUTPUT_tready   (S_AXIS_S2MM_CMD_OUTPUT_tready),
   .S_AXIS_S2MM_CMD_OUTPUT_tvalid   (S_AXIS_S2MM_CMD_OUTPUT_tvalid),
   
   .axi_dma_0_M_AXIS_MM2S_tdest(axi_dma_0_M_AXIS_MM2S_tdest), //store from inst, pop out on last
   .axi_dma_0_M_AXIS_MM2S_tid(axi_dma_0_M_AXIS_MM2S_tid), //store from inst, pop out on last
   .axi_dma_0_M_AXIS_MM2S_tlast(axi_dma_0_M_AXIS_MM2S_tlast),
   .axi_dma_0_M_AXIS_MM2S_tready(axi_dma_0_M_AXIS_MM2S_tready),
   .axi_dma_0_M_AXIS_MM2S_tvalid(axi_dma_0_M_AXIS_MM2S_tvalid),

   //.npu_top_0_npu2dma_axis_tdest(npu_top_0_npu2dma_axis_tdest), //store from inst, pop out on last
   //.npu_top_0_npu2dma_axis_tid(npu_top_0_npu2dma_axis_tid), //store from inst, pop out on last
   //.npu_top_0_npu2dma_axis_tlast(npu_top_0_npu2dma_axis_tlast),
   //.npu_top_0_npu2dma_axis_tready(npu_top_0_npu2dma_axis_tready),
   //.npu_top_0_npu2dma_axis_tvalid(npu_top_0_npu2dma_axis_tvalid),
   
   	.M_AXIS_MM2S_STS_0_tdata(M_AXIS_MM2S_STS_0_tdata),
	.M_AXIS_MM2S_STS_0_tvalid(M_AXIS_MM2S_STS_0_tvalid),
	.M_AXIS_MM2S_STS_0_tready(M_AXIS_MM2S_STS_0_tready),

   .M_AXIS_MM2S_4_tid(M_AXIS_MM2S_4_tid), //store from inst, pop out on last
   .M_AXIS_MM2S_4_tdest(M_AXIS_MM2S_4_tdest), //store from inst, pop out on last
   .M_AXIS_MM2S_4_tlast(M_AXIS_MM2S_4_tlast),
   .M_AXIS_MM2S_4_tready(M_AXIS_MM2S_4_tready),
   .M_AXIS_MM2S_4_tvalid(M_AXIS_MM2S_4_tvalid),
   
   .M_AXIS_MM2S_0_tid(M_AXIS_MM2S_0_tid), //store from inst, pop out on last
   .M_AXIS_MM2S_0_tdest(M_AXIS_MM2S_0_tdest), //store from inst, pop out on last
   .M_AXIS_MM2S_0_tlast(M_AXIS_MM2S_0_tlast),
   .M_AXIS_MM2S_0_tready(M_AXIS_MM2S_0_tready),
   .M_AXIS_MM2S_0_tvalid(M_AXIS_MM2S_0_tvalid),
  
   //DataMover instructions
   .datamove_inst(riscv_top_0_datamove_inst_data),
   .datamove_inst_ready(npu_top_0_datamove_inst_ready),
   .datamove_inst_valid(riscv_top_0_datamove_inst_valid), 
  
  .resetn(resetn));
  
  npu_top npu_top_0
    (.clk(clk),
    .csr_addr(riscv_top_0_csr_addr[4:0]),
    .csr_clk(clk1),
    .csr_en(riscv_top_0_csr_en),
    .csr_rdata(npu_top_0_csr_rdata),
    .csr_ren(riscv_top_0_csr_ren),
    //.csr_wdata(riscv_top_0_csr_wdata),
    //.csr_wen(riscv_top_0_csr_wen),
    //Row input 1
    .M_AXIS_MM2S_0_tvalid(M_AXIS_MM2S_0_tvalid),
    .M_AXIS_MM2S_0_tlast (M_AXIS_MM2S_0_tlast),
    .M_AXIS_MM2S_0_tid (M_AXIS_MM2S_0_tid),
    .M_AXIS_MM2S_0_tdest (M_AXIS_MM2S_0_tdest),
    .M_AXIS_MM2S_0_tdata (M_AXIS_MM2S_0_tdata),
    .M_AXIS_MM2S_0_tready(M_AXIS_MM2S_0_tready),
    //Row input 2
    .M_AXIS_MM2S_1_tvalid(M_AXIS_MM2S_1_tvalid),
    .M_AXIS_MM2S_1_tlast (M_AXIS_MM2S_1_tlast),
    .M_AXIS_MM2S_1_tdata (M_AXIS_MM2S_1_tdata),
    .M_AXIS_MM2S_1_tready(M_AXIS_MM2S_1_tready),
    //Row input 3
    .M_AXIS_MM2S_2_tvalid(M_AXIS_MM2S_2_tvalid),
    .M_AXIS_MM2S_2_tlast (M_AXIS_MM2S_2_tlast),
    .M_AXIS_MM2S_2_tdata (M_AXIS_MM2S_2_tdata),
    .M_AXIS_MM2S_2_tready(M_AXIS_MM2S_2_tready),
    //Row input 4
    .M_AXIS_MM2S_3_tvalid(M_AXIS_MM2S_3_tvalid),
    .M_AXIS_MM2S_3_tlast (M_AXIS_MM2S_3_tlast),
    .M_AXIS_MM2S_3_tdata (M_AXIS_MM2S_3_tdata),
    .M_AXIS_MM2S_3_tready(M_AXIS_MM2S_3_tready),
    
    //MRF input
    .M_AXIS_MM2S_4_tvalid(M_AXIS_MM2S_4_tvalid),
    .M_AXIS_MM2S_4_tlast (M_AXIS_MM2S_4_tlast),
    .M_AXIS_MM2S_4_tid (M_AXIS_MM2S_4_tid),
    .M_AXIS_MM2S_4_tdest (M_AXIS_MM2S_4_tdest),
    .M_AXIS_MM2S_4_tdata (M_AXIS_MM2S_4_tdata),
    .M_AXIS_MM2S_4_tready(M_AXIS_MM2S_4_tready),
    
    //MFU & misc input
    .dma2npu_axis_tdata(axi_dma_0_M_AXIS_MM2S_tdata),
    .dma2npu_axis_tdest(axi_dma_0_M_AXIS_MM2S_tdest[3:0]),
    .dma2npu_axis_tid(axi_dma_0_M_AXIS_MM2S_tid),
    .dma2npu_axis_tlast(axi_dma_0_M_AXIS_MM2S_tlast),
    .dma2npu_axis_tready(axi_dma_0_M_AXIS_MM2S_tready),
    .dma2npu_axis_tvalid(axi_dma_0_M_AXIS_MM2S_tvalid),
    
    //NPU output
    .npu2dma_axis_tdata(npu_top_0_npu2dma_axis_tdata),
    .npu2dma_axis_tdest(npu_top_0_npu2dma_axis_tdest),
    .npu2dma_axis_tid(npu_top_0_npu2dma_axis_tid),
    .npu2dma_axis_tlast(npu_top_0_npu2dma_axis_tlast),
    .npu2dma_axis_tready(npu_top_0_npu2dma_axis_tready),
    .npu2dma_axis_tvalid(npu_top_0_npu2dma_axis_tvalid),
    
    //NPU instructions
    .npu_inst(riscv_top_0_npu_inst_data),
    .npu_inst_ready(npu_top_0_npu_inst_ready),
    .npu_inst_valid(riscv_top_0_npu_inst_valid),
    .resetn(resetn));
		
  riscv_top riscv_top_0
    (.clk(clk1),
    .csr_addr(riscv_top_0_csr_addr),
    .csr_en(riscv_top_0_csr_en),
    .csr_rdata(npu_top_0_csr_rdata),
    .csr_ren(riscv_top_0_csr_ren),
    //.csr_wdata(riscv_top_0_csr_wdata),
    //.csr_wen(riscv_top_0_csr_wen),
    .entry(entry_0),
    .hz32768timer(!Op1_0),
    .m_axi_acaddr({1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,!Op1_0}),
    .m_axi_acsnoop({1'b0,1'b0,1'b0,!Op1_0}),
    .m_axi_acvalid(!Op1_0),
    .m_axi_araddr(riscv_top_0_m_axi_araddr),
    .m_axi_arburst(riscv_top_0_m_axi_arburst),
    .m_axi_arcache(riscv_top_0_m_axi_arcache),
    .m_axi_arid(riscv_top_0_m_axi_arid),
    .m_axi_arlen(riscv_top_0_m_axi_arlen),
    .m_axi_arlock(riscv_top_0_m_axi_arlock),
    .m_axi_arprot(riscv_top_0_m_axi_arprot),
    .m_axi_arready(riscv_top_0_m_axi_arready),
    .m_axi_arsize(riscv_top_0_m_axi_arsize),
    .m_axi_arvalid(riscv_top_0_m_axi_arvalid),
    .m_axi_awaddr(riscv_top_0_m_axi_awaddr),
    .m_axi_awburst(riscv_top_0_m_axi_awburst),
    .m_axi_awcache(riscv_top_0_m_axi_awcache),
    .m_axi_awid(riscv_top_0_m_axi_awid),
    .m_axi_awlen(riscv_top_0_m_axi_awlen),
    .m_axi_awlock(riscv_top_0_m_axi_awlock),
    .m_axi_awprot(riscv_top_0_m_axi_awprot),
    .m_axi_awready(riscv_top_0_m_axi_awready),
    .m_axi_awsize(riscv_top_0_m_axi_awsize),
    .m_axi_awvalid(riscv_top_0_m_axi_awvalid),
    .m_axi_bid(riscv_top_0_m_axi_bid),
    .m_axi_bready(riscv_top_0_m_axi_bready),
    .m_axi_bresp(riscv_top_0_m_axi_bresp),
    .m_axi_bvalid(riscv_top_0_m_axi_bvalid),
    .m_axi_rdata(riscv_top_0_m_axi_rdata),
    .m_axi_rid(riscv_top_0_m_axi_rid),
    .m_axi_rlast(riscv_top_0_m_axi_rlast),
    .m_axi_rready(riscv_top_0_m_axi_rready),
    .m_axi_rresp(riscv_top_0_m_axi_rresp),
    .m_axi_rvalid(riscv_top_0_m_axi_rvalid),
    .m_axi_wdata(riscv_top_0_m_axi_wdata),
    .m_axi_wlast(riscv_top_0_m_axi_wlast),
    .m_axi_wready(riscv_top_0_m_axi_wready),
    .m_axi_wstrb(riscv_top_0_m_axi_wstrb),
    .m_axi_wvalid(riscv_top_0_m_axi_wvalid),
    .mtime({1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,!Op1_0}),
    .npu_inst_data(riscv_top_0_npu_inst_data),
    .npu_inst_ready(npu_top_0_npu_inst_ready),
    .npu_inst_valid(riscv_top_0_npu_inst_valid),
    .datamover_inst_data(riscv_top_0_datamove_inst_data),
    .datamover_inst_ready(npu_top_0_datamove_inst_ready),
    .datamover_inst_valid(riscv_top_0_datamove_inst_valid),
    .reset(!Op1_0),
    .satp(satp_0),
    .stackptr(stackptr_0));

  RiscvNpu RiscvNpu_i
        (.M06_AXI_0_araddr(M06_AXI_0_araddr),
        .M06_AXI_0_arburst(M06_AXI_0_arburst),
        .M06_AXI_0_arcache(M06_AXI_0_arcache),
        .M06_AXI_0_arlen(M06_AXI_0_arlen),
        .M06_AXI_0_arlock(M06_AXI_0_arlock),
        .M06_AXI_0_arprot(M06_AXI_0_arprot),
        .M06_AXI_0_arqos(M06_AXI_0_arqos),
        .M06_AXI_0_arready(M06_AXI_0_arready),
        .M06_AXI_0_arsize(M06_AXI_0_arsize),
        .M06_AXI_0_arvalid(M06_AXI_0_arvalid),
        .M06_AXI_0_awaddr(M06_AXI_0_awaddr),
        .M06_AXI_0_awburst(M06_AXI_0_awburst),
        .M06_AXI_0_awcache(M06_AXI_0_awcache),
        .M06_AXI_0_awlen(M06_AXI_0_awlen),
        .M06_AXI_0_awlock(M06_AXI_0_awlock),
        .M06_AXI_0_awprot(M06_AXI_0_awprot),
        .M06_AXI_0_awqos(M06_AXI_0_awqos),
        .M06_AXI_0_awready(M06_AXI_0_awready),
        .M06_AXI_0_awsize(M06_AXI_0_awsize),
        .M06_AXI_0_awvalid(M06_AXI_0_awvalid),
        .M06_AXI_0_bready(M06_AXI_0_bready),
        .M06_AXI_0_bresp(M06_AXI_0_bresp),
        .M06_AXI_0_bvalid(M06_AXI_0_bvalid),
        .M06_AXI_0_rdata(M06_AXI_0_rdata),
        .M06_AXI_0_rlast(M06_AXI_0_rlast),
        .M06_AXI_0_rready(M06_AXI_0_rready),
        .M06_AXI_0_rresp(M06_AXI_0_rresp),
        .M06_AXI_0_rvalid(M06_AXI_0_rvalid),
        .M06_AXI_0_wdata(M06_AXI_0_wdata),
        .M06_AXI_0_wlast(M06_AXI_0_wlast),
        .M06_AXI_0_wready(M06_AXI_0_wready),
        .M06_AXI_0_wstrb(M06_AXI_0_wstrb),
        .M06_AXI_0_wvalid(M06_AXI_0_wvalid),
        .M_AXIS_MM2S_0_tdata(M_AXIS_MM2S_0_tdata),
        .M_AXIS_MM2S_0_tkeep(),
        .M_AXIS_MM2S_0_tlast(M_AXIS_MM2S_0_tlast),
        .M_AXIS_MM2S_0_tready(M_AXIS_MM2S_0_tready),
        .M_AXIS_MM2S_0_tvalid(M_AXIS_MM2S_0_tvalid),
        .M_AXIS_MM2S_1_tdata(M_AXIS_MM2S_1_tdata),
        .M_AXIS_MM2S_1_tkeep(),
        .M_AXIS_MM2S_1_tlast(M_AXIS_MM2S_1_tlast),
        .M_AXIS_MM2S_1_tready(M_AXIS_MM2S_1_tready),
        .M_AXIS_MM2S_1_tvalid(M_AXIS_MM2S_1_tvalid),
        .M_AXIS_MM2S_2_tdata(M_AXIS_MM2S_2_tdata),
        .M_AXIS_MM2S_2_tkeep(),
        .M_AXIS_MM2S_2_tlast(M_AXIS_MM2S_2_tlast),
        .M_AXIS_MM2S_2_tready(M_AXIS_MM2S_2_tready),
        .M_AXIS_MM2S_2_tvalid(M_AXIS_MM2S_2_tvalid),
        .M_AXIS_MM2S_3_tdata(M_AXIS_MM2S_3_tdata),
        .M_AXIS_MM2S_3_tkeep(),
        .M_AXIS_MM2S_3_tlast(M_AXIS_MM2S_3_tlast),
        .M_AXIS_MM2S_3_tready(M_AXIS_MM2S_3_tready),
        .M_AXIS_MM2S_3_tvalid(M_AXIS_MM2S_3_tvalid),
        
        .M_AXIS_MM2S_4_tdata(M_AXIS_MM2S_4_tdata),
        .M_AXIS_MM2S_4_tlast(M_AXIS_MM2S_4_tlast),
        .M_AXIS_MM2S_4_tready(M_AXIS_MM2S_4_tready),
        .M_AXIS_MM2S_4_tvalid(M_AXIS_MM2S_4_tvalid),
		
		.M_AXIS_MM2S_STS_0_tdata(M_AXIS_MM2S_STS_0_tdata),
		.M_AXIS_MM2S_STS_0_tlast(),
		.M_AXIS_MM2S_STS_0_tkeep(),
		.M_AXIS_MM2S_STS_0_tvalid(M_AXIS_MM2S_STS_0_tvalid),
		.M_AXIS_MM2S_STS_0_tready(M_AXIS_MM2S_STS_0_tready),
        
        .M_AXI_MM2S_0_araddr(M_AXI_MM2S_0_araddr),
        .M_AXI_MM2S_0_arburst(M_AXI_MM2S_0_arburst),
        .M_AXI_MM2S_0_arcache(M_AXI_MM2S_0_arcache),
        .M_AXI_MM2S_0_arlen(M_AXI_MM2S_0_arlen),
        .M_AXI_MM2S_0_arprot(M_AXI_MM2S_0_arprot),
        .M_AXI_MM2S_0_arready(M_AXI_MM2S_0_arready),
        .M_AXI_MM2S_0_arsize(M_AXI_MM2S_0_arsize),
        //.M_AXI_MM2S_0_aruser(),
        .M_AXI_MM2S_0_arvalid(M_AXI_MM2S_0_arvalid),
        .M_AXI_MM2S_0_rdata(M_AXI_MM2S_0_rdata),
        .M_AXI_MM2S_0_rlast(M_AXI_MM2S_0_rlast),
        .M_AXI_MM2S_0_rready(M_AXI_MM2S_0_rready),
        .M_AXI_MM2S_0_rresp(M_AXI_MM2S_0_rresp),
        .M_AXI_MM2S_0_rvalid(M_AXI_MM2S_0_rvalid),
        .M_AXI_MM2S_1_araddr(M_AXI_MM2S_1_araddr),
        .M_AXI_MM2S_1_arburst(M_AXI_MM2S_1_arburst),
        .M_AXI_MM2S_1_arcache(M_AXI_MM2S_1_arcache),
        .M_AXI_MM2S_1_arlen(M_AXI_MM2S_1_arlen),
        .M_AXI_MM2S_1_arprot(M_AXI_MM2S_1_arprot),
        .M_AXI_MM2S_1_arready(M_AXI_MM2S_1_arready),
        .M_AXI_MM2S_1_arsize(M_AXI_MM2S_1_arsize),
        //.M_AXI_MM2S_1_aruser(),
        .M_AXI_MM2S_1_arvalid(M_AXI_MM2S_1_arvalid),
        .M_AXI_MM2S_1_rdata(M_AXI_MM2S_1_rdata),
        .M_AXI_MM2S_1_rlast(M_AXI_MM2S_1_rlast),
        .M_AXI_MM2S_1_rready(M_AXI_MM2S_1_rready),
        .M_AXI_MM2S_1_rresp(M_AXI_MM2S_1_rresp),
        .M_AXI_MM2S_1_rvalid(M_AXI_MM2S_1_rvalid),
        .M_AXI_MM2S_2_araddr(M_AXI_MM2S_2_araddr),
        .M_AXI_MM2S_2_arburst(M_AXI_MM2S_2_arburst),
        .M_AXI_MM2S_2_arcache(M_AXI_MM2S_2_arcache),
        .M_AXI_MM2S_2_arlen(M_AXI_MM2S_2_arlen),
        .M_AXI_MM2S_2_arprot(M_AXI_MM2S_2_arprot),
        .M_AXI_MM2S_2_arready(M_AXI_MM2S_2_arready),
        .M_AXI_MM2S_2_arsize(M_AXI_MM2S_2_arsize),
        //.M_AXI_MM2S_2_aruser(),
        .M_AXI_MM2S_2_arvalid(M_AXI_MM2S_2_arvalid),
        .M_AXI_MM2S_2_rdata(M_AXI_MM2S_2_rdata),
        .M_AXI_MM2S_2_rlast(M_AXI_MM2S_2_rlast),
        .M_AXI_MM2S_2_rready(M_AXI_MM2S_2_rready),
        .M_AXI_MM2S_2_rresp(M_AXI_MM2S_2_rresp),
        .M_AXI_MM2S_2_rvalid(M_AXI_MM2S_2_rvalid),
        .M_AXI_MM2S_3_araddr(M_AXI_MM2S_3_araddr),
        .M_AXI_MM2S_3_arburst(M_AXI_MM2S_3_arburst),
        .M_AXI_MM2S_3_arcache(M_AXI_MM2S_3_arcache),
        .M_AXI_MM2S_3_arlen(M_AXI_MM2S_3_arlen),
        .M_AXI_MM2S_3_arprot(M_AXI_MM2S_3_arprot),
        .M_AXI_MM2S_3_arready(M_AXI_MM2S_3_arready),
        .M_AXI_MM2S_3_arsize(M_AXI_MM2S_3_arsize),
        //.M_AXI_MM2S_3_aruser(),
        .M_AXI_MM2S_3_arvalid(M_AXI_MM2S_3_arvalid),
        .M_AXI_MM2S_3_rdata(M_AXI_MM2S_3_rdata),
        .M_AXI_MM2S_3_rlast(M_AXI_MM2S_3_rlast),
        .M_AXI_MM2S_3_rready(M_AXI_MM2S_3_rready),
        .M_AXI_MM2S_3_rresp(M_AXI_MM2S_3_rresp),
        .M_AXI_MM2S_3_rvalid(M_AXI_MM2S_3_rvalid),
        .M_AXI_MM2S_4_araddr(M_AXI_MM2S_4_araddr),
        .M_AXI_MM2S_4_arburst(M_AXI_MM2S_4_arburst),
        .M_AXI_MM2S_4_arcache(M_AXI_MM2S_4_arcache),
        .M_AXI_MM2S_4_arlen(M_AXI_MM2S_4_arlen),
        .M_AXI_MM2S_4_arprot(M_AXI_MM2S_4_arprot),
        .M_AXI_MM2S_4_arready(M_AXI_MM2S_4_arready),
        .M_AXI_MM2S_4_arsize(M_AXI_MM2S_4_arsize),
        //.M_AXI_MM2S_4_aruser(),
        .M_AXI_MM2S_4_arvalid(M_AXI_MM2S_4_arvalid),
        .M_AXI_MM2S_4_rdata(M_AXI_MM2S_4_rdata),
        .M_AXI_MM2S_4_rlast(M_AXI_MM2S_4_rlast),
        .M_AXI_MM2S_4_rready(M_AXI_MM2S_4_rready),
        .M_AXI_MM2S_4_rresp(M_AXI_MM2S_4_rresp),
        .M_AXI_MM2S_4_rvalid(M_AXI_MM2S_4_rvalid),
        
        .M_AXI_MM2S_5_araddr(M_AXI_MM2S_5_araddr),
        .M_AXI_MM2S_5_arburst(M_AXI_MM2S_5_arburst),
        .M_AXI_MM2S_5_arcache(M_AXI_MM2S_5_arcache),
        .M_AXI_MM2S_5_arlen(M_AXI_MM2S_5_arlen),
        .M_AXI_MM2S_5_arprot(M_AXI_MM2S_5_arprot),
        .M_AXI_MM2S_5_arready(M_AXI_MM2S_5_arready),
        .M_AXI_MM2S_5_arsize(M_AXI_MM2S_5_arsize),
        .M_AXI_MM2S_5_aruser(),
        .M_AXI_MM2S_5_arvalid(M_AXI_MM2S_5_arvalid),
        .M_AXI_MM2S_5_rdata(M_AXI_MM2S_5_rdata),
        .M_AXI_MM2S_5_rlast(M_AXI_MM2S_5_rlast),
        .M_AXI_MM2S_5_rready(M_AXI_MM2S_5_rready),
        .M_AXI_MM2S_5_rresp(M_AXI_MM2S_5_rresp),
        .M_AXI_MM2S_5_rvalid(M_AXI_MM2S_5_rvalid),
        
        .M_AXI_S2MM_0_awaddr(M_AXI_S2MM_0_awaddr),
        .M_AXI_S2MM_0_awburst(M_AXI_S2MM_0_awburst),
        .M_AXI_S2MM_0_awcache(M_AXI_S2MM_0_awcache),
        .M_AXI_S2MM_0_awlen(M_AXI_S2MM_0_awlen),
        .M_AXI_S2MM_0_awprot(M_AXI_S2MM_0_awprot),
        .M_AXI_S2MM_0_awready(M_AXI_S2MM_0_awready),
        .M_AXI_S2MM_0_awsize(M_AXI_S2MM_0_awsize),
        //.M_AXI_S2MM_0_awuser(),
        .M_AXI_S2MM_0_awvalid(M_AXI_S2MM_0_awvalid),
        .M_AXI_S2MM_0_bready(M_AXI_S2MM_0_bready),
        .M_AXI_S2MM_0_bresp(M_AXI_S2MM_0_bresp),
        .M_AXI_S2MM_0_bvalid(M_AXI_S2MM_0_bvalid),
        .M_AXI_S2MM_0_wdata(M_AXI_S2MM_0_wdata),
        .M_AXI_S2MM_0_wlast(M_AXI_S2MM_0_wlast),
        .M_AXI_S2MM_0_wready(M_AXI_S2MM_0_wready),
        .M_AXI_S2MM_0_wstrb(M_AXI_S2MM_0_wstrb),
        .M_AXI_S2MM_0_wvalid(M_AXI_S2MM_0_wvalid),
        
        .S_AXIS_MM2S_CMD_MISC_tdata      (S_AXIS_MM2S_CMD_MISC_tdata   ),
        .S_AXIS_MM2S_CMD_MISC_tready     (S_AXIS_MM2S_CMD_MISC_tready  ),
        .S_AXIS_MM2S_CMD_MISC_tvalid     (S_AXIS_MM2S_CMD_MISC_tvalid  ),
        .S_AXIS_MM2S_CMD_MRF_tdata       (S_AXIS_MM2S_CMD_MRF_tdata    ),
        .S_AXIS_MM2S_CMD_MRF_tready      (S_AXIS_MM2S_CMD_MRF_tready   ),
        .S_AXIS_MM2S_CMD_MRF_tvalid      (S_AXIS_MM2S_CMD_MRF_tvalid   ),
        .S_AXIS_MM2S_CMD_ROW1_tdata      (S_AXIS_MM2S_CMD_ROW1_tdata   ),
        .S_AXIS_MM2S_CMD_ROW1_tready     (S_AXIS_MM2S_CMD_ROW1_tready  ),
        .S_AXIS_MM2S_CMD_ROW1_tvalid     (S_AXIS_MM2S_CMD_ROW1_tvalid  ),
        .S_AXIS_MM2S_CMD_ROW2_tdata      (S_AXIS_MM2S_CMD_ROW2_tdata   ),
        .S_AXIS_MM2S_CMD_ROW2_tready     (S_AXIS_MM2S_CMD_ROW2_tready  ),
        .S_AXIS_MM2S_CMD_ROW2_tvalid     (S_AXIS_MM2S_CMD_ROW2_tvalid  ),
        .S_AXIS_MM2S_CMD_ROW3_tdata      (S_AXIS_MM2S_CMD_ROW3_tdata   ),
        .S_AXIS_MM2S_CMD_ROW3_tready     (S_AXIS_MM2S_CMD_ROW3_tready  ),
        .S_AXIS_MM2S_CMD_ROW3_tvalid     (S_AXIS_MM2S_CMD_ROW3_tvalid  ),
        .S_AXIS_MM2S_CMD_ROW4_tdata      (S_AXIS_MM2S_CMD_ROW4_tdata   ),
        .S_AXIS_MM2S_CMD_ROW4_tready     (S_AXIS_MM2S_CMD_ROW4_tready  ),
        .S_AXIS_MM2S_CMD_ROW4_tvalid     (S_AXIS_MM2S_CMD_ROW4_tvalid  ),
        .S_AXIS_S2MM_CMD_OUTPUT_tdata    (S_AXIS_S2MM_CMD_OUTPUT_tdata ),
        .S_AXIS_S2MM_CMD_OUTPUT_tready   (S_AXIS_S2MM_CMD_OUTPUT_tready),
        .S_AXIS_S2MM_CMD_OUTPUT_tvalid   (S_AXIS_S2MM_CMD_OUTPUT_tvalid),
        
        
        .axi_dma_0_M_AXIS_MM2S_tdata(axi_dma_0_M_AXIS_MM2S_tdata),
        .axi_dma_0_M_AXIS_MM2S_tkeep(),
        .axi_dma_0_M_AXIS_MM2S_tlast(axi_dma_0_M_AXIS_MM2S_tlast),
        .axi_dma_0_M_AXIS_MM2S_tready(axi_dma_0_M_AXIS_MM2S_tready),
        .axi_dma_0_M_AXIS_MM2S_tvalid(axi_dma_0_M_AXIS_MM2S_tvalid),
        .clk(clk),
        .clk1(clk1),
        .npu_top_0_npu2dma_axis_tdata(npu_top_0_npu2dma_axis_tdata),
        .npu_top_0_npu2dma_axis_tkeep(32'hFFFFFFFF),
        .npu_top_0_npu2dma_axis_tlast(npu_top_0_npu2dma_axis_tlast),
        .npu_top_0_npu2dma_axis_tready(npu_top_0_npu2dma_axis_tready),
        .npu_top_0_npu2dma_axis_tvalid(npu_top_0_npu2dma_axis_tvalid),
        .resetn(resetn),
        .riscv_top_0_m_axi_araddr(riscv_top_0_m_axi_araddr),
        .riscv_top_0_m_axi_arburst(riscv_top_0_m_axi_arburst),
        .riscv_top_0_m_axi_arcache(riscv_top_0_m_axi_arcache),
        .riscv_top_0_m_axi_arid(riscv_top_0_m_axi_arid),
        .riscv_top_0_m_axi_arlen(riscv_top_0_m_axi_arlen),
        .riscv_top_0_m_axi_arlock(riscv_top_0_m_axi_arlock),
        .riscv_top_0_m_axi_arprot(riscv_top_0_m_axi_arprot),
        .riscv_top_0_m_axi_arqos(riscv_top_0_m_axi_arqos),
        .riscv_top_0_m_axi_arready(riscv_top_0_m_axi_arready),
        .riscv_top_0_m_axi_arsize(riscv_top_0_m_axi_arsize),
        .riscv_top_0_m_axi_arvalid(riscv_top_0_m_axi_arvalid),
        .riscv_top_0_m_axi_awaddr(riscv_top_0_m_axi_awaddr),
        .riscv_top_0_m_axi_awburst(riscv_top_0_m_axi_awburst),
        .riscv_top_0_m_axi_awcache(riscv_top_0_m_axi_awcache),
        .riscv_top_0_m_axi_awid(riscv_top_0_m_axi_awid),
        .riscv_top_0_m_axi_awlen(riscv_top_0_m_axi_awlen),
        .riscv_top_0_m_axi_awlock(riscv_top_0_m_axi_awlock),
        .riscv_top_0_m_axi_awprot(riscv_top_0_m_axi_awprot),
        .riscv_top_0_m_axi_awqos(riscv_top_0_m_axi_awqos),
        .riscv_top_0_m_axi_awready(riscv_top_0_m_axi_awready),
        .riscv_top_0_m_axi_awsize(riscv_top_0_m_axi_awsize),
        .riscv_top_0_m_axi_awvalid(riscv_top_0_m_axi_awvalid),
        .riscv_top_0_m_axi_bid(riscv_top_0_m_axi_bid),
        .riscv_top_0_m_axi_bready(riscv_top_0_m_axi_bready),
        .riscv_top_0_m_axi_bresp(riscv_top_0_m_axi_bresp),
        .riscv_top_0_m_axi_bvalid(riscv_top_0_m_axi_bvalid),
        .riscv_top_0_m_axi_rdata(riscv_top_0_m_axi_rdata),
        .riscv_top_0_m_axi_rid(riscv_top_0_m_axi_rid),
        .riscv_top_0_m_axi_rlast(riscv_top_0_m_axi_rlast),
        .riscv_top_0_m_axi_rready(riscv_top_0_m_axi_rready),
        .riscv_top_0_m_axi_rresp(riscv_top_0_m_axi_rresp),
        .riscv_top_0_m_axi_rvalid(riscv_top_0_m_axi_rvalid),
        .riscv_top_0_m_axi_wdata(riscv_top_0_m_axi_wdata),
        .riscv_top_0_m_axi_wlast(riscv_top_0_m_axi_wlast),
        .riscv_top_0_m_axi_wready(riscv_top_0_m_axi_wready),
        .riscv_top_0_m_axi_wstrb(riscv_top_0_m_axi_wstrb),
        .riscv_top_0_m_axi_wvalid(riscv_top_0_m_axi_wvalid));
endmodule
