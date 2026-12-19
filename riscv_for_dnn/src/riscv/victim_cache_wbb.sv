module victim_cache_writeback
#(
    ID_WIDTH = 13,
    ADDR_WIDTH = 64,
    DATA_WIDTH = 64,
    STRB_WIDTH = DATA_WIDTH/8
)
(    
	//Limitation: the RISC-V CBO commands do not update the dirty or valid bits of this cache.
	//Reading an invalidated dcache line that is still held here will not go to memory.
    input  clk,
    input  reset,
    
    // dcache interface
    input   wire [ID_WIDTH-1:0]     i_dcache_m_axi_awid,
    input   wire [ADDR_WIDTH-1:0]   i_dcache_m_axi_awaddr,
    input   wire [7:0]              i_dcache_m_axi_awlen,
    input   wire [2:0]              i_dcache_m_axi_awsize,
    input   wire [1:0]              i_dcache_m_axi_awburst,
    input   wire                    i_dcache_m_axi_awlock,
    input   wire [3:0]              i_dcache_m_axi_awcache,
    input   wire [2:0]              i_dcache_m_axi_awprot,
    input   wire                    i_dcache_m_axi_awvalid,
    output  wire                    i_dcache_m_axi_awready,
    input   wire [DATA_WIDTH-1:0]   i_dcache_m_axi_wdata,
    input   wire [STRB_WIDTH-1:0]   i_dcache_m_axi_wstrb,
    input   wire                    i_dcache_m_axi_wlast,
    input   wire                    i_dcache_m_axi_wvalid,
    output  wire                    i_dcache_m_axi_wready,
    output  wire [ID_WIDTH-1:0]     i_dcache_m_axi_bid,
    output  wire [1:0]              i_dcache_m_axi_bresp,
    output  wire                    i_dcache_m_axi_bvalid,
    input   wire                    i_dcache_m_axi_bready,
    input   wire [ID_WIDTH-1:0]     i_dcache_m_axi_arid,
    input   wire [ADDR_WIDTH-1:0]   i_dcache_m_axi_araddr,
    input   wire [7:0]              i_dcache_m_axi_arlen,
    input   wire [2:0]              i_dcache_m_axi_arsize,
    input   wire [1:0]              i_dcache_m_axi_arburst,
    input   wire                    i_dcache_m_axi_arlock,
    input   wire [3:0]              i_dcache_m_axi_arcache,
    input   wire [2:0]              i_dcache_m_axi_arprot,
    input   wire                    i_dcache_m_axi_arvalid,
    output  wire                    i_dcache_m_axi_arready,
    output  wire [ID_WIDTH-1:0]     i_dcache_m_axi_rid,
    output  wire [DATA_WIDTH-1:0]   i_dcache_m_axi_rdata,
    output  wire [1:0]              i_dcache_m_axi_rresp,
    output  wire                    i_dcache_m_axi_rlast,
    output  wire                    i_dcache_m_axi_rvalid,
    input   wire                    i_dcache_m_axi_rready,
    output  wire                    i_dcache_m_axi_acvalid,
    input   wire                    i_dcache_m_axi_acready,
    output  wire [ADDR_WIDTH-1:0]   i_dcache_m_axi_acaddr,
    output  wire [3:0]              i_dcache_m_axi_acsnoop,

    //AXI Interface (output)
    output  reg  [ID_WIDTH-1:0]     dcache_m_axi_awid,
    output  reg  [ADDR_WIDTH-1:0]   dcache_m_axi_awaddr,
    output  wire [7:0]              dcache_m_axi_awlen,
    output  wire [2:0]              dcache_m_axi_awsize,
    output  reg  [1:0]              dcache_m_axi_awburst,
    output  reg                     dcache_m_axi_awlock,
    output  reg  [3:0]              dcache_m_axi_awcache,
    output  reg  [2:0]              dcache_m_axi_awprot,
    output  wire                    dcache_m_axi_awvalid,
    input   wire                    dcache_m_axi_awready,
    output  wire [DATA_WIDTH-1:0]   dcache_m_axi_wdata,
    output  reg  [STRB_WIDTH-1:0]   dcache_m_axi_wstrb,
    output  wire                    dcache_m_axi_wlast,
    output  wire                    dcache_m_axi_wvalid,
    input   wire                    dcache_m_axi_wready,
    input   wire [ID_WIDTH-1:0]     dcache_m_axi_bid,
    input   wire [1:0]              dcache_m_axi_bresp,
    input   wire                    dcache_m_axi_bvalid,
    output  reg                     dcache_m_axi_bready,
    output  reg  [ID_WIDTH-1:0]     dcache_m_axi_arid,
    output  reg  [ADDR_WIDTH-1:0]   dcache_m_axi_araddr,
    output  wire [7:0]              dcache_m_axi_arlen,
    output  wire [2:0]              dcache_m_axi_arsize,
    output  reg  [1:0]              dcache_m_axi_arburst,
    output  reg                     dcache_m_axi_arlock,
    output  reg  [3:0]              dcache_m_axi_arcache,
    output  reg  [2:0]              dcache_m_axi_arprot,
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
    input   wire [3:0]              dcache_m_axi_acsnoop
);

    parameter WORD_LEN = 8; // number of bytes in word
    parameter LOG_WORD_LEN = 3; // log(number of bytes in word)
    parameter LINE_LEN = 8; // number of words in line
    parameter LOG_LINE_LEN = 3; // log(number of words in line)
    parameter WAYS = 4; // 4-block buffers
    parameter LOG_WAYS = 2; // log(number of buffers)
    
    logic   [ID_WIDTH-1:0]     reg_dcache_m_axi_arid;
    logic   [ADDR_WIDTH-1:0]   reg_dcache_m_axi_araddr;
    logic   [7:0]              reg_dcache_m_axi_arlen;
    logic   [2:0]              reg_dcache_m_axi_arsize;
    logic   [1:0]              reg_dcache_m_axi_arburst;
    logic                      reg_dcache_m_axi_arlock;
    logic   [3:0]              reg_dcache_m_axi_arcache;
    logic   [2:0]              reg_dcache_m_axi_arprot;
    logic                      reg_dcache_m_axi_arvalid;
	
    
	reg [DATA_WIDTH-1:0] mem [WAYS * LINE_LEN];
    reg [ADDR_WIDTH-1:LOG_LINE_LEN+LOG_WORD_LEN] line_tag [WAYS];
    integer mru;
    logic line_valid [WAYS];
    logic [2:0] line_dirty [WAYS];
    logic line_dirty_dec [WAYS];
    logic line_dirty_inc [WAYS];
    logic [2:0] line_posted [WAYS];
    logic line_posted_dec [WAYS];
    logic line_posted_inc [WAYS];
    logic [3:0] state;
    logic [3:0] wr_state;
    logic [1:0] victim_way;
    logic all_full;
    logic [1:0] backup_victim_way;
    logic [1:0] victim_in_proc;
    logic [1:0] wr_victim_in_proc;
    logic [LOG_LINE_LEN+LOG_WORD_LEN-1:LOG_WORD_LEN] offset;
    logic [LOG_LINE_LEN+LOG_WORD_LEN-1:LOG_WORD_LEN] wr_offset;
    logic [4:0] line_lru;
    logic [1:0] write_tag;
    logic [3:0] write_hit;
	
    assign all_full = ((line_dirty[0]!=0 && line_dirty[1]!=0 && line_dirty[2]!=0 && line_dirty[3]!=0) || line_dirty[0]==7 || line_dirty[1]==7 || line_dirty[2]==7 || line_dirty[3]==7) ? 1'h1 : 1'h0; //what if all buffers are dirty?
    assign backup_victim_way = line_dirty[0]==0 ? 2'h0 : line_dirty[1]==0 ? 2'h1 : line_dirty[2]==0 ? 2'h2 : line_dirty[3]==0 ? 2'h3 : 2'h0; //what if the LRU is dirty?
    assign victim_way = !line_valid[0] ? 2'h0 : !line_valid[1] ? 2'h1 : !line_valid[2] ? 2'h2 : !line_valid[3] ? 2'h3 : line_dirty[line_lru[1:0]]!=0 ? backup_victim_way : line_lru[1:0]; //pick unused or LRU


    //controlled aw bus
    assign dcache_m_axi_awid[ID_WIDTH-1:2] = 0;
    assign dcache_m_axi_awid[1:0] = wr_victim_in_proc; //ID == block of victim buffer
    assign dcache_m_axi_awaddr[ADDR_WIDTH-1:LOG_LINE_LEN+LOG_WORD_LEN] = (wr_state == 1) ? line_tag[wr_victim_in_proc] : 0;
    assign dcache_m_axi_awaddr[LOG_LINE_LEN+LOG_WORD_LEN-1:0] = 0;
    assign dcache_m_axi_awlen = (wr_state == 1) ? 8'h7 : 0;
    assign dcache_m_axi_awsize = (wr_state == 1) ? 3'h3 : 0;
    assign dcache_m_axi_awburst = (wr_state == 1) ? 2'h1 : 0;
    assign dcache_m_axi_awlock = (wr_state == 1) ? 1'b0 : 0;
    assign dcache_m_axi_awcache = (wr_state == 1) ? 4'h0 : 0;
    assign dcache_m_axi_awprot = (wr_state == 1) ? 3'h6 : 0;
    assign dcache_m_axi_awvalid = (wr_state == 1) ? 1'h1 : 1'h0;
    assign i_dcache_m_axi_awready = !all_full;
    
    //controlled w bus:
    assign dcache_m_axi_wdata = (wr_state == 2) ? mem[{wr_victim_in_proc, wr_offset}] : 0;
    assign dcache_m_axi_wstrb = (wr_state == 2) ? 8'hff : 8'h00;
    assign dcache_m_axi_wlast = (wr_offset == {LOG_LINE_LEN{1'b1}}) ? 1'h1 : 1'h0;
    assign dcache_m_axi_wvalid = (wr_state == 2) ? 1'h1 : 1'h0;;
    assign i_dcache_m_axi_wready = 1'h1;
    

    integer wr_way;
    always_ff @ (posedge clk) begin
        if (reset) begin
            wr_state <= 4'h0;
            line_posted_dec <= '{WAYS{1'b0}};
            line_posted_inc <= '{WAYS{1'b0}};
        end else begin
            line_posted_dec <= '{WAYS{1'b0}};
            if(dcache_m_axi_bvalid)
                line_posted_dec[dcache_m_axi_bid[1:0]] <= 1'h1; //clear posted once the dirty is cleared
            line_posted_inc <= '{WAYS{1'b0}};
            case(wr_state)
            4'h0: begin //wait for new writeback
                    wr_state <= 4'h0; //if no dirty and unposted, wait
                    wr_offset <= 0;
                    for (wr_way = 0; wr_way < WAYS; wr_way = wr_way + 1)
                        if (line_dirty[wr_way] > line_posted[wr_way]) begin //if there is a block that needs to write out
                            wr_victim_in_proc <= wr_way;
                            wr_state <= 4'h1; //move to write address state
                            wr_offset <= 0;
                        end    
            end 
            4'h1: begin //write address
                if(dcache_m_axi_awready) begin
                    wr_state <= 4'h2; //done with address write
                    line_posted_inc[wr_victim_in_proc] <= 1;
                end
            end
            4'h2: begin //writing data to Bus    
                if(dcache_m_axi_wready) begin
                    wr_offset <= wr_offset +1;
                    if(wr_offset == {LOG_LINE_LEN{1'b1}})
                        wr_state <= 4'h0; //done with write
                end
            end
            default: wr_state <= 4'h0;
            endcase
        end
    end
    
   
    always_ff @ (posedge clk) begin
        if (reset)
            line_lru <= {5'b0_01_00}; // 3 2 1 0
        else if (state != 0)
            line_lru <= new_lru(line_lru, victim_in_proc); //keeps track of LRU values
    end
     
    //pass through cache lines?
    assign i_dcache_m_axi_acvalid = dcache_m_axi_acvalid;
    assign dcache_m_axi_acready = i_dcache_m_axi_acready;
    assign i_dcache_m_axi_acaddr = dcache_m_axi_acaddr;
    assign i_dcache_m_axi_acsnoop = dcache_m_axi_acsnoop;
    
    //pass through b lines:
    assign i_dcache_m_axi_bid = dcache_m_axi_bid;
    assign i_dcache_m_axi_bresp = dcache_m_axi_bresp;
    assign i_dcache_m_axi_bvalid = dcache_m_axi_bvalid;
    assign dcache_m_axi_bready = i_dcache_m_axi_bready;
    
    //when read address miss, send packet until accepted
    assign i_dcache_m_axi_arready = (state == 0); //always ready for a read address
    assign dcache_m_axi_arid  = (state == 2) ? reg_dcache_m_axi_arid : 0;
    assign dcache_m_axi_araddr = (state == 2) ? reg_dcache_m_axi_araddr : 0;
    assign dcache_m_axi_arlen = (state == 2) ? reg_dcache_m_axi_arlen : 0;
    assign dcache_m_axi_arsize = (state == 2) ? reg_dcache_m_axi_arsize : 0;
    assign dcache_m_axi_arburst = (state == 2) ? reg_dcache_m_axi_arburst : 0;
    assign dcache_m_axi_arlock = (state == 2) ? reg_dcache_m_axi_arlock : 0;
    assign dcache_m_axi_arcache = (state == 2) ? reg_dcache_m_axi_arcache : 0;
    assign dcache_m_axi_arprot = (state == 2) ? reg_dcache_m_axi_arprot : 0;
    assign dcache_m_axi_arvalid = (state == 2) ? reg_dcache_m_axi_arvalid : 0;
    
    //state 4 is read data pass through, state 3 is drive, else idle
    assign i_dcache_m_axi_rid   = (state == 4) ? dcache_m_axi_rid : reg_dcache_m_axi_arid;
    assign i_dcache_m_axi_rdata = (state == 4) ? dcache_m_axi_rdata : mem[{victim_in_proc, offset}];
    assign i_dcache_m_axi_rresp = (state == 4) ? dcache_m_axi_rresp : 2'h1; //Unused by the dcache
    assign i_dcache_m_axi_rlast = (state == 4) ? dcache_m_axi_rlast : offset == {LOG_LINE_LEN{1'b1}}; //on 7th walue, send last
    assign i_dcache_m_axi_rvalid = (state == 4) ? dcache_m_axi_rvalid : (state == 3);
    assign dcache_m_axi_rready =  (state == 4) ? i_dcache_m_axi_rready : 1'h0;
    
    integer way3;
    always_ff @ (posedge clk) begin
        if (reset) begin
            line_dirty <= '{WAYS{3'b0}}; 
            line_posted <= '{WAYS{3'b0}};
        end else begin
            for(way3 = 0; way3 < WAYS; way3 = way3+1) begin
                if((line_dirty_inc[way3] && line_dirty_dec[way3]) || (!line_dirty_inc[way3] && !line_dirty_dec[way3]))
                    line_dirty[way3] <= line_dirty[way3];
                else if(line_dirty_inc[way3])
                    line_dirty[way3] <= line_dirty[way3] +1;
                else
                    line_dirty[way3] <= line_dirty[way3] - 1;
                    
                if((line_posted_inc[way3] && line_posted_dec[way3]) || (!line_posted_inc[way3] && !line_posted_dec[way3]))
                    line_posted[way3] <= line_posted[way3];
                else if(line_posted_inc[way3])
                    line_posted[way3] <= line_posted[way3] +1;
                else
                    line_posted[way3] <= line_posted[way3] - 1; 
            end
        end
    end
    
    
    integer way2;
    always_comb begin
        for (way2 = 0; way2 < WAYS; way2 = way2 + 1)
            if (i_dcache_m_axi_awaddr[ADDR_WIDTH-1:LOG_LINE_LEN+LOG_WORD_LEN] == line_tag[way2]) begin //if we already have a version of the block, overwrite
                write_tag <= way2;
                write_hit[way2] <= 1;
            end else
            write_hit[way2] <= 0;
    end
    integer way;
    always_ff @ (posedge clk) begin
        if (reset) begin
            state <= 4'h0;
            line_valid <= '{WAYS{1'b0}};
            line_dirty_dec <= '{WAYS{1'b0}}; 
            line_dirty_inc <= '{WAYS{1'b0}}; 
        end else begin
            line_dirty_dec <= '{WAYS{1'b0}}; 
            line_dirty_inc <= '{WAYS{1'b0}}; 
            if(dcache_m_axi_bvalid)
                line_dirty_dec[dcache_m_axi_bid[1:0]] <= 1'h1; //clear dirty once write goes through
            case(state)
            4'h0: begin //wait for address beat
                if(i_dcache_m_axi_awvalid && !all_full) begin //valid write operation w/ space to cache
                    if(write_hit == 0) begin
                        victim_in_proc <= victim_way; //keep track of where to write
                        mru <= victim_way;
                        line_dirty_inc[victim_way] <= 1'h1; //update dirty/valid lines
                        line_valid[victim_way] <= 1'h1; //update dirty/valid lines 
                        line_tag[victim_way] <= i_dcache_m_axi_awaddr[ADDR_WIDTH-1:LOG_LINE_LEN+LOG_WORD_LEN]; //strip off address for tag
                    end else begin //same tag, still valid
                        victim_in_proc <= write_tag; //keep track of where to write
                        mru <= write_tag;
                        line_dirty_inc[write_tag] <= 1'h1; //update dirty/valid lines
                    end
                    state <= 4'h1; //move to write state
                    offset <= 0;
                end 
                if(i_dcache_m_axi_arvalid) begin //valid read operation
                    state <= 4'h2; //go to pass through read state
                    reg_dcache_m_axi_arid      <= i_dcache_m_axi_arid;
                    reg_dcache_m_axi_araddr    <= i_dcache_m_axi_araddr;
                    reg_dcache_m_axi_arlen     <= i_dcache_m_axi_arlen;
                    reg_dcache_m_axi_arsize    <= i_dcache_m_axi_arsize;
                    reg_dcache_m_axi_arburst   <= i_dcache_m_axi_arburst;
                    reg_dcache_m_axi_arlock    <= i_dcache_m_axi_arlock;
                    reg_dcache_m_axi_arcache   <= i_dcache_m_axi_arcache;
                    reg_dcache_m_axi_arprot    <= i_dcache_m_axi_arprot;
                    reg_dcache_m_axi_arvalid   <= i_dcache_m_axi_arvalid;
                    for (way = 0; way < WAYS; way = way + 1)
                        if (i_dcache_m_axi_araddr[ADDR_WIDTH-1:LOG_LINE_LEN+LOG_WORD_LEN] == line_tag[way] && line_valid[way]) begin
                            victim_in_proc <= way;
                            mru <= way;
                            offset <= 0;
                            state <= 4'h3; //go to address read state
                        end                    
                end
            end 
            4'h1: begin //writing data to cache     
                if(i_dcache_m_axi_wvalid) begin
                    offset <= offset +1;
                    mem[{victim_in_proc, offset}] <= i_dcache_m_axi_wdata;
                    if(i_dcache_m_axi_wlast)
                        state <= 4'h0; //done with write
                end
            end
            4'h2: begin //pass through read address
                if(dcache_m_axi_arready)
                    state <= 4'h4; //done with address read
            end
            4'h3: begin //cache hit read state
                if(i_dcache_m_axi_rready) begin
                    offset <= offset +1;
                    if(offset == {LOG_LINE_LEN{1'b1}})
                        state <= 4'h0; //done with cache read
                end
            end
            4'h4: begin //pass through read data
                if(i_dcache_m_axi_rready && dcache_m_axi_rvalid && dcache_m_axi_rlast)
                    state <= 4'h0; //done with bus read
            end
            default: state <= 4'h0;
            endcase
        end
    end
endmodule