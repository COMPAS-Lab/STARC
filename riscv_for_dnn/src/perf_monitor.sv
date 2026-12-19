
import main_pkg::*;

module perf_monitor
(
     input     clk,
     input     resetn,

     input [INST_SIZE -1:0]                   npu_inst,
     input                                    npu_inst_valid,
     input                                    npu_inst_ready,

     input                                    dma2npu_axis_tvalid,
     input                                    dma2npu_axis_tready,

     input                                    npu2dma_axis_tvalid,
     input                                    npu2dma_axis_tready,
     
     input                                   M_AXIS_MM2S_0_tvalid,
     input                                   M_AXIS_MM2S_0_tready, 
     
     input                                   M_AXIS_MM2S_1_tvalid,
     input                                   M_AXIS_MM2S_1_tready, 
     
     input                                   M_AXIS_MM2S_2_tvalid,
     input                                   M_AXIS_MM2S_2_tready, 

     input                                   M_AXIS_MM2S_3_tvalid,
     input                                   M_AXIS_MM2S_3_tready, 
     
     input                                   M_AXIS_MM2S_4_tvalid,
     input                                   M_AXIS_MM2S_4_tready, 
     
     (* MARK_DEBUG = "TRUE" *) output [63:0]    debug_0,
     (* MARK_DEBUG = "TRUE" *) output [63:0]  	debug_1
);

logic [31:0] count_full; //cycles where a RTX inst is ready but STARC isn't
logic [31:0] count_mem_in;
logic [31:0] count_mem_out;

//Note: count_bad checks !full rather than empty, and excludes cycles with any memory operation in progress
logic [31:0] count_bad; //cycles where RTX isn't valid, fifo isn't full, and no memory is in progress
logic [31:0] count_runtime; //cycles from first instruction until last instruction
logic [31:0] count_runtime_helper; //cycles since last instruction

logic [31:0] out_count_full;
logic [31:0] out_count_mem_in;
logic [31:0] out_count_mem_out;
logic [31:0] out_count_bad;
logic [31:0] out_count_runtime;

logic init;

logic mem_in_valid;
logic mem_in_ready;

assign mem_in_valid = dma2npu_axis_tvalid || M_AXIS_MM2S_0_tvalid || M_AXIS_MM2S_1_tvalid || M_AXIS_MM2S_2_tvalid || M_AXIS_MM2S_3_tvalid || M_AXIS_MM2S_4_tvalid;
assign mem_in_ready = dma2npu_axis_tready || M_AXIS_MM2S_0_tready || M_AXIS_MM2S_1_tready || M_AXIS_MM2S_2_tready || M_AXIS_MM2S_3_tready || M_AXIS_MM2S_4_tready;

assign debug_0[31:0] = out_count_runtime;
assign debug_0[63:32] = out_count_full;
assign debug_1[31:0] = out_count_bad;
assign debug_1[63:32] = out_count_runtime;


always_ff @(posedge clk) begin
     if(!resetn) begin
          count_full <= 0;
		  count_mem_in <= 0;
		  count_bad <= 0;
		  count_runtime <= 0;
		  count_mem_out <= 0;
		  count_runtime_helper <= 0;
		  init <= 0;
	end
    else if(!init && npu_inst_ready && npu_inst_valid)
		init <= 1;
	else if(init) begin
		out_count_full 		<= count_full;
		out_count_mem_in	<= count_mem_in;
		out_count_mem_out	<= count_mem_out;
		out_count_bad 		<= count_bad;
		out_count_runtime	<= count_runtime;
		count_runtime_helper <= count_runtime_helper + 1;
		if(!npu_inst_ready && npu_inst_valid)
          count_full <= count_full + 1;
		if(npu_inst_ready && !npu_inst_valid && !mem_in_valid && !mem_in_ready && !npu2dma_axis_tvalid && !npu2dma_axis_tready)
          count_bad <= count_bad + 1;
		if(npu_inst_ready && npu_inst_valid) begin
          count_runtime_helper <= 0;
		  count_runtime <=  count_runtime_helper + count_runtime;
		end
	end
end
endmodule