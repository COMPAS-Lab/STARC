module memory
# (
    ADDR_WIDTH = 64,
    INST_WIDTH = 32,
    ID_WIDTH = 13,
    DATA_WIDTH = 64,
    STRB_WIDTH = DATA_WIDTH/8
) (
    input clk,
    input reset,
 
    // AXI interface (MMIO)
    output  reg  [ID_WIDTH-1:0]     mmio_m_axi_awid,
    output  reg  [ADDR_WIDTH-1:0]   mmio_m_axi_awaddr,
    output  wire [7:0]              mmio_m_axi_awlen,
    output  wire [2:0]              mmio_m_axi_awsize,
    output  reg  [1:0]              mmio_m_axi_awburst,
    output  reg                     mmio_m_axi_awlock,
    output  reg  [3:0]              mmio_m_axi_awcache,
    output  reg  [2:0]              mmio_m_axi_awprot,
    output  wire                    mmio_m_axi_awvalid,
    input   wire                    mmio_m_axi_awready,
    output  wire [DATA_WIDTH-1:0]   mmio_m_axi_wdata,
    output  reg  [STRB_WIDTH-1:0]   mmio_m_axi_wstrb,
    output  wire                    mmio_m_axi_wlast,
    output  wire                    mmio_m_axi_wvalid,
    input   wire                    mmio_m_axi_wready,
    input   wire [ID_WIDTH-1:0]     mmio_m_axi_bid,
    input   wire [1:0]              mmio_m_axi_bresp,
    input   wire                    mmio_m_axi_bvalid,
    output  reg                     mmio_m_axi_bready,
    output  reg  [ID_WIDTH-1:0]     mmio_m_axi_arid,
    output  reg  [ADDR_WIDTH-1:0]   mmio_m_axi_araddr,
    output  wire [7:0]              mmio_m_axi_arlen,
    output  wire [2:0]              mmio_m_axi_arsize,
    output  reg  [1:0]              mmio_m_axi_arburst,
    output  reg                     mmio_m_axi_arlock,
    output  reg  [3:0]              mmio_m_axi_arcache,
    output  reg  [2:0]              mmio_m_axi_arprot,
    output  wire                    mmio_m_axi_arvalid,
    input   wire                    mmio_m_axi_arready,
    input   wire [ID_WIDTH-1:0]     mmio_m_axi_rid,
    input   wire [DATA_WIDTH-1:0]   mmio_m_axi_rdata,
    input   wire [1:0]              mmio_m_axi_rresp,
    input   wire                    mmio_m_axi_rlast,
    input   wire                    mmio_m_axi_rvalid,
    output  wire                    mmio_m_axi_rready,

    /* from/to MMU */
    output  wire  [ID_WIDTH-1:0]     dcache_m_axi_awid,
    output  wire  [ADDR_WIDTH-1:0]   dcache_m_axi_awaddr,
    output  wire [7:0]              dcache_m_axi_awlen,
    output  wire [2:0]              dcache_m_axi_awsize,
    output  wire  [1:0]              dcache_m_axi_awburst,
    output  wire                     dcache_m_axi_awlock,
    output  wire  [3:0]              dcache_m_axi_awcache,
    output  wire  [2:0]              dcache_m_axi_awprot,
    output  wire                    dcache_m_axi_awvalid,
    input   wire                    dcache_m_axi_awready,
    output  wire [DATA_WIDTH-1:0]   dcache_m_axi_wdata,
    output  wire  [STRB_WIDTH-1:0]   dcache_m_axi_wstrb,
    output  wire                    dcache_m_axi_wlast,
    output  wire                    dcache_m_axi_wvalid,
    input   wire                    dcache_m_axi_wready,
    input   wire [ID_WIDTH-1:0]     dcache_m_axi_bid,
    input   wire [1:0]              dcache_m_axi_bresp,
    input   wire                    dcache_m_axi_bvalid,
    output  wire                     dcache_m_axi_bready,
    output  wire  [ID_WIDTH-1:0]     dcache_m_axi_arid,
    output  wire  [ADDR_WIDTH-1:0]   dcache_m_axi_araddr,
    output  wire [7:0]              dcache_m_axi_arlen,
    output  wire [2:0]              dcache_m_axi_arsize,
    output  wire  [1:0]              dcache_m_axi_arburst,
    output  wire                     dcache_m_axi_arlock,
    output  wire  [3:0]              dcache_m_axi_arcache,
    output  wire  [2:0]              dcache_m_axi_arprot,
    output  wire                    dcache_m_axi_arvalid,
    input   wire                    dcache_m_axi_arready,
    input   wire [ID_WIDTH-1:0]     dcache_m_axi_rid,
    input   wire [DATA_WIDTH-1:0]   dcache_m_axi_rdata,
    input   wire [1:0]              dcache_m_axi_rresp,
    input   wire                    dcache_m_axi_rlast,
    input   wire                    dcache_m_axi_rvalid,
    output  wire                    dcache_m_axi_rready,
    input   wire                    dcache_m_axi_acvalid,
    output  wire                    dcache_m_axi_acready,
    input   wire [ADDR_WIDTH-1:0]   dcache_m_axi_acaddr,
    input   wire [3:0]              dcache_m_axi_acsnoop,
   
    /* from execution stage */
    input logic [ADDR_WIDTH-1:0]  ex_pc,
    input opcode_t                ex_opcode,
    input logic [2:0]             ex_func3,
    input logic [DATA_WIDTH-1:0]  ex_data,
    input regname_t               ex_reg_addr,
    input logic                   ex_reg_en,
    input logic                   ex_mem_wr_en,
	input logic					  ex_mem_flush,
    input logic [DATA_WIDTH-1:0]  ex_mem_src_data,
    input logic                   ex_npu_inst,
    input logic [139:0]           ex_npu_inst_packet,
    input logic [2:0]             ex_npu_func3,
    

    /* to wb stage */
    output logic [ADDR_WIDTH-1:0] mem_pc,
    output opcode_t               mem_opcode,
    output logic [DATA_WIDTH-1:0] mem_data,
    output regname_t              mem_reg_addr,
    output logic                  mem_reg_en,
    output logic                  mem_npu_inst,
    output logic [139:0]          mem_npu_inst_packet,
    output logic [2:0]            mem_npu_func3,

    output logic                  mem_halt,
    input logic                  wb_ecall_flush,
    input logic                   npu_halt,

    input logic                   ex_end_sim,
    output logic                  mem_end_sim
);

    localparam LOG_DATA_WIDTH_BYTES = $clog2(DATA_WIDTH/8);

    logic dcache_en, dcache_halt;
    logic [DATA_WIDTH-1:0] cache_data;
    logic [DATA_WIDTH-1:0] cache_data_raw;
    
    //AXI Interface (dcache)
    logic [ID_WIDTH-1:0]     i_dcache_m_axi_awid;
    logic [ADDR_WIDTH-1:0]   i_dcache_m_axi_awaddr;
    logic [7:0]              i_dcache_m_axi_awlen;
    logic [2:0]              i_dcache_m_axi_awsize;
    logic [1:0]              i_dcache_m_axi_awburst;
    logic                    i_dcache_m_axi_awlock;
    logic [3:0]              i_dcache_m_axi_awcache;
    logic [2:0]              i_dcache_m_axi_awprot;
    logic                    i_dcache_m_axi_awvalid;
    logic                    i_dcache_m_axi_awready;
    logic [DATA_WIDTH-1:0]   i_dcache_m_axi_wdata;
    logic [STRB_WIDTH-1:0]   i_dcache_m_axi_wstrb;
    logic                    i_dcache_m_axi_wlast;
    logic                    i_dcache_m_axi_wvalid;
    logic                    i_dcache_m_axi_wready;
    logic [ID_WIDTH-1:0]     i_dcache_m_axi_bid;
    logic [1:0]              i_dcache_m_axi_bresp;
    logic                    i_dcache_m_axi_bvalid;
    logic                    i_dcache_m_axi_bready;
    logic [ID_WIDTH-1:0]     i_dcache_m_axi_arid;
    logic [ADDR_WIDTH-1:0]   i_dcache_m_axi_araddr;
    logic [7:0]              i_dcache_m_axi_arlen;
    logic [2:0]              i_dcache_m_axi_arsize;
    logic [1:0]              i_dcache_m_axi_arburst;
    logic                    i_dcache_m_axi_arlock;
    logic [3:0]              i_dcache_m_axi_arcache;
    logic [2:0]              i_dcache_m_axi_arprot;
    logic                    i_dcache_m_axi_arvalid;
    logic                    i_dcache_m_axi_arready;
    logic [ID_WIDTH-1:0]     i_dcache_m_axi_rid;
    logic [DATA_WIDTH-1:0]   i_dcache_m_axi_rdata;
    logic [1:0]              i_dcache_m_axi_rresp;
    logic                    i_dcache_m_axi_rlast;
    logic                    i_dcache_m_axi_rvalid;
    logic                    i_dcache_m_axi_rready;
    logic                    i_dcache_m_axi_acvalid;
    logic                    i_dcache_m_axi_acready;
    logic [ADDR_WIDTH-1:0]   i_dcache_m_axi_acaddr;
    logic [3:0]              i_dcache_m_axi_acsnoop;
    

    assign dcache_en = ((ex_opcode == LOAD) || (ex_opcode == STORE) || (ex_opcode == MISC_MEM)) ? 1 : 0;

    logic dcache_rd_valid, dcache_wr_done, dcache_flush_stall;
    assign dcache_halt = dcache_en ? (ex_mem_flush ? (dcache_flush_stall) : (ex_mem_wr_en ? !(dcache_wr_done) : !(dcache_rd_valid))) : 1'b0;

    dcache i_dcache (
	    .clk	(clk),
	    .reset	(reset),

	    .in_addr		(ex_data),
	    .wdata		(ex_mem_src_data),
	    .wlen		(ex_func3[1:0]),
	    .dcache_enable	(dcache_en),
	    .wrn		(ex_mem_wr_en),
		.flush 		(ex_mem_flush),
	    .virtual_mode	(1'b0),
	    .rdata		(cache_data_raw),
	    .dcache_valid	(dcache_rd_valid),
	    .write_done		(dcache_wr_done),
		.flush_stall	(dcache_flush_stall),
	    .translated_addr	('b0),
	    .translated_addr_valid	(1'b0),

	    .*
    );


    victim_cache_writeback i_VC_WBB( //add a writeback cache to dcache
    .*
    );

    always_comb begin
	    cache_data = 0;
	    case (ex_func3[1:0])
		    'b00: begin
			    cache_data[7:0] = cache_data_raw[8*ex_data[LOG_DATA_WIDTH_BYTES-1:0] +: 8];
			    cache_data[DATA_WIDTH-1:8] = {(DATA_WIDTH-8){cache_data[7]}};
		    end

		    'b01: begin
			    cache_data[15:0] = cache_data_raw[16*ex_data[LOG_DATA_WIDTH_BYTES-1:1] +: 16];
			    cache_data[DATA_WIDTH-1:16] = {(DATA_WIDTH-16){cache_data[15]}};
		    end
		    
		    'b10: begin
			    cache_data[31:0] = cache_data_raw[32*ex_data[LOG_DATA_WIDTH_BYTES-1:2] +: 32];
			    cache_data[DATA_WIDTH-1:32] = {(DATA_WIDTH-32){cache_data[31]}};
		    end
		    
		    'b11: begin
			    cache_data = cache_data_raw;
		    end
	    endcase
    end

    assign mem_halt = dcache_halt;

    //Updated for Vivado synthesis.
    //--enum type data assigned with enum type constant
    always_ff @(posedge clk) begin
        if (reset) begin
            mem_pc <= 0;
            mem_opcode <= NOP_INT;
            mem_data <= 0;
            mem_reg_addr <= zero;
            mem_reg_en <= 0;
            mem_end_sim <= 0;
            mem_npu_inst <= 0;
            mem_npu_inst_packet <= 0;
        	mem_npu_func3 <= 0;
        end
        else begin
            if (wb_ecall_flush) begin
                mem_pc <= mem_pc;
                mem_opcode <= NOP_INT;
                mem_data <= 0;
                mem_reg_addr <= zero;
                mem_reg_en <= 0;
                mem_end_sim <= 0;
                mem_npu_inst <= 0;
                mem_npu_inst_packet <= 0;
                mem_npu_func3 <= 0;
            end
            else if (!dcache_halt && !wb_ecall_flush && !npu_halt) begin
                mem_pc <= ex_pc;
                mem_opcode <= ex_opcode;
                mem_data <= (ex_opcode == LOAD) ? cache_data : ex_data;
                mem_reg_addr <= ex_reg_addr;
                mem_reg_en <= ex_reg_en;
                mem_end_sim <= ex_end_sim;
                mem_npu_func3 <= ex_npu_func3;
                mem_npu_inst <= ex_npu_inst;
                mem_npu_inst_packet <= ex_npu_inst_packet;
            end
            else if (dcache_halt) begin
                mem_pc <= mem_pc;
                mem_opcode <= NOP_INT;
                mem_data <= 0;
                mem_reg_addr <= zero;
                mem_reg_en <= 0;
                mem_end_sim <= 0;
                mem_npu_inst <= 0;
                mem_npu_inst_packet <= 0;
                mem_npu_func3 <= 0;
            end
        end
    end

endmodule
