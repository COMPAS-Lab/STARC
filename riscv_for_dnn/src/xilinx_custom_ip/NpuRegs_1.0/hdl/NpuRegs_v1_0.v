
`timescale 1 ns / 1 ps

	module NpuRegs_v1_0 #
	(
		// Users to add parameters here

		// User parameters ends
		// Do not modify the parameters beyond this line


		// Parameters of Axi Slave Bus Interface S00_AXI
		parameter integer C_S00_AXI_DATA_WIDTH	= 32,
		parameter integer C_S00_AXI_ADDR_WIDTH	= 64
	)
	(
		// Users to add ports here
		
		output wire riscv_resetn, // Active low, by default asserted
		output wire [63:0] riscv_entry,
		output wire [63:0] riscv_stackptr,
		output wire [63:0] riscv_satp,
		input wire [63:0] debug_0,
		input wire [63:0] debug_1,

		// User ports ends
		// Do not modify the ports beyond this line


		// Ports of Axi Slave Bus Interface S00_AXI
		input wire  s00_axi_aclk,
		input wire  s00_axi_aresetn,
		input wire [C_S00_AXI_ADDR_WIDTH-1 : 0] s00_axi_awaddr,
		input wire [2 : 0] s00_axi_awprot,
		input wire  s00_axi_awvalid,
		output wire  s00_axi_awready,
		input wire [C_S00_AXI_DATA_WIDTH-1 : 0] s00_axi_wdata,
		input wire [(C_S00_AXI_DATA_WIDTH/8)-1 : 0] s00_axi_wstrb,
		input wire  s00_axi_wvalid,
		output wire  s00_axi_wready,
		output wire [1 : 0] s00_axi_bresp,
		output wire  s00_axi_bvalid,
		input wire  s00_axi_bready,
		input wire [C_S00_AXI_ADDR_WIDTH-1 : 0] s00_axi_araddr,
		input wire [2 : 0] s00_axi_arprot,
		input wire  s00_axi_arvalid,
		output wire  s00_axi_arready,
		output wire [C_S00_AXI_DATA_WIDTH-1 : 0] s00_axi_rdata,
		output wire [1 : 0] s00_axi_rresp,
		output wire  s00_axi_rvalid,
		input wire  s00_axi_rready
	);
	
	wire [C_S00_AXI_DATA_WIDTH-1:0] control_reg0;
	wire [C_S00_AXI_DATA_WIDTH-1:0] control_reg1;
	wire [C_S00_AXI_DATA_WIDTH-1:0] control_reg2;
	wire [C_S00_AXI_DATA_WIDTH-1:0] control_reg3;
	wire [C_S00_AXI_DATA_WIDTH-1:0] control_reg4;
	wire [C_S00_AXI_DATA_WIDTH-1:0] control_reg5;
	wire [C_S00_AXI_DATA_WIDTH-1:0] control_reg6;
	wire [C_S00_AXI_DATA_WIDTH-1:0] control_reg7;
	wire [C_S00_AXI_DATA_WIDTH-1:0] control_reg8;
	wire [C_S00_AXI_DATA_WIDTH-1:0] control_reg9;
	wire [C_S00_AXI_DATA_WIDTH-1:0] control_regA;
	
// Instantiation of Axi Bus Interface S00_AXI
	NpuRegs_v1_0_S00_AXI # ( 
		.C_S_AXI_DATA_WIDTH(C_S00_AXI_DATA_WIDTH),
		.C_S_AXI_ADDR_WIDTH(C_S00_AXI_ADDR_WIDTH)
	) NpuRegs_v1_0_S00_AXI_inst (
		.S_AXI_ACLK(s00_axi_aclk),
		.S_AXI_ARESETN(s00_axi_aresetn),
		.S_AXI_AWADDR(s00_axi_awaddr),
		.S_AXI_AWPROT(s00_axi_awprot),
		.S_AXI_AWVALID(s00_axi_awvalid),
		.S_AXI_AWREADY(s00_axi_awready),
		.S_AXI_WDATA(s00_axi_wdata),
		.S_AXI_WSTRB(s00_axi_wstrb),
		.S_AXI_WVALID(s00_axi_wvalid),
		.S_AXI_WREADY(s00_axi_wready),
		.S_AXI_BRESP(s00_axi_bresp),
		.S_AXI_BVALID(s00_axi_bvalid),
		.S_AXI_BREADY(s00_axi_bready),
		.S_AXI_ARADDR(s00_axi_araddr),
		.S_AXI_ARPROT(s00_axi_arprot),
		.S_AXI_ARVALID(s00_axi_arvalid),
		.S_AXI_ARREADY(s00_axi_arready),
		.S_AXI_RDATA(s00_axi_rdata),
		.S_AXI_RRESP(s00_axi_rresp),
		.S_AXI_RVALID(s00_axi_rvalid),
		.S_AXI_RREADY(s00_axi_rready),
		.control_reg0(control_reg0),
		.control_reg1(control_reg1),
		.control_reg2(control_reg2),
		.control_reg3(control_reg3),
		.control_reg4(control_reg4),
		.control_reg5(control_reg5),
		.control_reg6(control_reg6),
		.control_reg7(control_reg7),
		.control_reg8(control_reg8),
		.control_reg9(control_reg9),
		.control_regA(control_regA)
	);

	// Add user logic here
	
	assign riscv_resetn = control_reg0[0];
	assign riscv_entry[31:0] = control_reg1;
	assign riscv_entry[63:32] = control_reg2;
	assign riscv_stackptr[31:0] = control_reg3;
	assign riscv_stackptr[63:32] = control_reg4;
	assign riscv_satp[31:0] = control_reg5;
	assign riscv_satp[63:32] = control_reg6;
	assign control_reg7 = debug_0[31:0];
	assign control_reg8 = debug_0[63:32];
	assign control_reg9 = debug_1[31:0];
	assign control_regA = debug_1[63:32];

	// User logic ends

	endmodule
