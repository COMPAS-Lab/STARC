`include "lru.sv"

module dcache
#(
    ID_WIDTH = 13,
    ADDR_WIDTH = 64,
    DATA_WIDTH = 64,
    STRB_WIDTH = DATA_WIDTH/8
)
(

	//Limitation: the RISC-V CBO commands do not update the dirty or valid bits of the writeback cache.
	//Reading an invalidated dcache line that is still in writeback (no B response yet) will not go to memory.
    input  clk,
    input  reset,
    
    // Pipeline interface
    input        [63:0]   in_addr,
    input        [63:0]   wdata,
    input        [ 1:0]   wlen, // len = 2 ^ wlen bytes
    input                 dcache_enable,
    input                 wrn, // write = 1 / read = 0
	input				  flush,
    input                 virtual_mode, // determines "in_addr" is virtual or physical

    output  reg  [63:0]   rdata,
    output  reg           dcache_valid,
	output  reg           flush_stall,
    output  reg           write_done,

    // (TLB port)
    input        [63:0]   translated_addr,
    input                 translated_addr_valid,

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
    
    //AXI Interface (dcache)
    output  reg  [ID_WIDTH-1:0]     i_dcache_m_axi_awid,
    output  reg  [ADDR_WIDTH-1:0]   i_dcache_m_axi_awaddr,
    output  wire [7:0]              i_dcache_m_axi_awlen,
    output  wire [2:0]              i_dcache_m_axi_awsize,
    output  reg  [1:0]              i_dcache_m_axi_awburst,
    output  reg                     i_dcache_m_axi_awlock,
    output  reg  [3:0]              i_dcache_m_axi_awcache,
    output  reg  [2:0]              i_dcache_m_axi_awprot,
    output  wire                    i_dcache_m_axi_awvalid,
    input   wire                    i_dcache_m_axi_awready,
    output  wire [DATA_WIDTH-1:0]   i_dcache_m_axi_wdata,
    output  reg  [STRB_WIDTH-1:0]   i_dcache_m_axi_wstrb,
    output  wire                    i_dcache_m_axi_wlast,
    output  wire                    i_dcache_m_axi_wvalid,
    input   wire                    i_dcache_m_axi_wready,
    input   wire [ID_WIDTH-1:0]     i_dcache_m_axi_bid,
    input   wire [1:0]              i_dcache_m_axi_bresp,
    input   wire                    i_dcache_m_axi_bvalid,
    output  reg                     i_dcache_m_axi_bready,
    output  reg  [ID_WIDTH-1:0]     i_dcache_m_axi_arid,
    output  reg  [ADDR_WIDTH-1:0]   i_dcache_m_axi_araddr,
    output  wire [7:0]              i_dcache_m_axi_arlen,
    output  wire [2:0]              i_dcache_m_axi_arsize,
    output  reg  [1:0]              i_dcache_m_axi_arburst,
    output  reg                     i_dcache_m_axi_arlock,
    output  reg  [3:0]              i_dcache_m_axi_arcache,
    output  reg  [2:0]              i_dcache_m_axi_arprot,
    output  wire                    i_dcache_m_axi_arvalid,
    input   wire                    i_dcache_m_axi_arready,
    input   wire [ID_WIDTH-1:0]     i_dcache_m_axi_rid,
    input   wire [DATA_WIDTH-1:0]   i_dcache_m_axi_rdata,
    input   wire [1:0]              i_dcache_m_axi_rresp,
    input   wire                    i_dcache_m_axi_rlast,
    input   wire                    i_dcache_m_axi_rvalid,
    output  wire                    i_dcache_m_axi_rready,
    input   wire                    i_dcache_m_axi_acvalid,
    output  wire                    i_dcache_m_axi_acready,
    input   wire [ADDR_WIDTH-1:0]   i_dcache_m_axi_acaddr,
    input   wire [3:0]              i_dcache_m_axi_acsnoop
);

    parameter WORD_LEN = 8; // number of bytes in word
    parameter LOG_WORD_LEN = 3; // log(number of bytes in word)
    parameter LINE_LEN = 8; // number of words in line
    parameter LOG_LINE_LEN = 3; // log(number of words in line)
    parameter SIZE = 1 * 1024; // size of cache in bytes (was 16 x 1024 originally)
    parameter WAYS = 4; // 4-way
    parameter SETS = SIZE / (WAYS * LINE_LEN * WORD_LEN); // number of sets in cache
    parameter LOG_SETS = 2; // log(number of sets in cache) (was 6)
    parameter LRU_LEN = 5; // 5 bit is enough for 4-way

    parameter RAM_BASE_ADDR = 64'h0000800000000000; //updated for new DDR location
	parameter RAM_START = 	32'h80000000; //End of Cacheless region
	parameter IO_START = 	32'h70000000; //Start of Cacheless region
	
	wire [ADDR_WIDTH-1:LOG_SETS+LOG_LINE_LEN+LOG_WORD_LEN] trns_tag = translated_addr[ADDR_WIDTH-1:LOG_SETS+LOG_LINE_LEN+LOG_WORD_LEN];
	wire [ADDR_WIDTH-1:0] addr = virtual_mode ? {trns_tag, in_addr[LOG_SETS+LOG_LINE_LEN+LOG_WORD_LEN-1:0]} : in_addr;
	wire [LOG_SETS+LOG_LINE_LEN+LOG_WORD_LEN-1:LOG_LINE_LEN+LOG_WORD_LEN] index = addr[LOG_SETS+LOG_LINE_LEN+LOG_WORD_LEN-1:LOG_LINE_LEN+LOG_WORD_LEN];
	
    integer mru;
	reg [DATA_WIDTH-1:0] mem [SETS * WAYS * LINE_LEN];
    reg [ADDR_WIDTH-1:LOG_SETS+LOG_LINE_LEN+LOG_WORD_LEN] line_tag [SETS][WAYS];
    reg line_valid [SETS][WAYS];
    reg line_dirty [SETS][WAYS];
    reg [LRU_LEN-1:0] line_lru [SETS];
    reg [3:0] state;
    reg [63:0] rplc_addr;
    reg [LOG_LINE_LEN+LOG_WORD_LEN-1:LOG_WORD_LEN] rplc_offset;
    wire [LOG_SETS+LOG_LINE_LEN+LOG_WORD_LEN-1:LOG_LINE_LEN+LOG_WORD_LEN] rplc_index = rplc_addr[LOG_SETS+LOG_LINE_LEN+LOG_WORD_LEN-1:LOG_LINE_LEN+LOG_WORD_LEN];
    wire [ADDR_WIDTH-1:LOG_SETS+LOG_LINE_LEN+LOG_WORD_LEN] rplc_tag = rplc_addr[ADDR_WIDTH-1:LOG_SETS+LOG_LINE_LEN+LOG_WORD_LEN];
    wire [1:0] victim_way = !line_valid[index][0] ? 2'h0 : !line_valid[index][1] ? 2'h1 : !line_valid[index][2] ? 2'h2 : !line_valid[index][3] ? 2'h3 : line_lru[index][1:0];
    reg [1:0] rplc_way;

    wire [LOG_SETS+LOG_LINE_LEN+LOG_WORD_LEN-1:LOG_LINE_LEN+LOG_WORD_LEN] snoop_index = i_dcache_m_axi_acaddr[LOG_SETS+LOG_LINE_LEN+LOG_WORD_LEN-1:LOG_LINE_LEN+LOG_WORD_LEN];
    wire [ADDR_WIDTH-1:LOG_SETS+LOG_LINE_LEN+LOG_WORD_LEN] snoop_tag = i_dcache_m_axi_acaddr[ADDR_WIDTH-1:LOG_SETS+LOG_LINE_LEN+LOG_WORD_LEN];
    integer snoop_way;

    
    wire [LOG_LINE_LEN+LOG_WORD_LEN-1:LOG_WORD_LEN] offset = addr[LOG_LINE_LEN+LOG_WORD_LEN-1:LOG_WORD_LEN];
    wire [ADDR_WIDTH-1:LOG_SETS+LOG_LINE_LEN+LOG_WORD_LEN] tag = addr[ADDR_WIDTH-1:LOG_SETS+LOG_LINE_LEN+LOG_WORD_LEN];
	
    wire isIO = addr < RAM_START && addr >= IO_START;
    reg [DATA_WIDTH-1:0] IO_reg;
	logic IO_WORD_MISALLIGNED;
	

    always_comb begin
        i_dcache_m_axi_wstrb = 8'h00;
        mmio_m_axi_wstrb = 8'h00;
        if (state == 4'h2 || state == 4'hB)
            i_dcache_m_axi_wstrb = 8'hff;
        else if (state == 4'h6)
            case(wlen)
            2'h0: mmio_m_axi_wstrb = IO_WORD_MISALLIGNED ? 8'h10 : 8'h01;
            2'h1: mmio_m_axi_wstrb = IO_WORD_MISALLIGNED ? 8'h30 : 8'h03;
            2'h2: mmio_m_axi_wstrb = IO_WORD_MISALLIGNED ? 8'hF0 : 8'h0f;
            2'h3: mmio_m_axi_wstrb = 8'hff;
            endcase
    end

    always_comb begin
        i_dcache_m_axi_araddr = 0;
        mmio_m_axi_araddr = 0;
        if (state == 4'h3) //when in RAM mode, we need to apply an offset
            i_dcache_m_axi_araddr = {RAM_BASE_ADDR[ADDR_WIDTH-1:31], rplc_addr[30:LOG_LINE_LEN+LOG_WORD_LEN], RAM_BASE_ADDR[LOG_LINE_LEN+LOG_WORD_LEN-1:0]}; //always start blocks at 0 offset
        else if (state == 4'h7)
            case(wlen)
            2'h0: mmio_m_axi_araddr = rplc_addr[ADDR_WIDTH-1:0];
            2'h1: mmio_m_axi_araddr = rplc_addr[ADDR_WIDTH-1:1] << 1;
            2'h2: mmio_m_axi_araddr = rplc_addr[ADDR_WIDTH-1:2] << 2;
            2'h3: mmio_m_axi_araddr = rplc_addr[ADDR_WIDTH-1:3] << 3;
            endcase
    end

    always_comb begin
        mmio_m_axi_awaddr = 0;
        i_dcache_m_axi_awaddr = 0;
        if (state == 4'h1)//when in RAM mode, we need to apply an offset
            i_dcache_m_axi_awaddr = {RAM_BASE_ADDR[ADDR_WIDTH-1:31], line_tag[rplc_index][rplc_way][30:8], rplc_index, RAM_BASE_ADDR[LOG_LINE_LEN + LOG_WORD_LEN-1:0]};
        else if (state == 4'hA)//when in RAM mode, we need to apply an offset
            i_dcache_m_axi_awaddr = {RAM_BASE_ADDR[ADDR_WIDTH-1:31], line_tag[rplc_index][mru[1:0]][30:8], rplc_index, RAM_BASE_ADDR[LOG_LINE_LEN + LOG_WORD_LEN-1:0]};
        else if (state == 4'h5) begin
            case(wlen)
            2'h0: mmio_m_axi_awaddr = rplc_addr[ADDR_WIDTH-1:0];
            2'h1: mmio_m_axi_awaddr = rplc_addr[ADDR_WIDTH-1:1] << 1;
            2'h2: mmio_m_axi_awaddr = rplc_addr[ADDR_WIDTH-1:2] << 2;
            2'h3: mmio_m_axi_awaddr = rplc_addr[ADDR_WIDTH-1:3] << 3;
            endcase
			IO_WORD_MISALLIGNED = mmio_m_axi_awaddr[2];
        end
    end

    integer way;
    always_comb begin
        rdata = 0;
        dcache_valid = 1'b0;
        write_done = 1'b0;
		flush_stall = 1'b0;
        mru = 0;
        if (isIO) begin
            rdata = mmio_m_axi_rdata;
            dcache_valid = (state == 4'h8) && mmio_m_axi_rvalid;
            write_done = (state == 4'h9) && mmio_m_axi_bvalid;
        end else begin
			rdata = mem[{index,2'd0,offset}];
            for (way = 0; way < WAYS; way = way + 1)
                if (tag == line_tag[index][way] && line_valid[index][way]) begin
					rdata = mem[{index,way[1:0],offset}];
                    dcache_valid = !i_dcache_m_axi_acvalid && dcache_enable && (!virtual_mode || translated_addr_valid) && !wrn;
                    write_done = state == 4'h0 && !i_dcache_m_axi_acvalid && dcache_enable && (!virtual_mode || translated_addr_valid) && wrn;
					flush_stall = 1; //on Hit, stall until invalid
                    mru = way;
                end
        end
    end

    always_ff @ (posedge clk) begin
        if (reset)
            line_lru <= '{SETS{5'b0_01_00}}; // 3 2 1 0
        else if (dcache_valid || write_done)
            line_lru[index] <= new_lru(line_lru[index], mru);
    end

	assign i_dcache_m_axi_wdata = (state == 4'h2) ? mem[{rplc_index,rplc_way,rplc_offset}] : (state == 4'hB) ? mem[{rplc_index,mru[1:0],rplc_offset}] : 0;
    assign i_dcache_m_axi_acready = state == 4'h0;
    assign i_dcache_m_axi_awvalid = (state == 4'h1 || state == 4'hA);
    assign i_dcache_m_axi_wvalid = (state == 4'h2 || state == 4'hB);
    assign i_dcache_m_axi_arvalid = (state == 4'h3);
    assign i_dcache_m_axi_rready = (state == 4'h4);
    assign i_dcache_m_axi_wlast = (state == 4'h2 || state == 4'hB) ? (rplc_offset == {LOG_LINE_LEN{1'b1}}) : 1'b0;
    assign i_dcache_m_axi_awlen = (state == 4'h1 || state == 4'hA) ? 8'h7 : 8'h0;  // +1 words requested
    assign i_dcache_m_axi_arlen = (state == 4'h3) ? 8'h7 : 8'h0;  // +1 words requested
    assign i_dcache_m_axi_awsize = (state == 4'h1 || state == 4'hA) ? 3'h3 : 3'h0;
    assign i_dcache_m_axi_arsize = (state == 4'h3) ? 3'h3 : 3'h0;
    
    assign mmio_m_axi_wdata = (state != 4'h6) ? 0 : (IO_WORD_MISALLIGNED) ? {IO_reg[31:0],IO_reg[63:32]} : IO_reg; //Swap the two 32-bit words for misaligned IO writes
    assign mmio_m_axi_awvalid = (state == 4'h5);
    assign mmio_m_axi_wvalid = (state == 4'h6);
    assign mmio_m_axi_arvalid =(state == 4'h7);
    assign mmio_m_axi_rready =(state == 4'h8);
    assign mmio_m_axi_wlast = (state == 4'h6) ? 1'b1 : 1'b0;
    assign mmio_m_axi_awlen = (state == 4'h5) ? 8'h0 : 8'h0;  // +1 words requested
    assign mmio_m_axi_arlen = (state == 4'h7) ? 8'h0 : 8'h0;  // +1 words requested
    assign mmio_m_axi_awsize = (state == 4'h5) ? wlen : 3'h0;
    assign mmio_m_axi_arsize = (state == 4'h7) ? wlen : 3'h0;
    
    
    

    always_ff @ (posedge clk) begin
        if (reset) begin
            state <= 4'h0;
            line_valid <= '{SETS{'{WAYS{1'b0}}}};
            line_dirty <= '{SETS{'{WAYS{1'b0}}}};
            rplc_addr <= 0;
            IO_reg <= 0;
            
            i_dcache_m_axi_arid <= 1'b1 << (3-1);      // transaction id
            i_dcache_m_axi_arburst <= 2'h2;// 2 in enum, bursttype=wrap
            i_dcache_m_axi_arlock <= 1'b0; // no lock
            i_dcache_m_axi_arcache <= 4'h0;// no cache
            i_dcache_m_axi_arprot <= 3'h6; // enum, means something
            i_dcache_m_axi_awid <= 1;      // transaction id
            i_dcache_m_axi_awburst <= 2'h1;// 1 in enum, bursttype=incr
            i_dcache_m_axi_awlock <= 1'b0; // no lock
            i_dcache_m_axi_awcache <= 4'h0;// no cache
            i_dcache_m_axi_awprot <= 3'h6; // enum, means something
            i_dcache_m_axi_bready <= 1'b1;
            
            mmio_m_axi_arid <= 1'b1 << (3);      // transaction id
            mmio_m_axi_arburst <= 2'h2;// 2 in enum, bursttype=wrap
            mmio_m_axi_arlock <= 1'b0; // no lock
            mmio_m_axi_arcache <= 4'h0;// no cache
            mmio_m_axi_arprot <= 3'h6; // enum, means something
            mmio_m_axi_awid <= 4;      // transaction id
            mmio_m_axi_awburst <= 2'h1;// 1 in enum, bursttype=incr
            mmio_m_axi_awlock <= 1'b0; // no lock
            mmio_m_axi_awcache <= 4'h0;// no cache
            mmio_m_axi_awprot <= 3'h6; // enum, means something
            mmio_m_axi_bready <= 1'b1;
            
        end else begin
            case(state)
            4'h0: begin // idle
                if(i_dcache_m_axi_acvalid && (i_dcache_m_axi_acsnoop == 4'hd)) begin // snoop invalidation
                    for (snoop_way = 0; snoop_way < WAYS; snoop_way = snoop_way + 1)
                        if(line_tag[snoop_index][snoop_way] == snoop_tag) begin
                            line_valid[snoop_index][snoop_way] <= 1'b0;
                            line_dirty[snoop_index][snoop_way] <= 1'b0;
                        end
                end else if(dcache_enable && (!virtual_mode || translated_addr_valid)) begin
                    rplc_addr <= addr;
                    if(isIO) begin
                        if(wrn) begin // IO write
                            IO_reg <= wdata;
                            state <= 4'h5;
                        end else // IO read
                            state <= 4'h7;
                    end else begin
                        rplc_way <= victim_way;
                        if(dcache_valid || write_done) begin // hit
                            if(write_done) begin // write
                                case(wlen)
								2'h0: mem[{index, mru[1:0], offset}][8*addr[LOG_WORD_LEN-1:0]+:8] <= wdata;
                                2'h1: mem[{index, mru[1:0], offset}][16*addr[LOG_WORD_LEN-1:1]+:16] <= wdata;
                                2'h2: mem[{index, mru[1:0], offset}][32*addr[LOG_WORD_LEN-1]+:32] <= wdata;
                                2'h3: mem[{index, mru[1:0], offset}] <= wdata;
                                endcase

                                line_dirty[index][mru[1:0]] <= 1'b1;
								
                            end
							if(flush && line_dirty[index][mru[1:0]]) //flush requested, line is dirty (already know hit happened)
								state <= 4'hA;
                        end else if(line_valid[index][victim_way] && line_dirty[index][victim_way]) // miss needs write back
								state <= 4'h1;
                        else // miss no need to write back
                            state <= 4'h3;
                    end
                end
            end
            4'h1: begin // write back address channel
                rplc_offset <= 0;
                if(i_dcache_m_axi_awready)
                    state <= 4'h2;
            end
            4'h2: begin // write back data channel
                if(i_dcache_m_axi_wready) begin
                    rplc_offset <= rplc_offset + 1;
                    if(i_dcache_m_axi_wlast) begin
                        line_dirty[rplc_index][rplc_way] <= 1'b0;
                        state <= 4'h3;
                    end
                end
            end //(either add new state for b chan or latch signal for b_valid before return to '0')
            4'h3: begin // address channel
                line_tag[rplc_index][rplc_way] <= rplc_tag;
                line_valid[rplc_index][rplc_way] <= 1'b0;
                rplc_offset <= 0;// rplc_addr[LOG_LINE_LEN+LOG_WORD_LEN-1:LOG_WORD_LEN]; start at 0 offset
                if(i_dcache_m_axi_arready)
                    state <= 4'h4;
            end
            4'h4: begin // data channel
                if(i_dcache_m_axi_rvalid) begin
					mem[{rplc_index, rplc_way, rplc_offset}] <= i_dcache_m_axi_rdata;
                    rplc_offset <= rplc_offset + 1;
                    if(i_dcache_m_axi_rlast) begin
                        line_valid[rplc_index][rplc_way] <= 1'b1;
                        state <= 4'h0;
                    end
                end
            end
            4'h5: begin // IO write address channel
                if(mmio_m_axi_awready)
                    state <= 4'h6;
            end
            4'h6: begin // IO write data channel
                if(mmio_m_axi_wready)
                    state <= 4'h9;
            end
            4'h9: begin // IO wait for write Confirm
                if(mmio_m_axi_bvalid)
                    state <= 4'h0; //Add another state to wait for the b channel response (fix write_done)
            end
            
            4'h7: begin // IO read address channel
                if(mmio_m_axi_arready)
                    state <= 4'h8;
            end
            4'h8: begin // IO read data channel
                if(mmio_m_axi_rvalid)
                    state <= 4'h0;
            end
			4'hA: begin // write back address channel (flush)
                rplc_offset <= 0;
                if(i_dcache_m_axi_awready)
                    state <= 4'hB;
            end
            4'hB: begin // write back data channel (flush)
                if(i_dcache_m_axi_wready) begin
                    rplc_offset <= rplc_offset + 1;
                    if(i_dcache_m_axi_wlast) begin
                        line_dirty[rplc_index][mru[1:0]] <= 1'b0;
						line_valid[rplc_index][mru[1:0]] <= 1'b0;
                        state <= 4'h0;
                    end
                end
            end
            default: state <= 4'h0;
            endcase
        end
    end
endmodule
