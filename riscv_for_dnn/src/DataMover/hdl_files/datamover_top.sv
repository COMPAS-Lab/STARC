`timescale 1 ps / 1 ps  

module data_controller (
    input logic clk,
    input logic slow_clk,
    input logic resetn,
    
    output logic [71:0] S_AXIS_MM2S_CMD_MISC_tdata,
    input logic S_AXIS_MM2S_CMD_MISC_tready,
    output logic S_AXIS_MM2S_CMD_MISC_tvalid,
    output logic [71:0] S_AXIS_MM2S_CMD_MRF_tdata,
    input logic S_AXIS_MM2S_CMD_MRF_tready,
    output logic S_AXIS_MM2S_CMD_MRF_tvalid,
    output logic [71:0] S_AXIS_MM2S_CMD_ROW1_tdata,
    input logic S_AXIS_MM2S_CMD_ROW1_tready,
    output logic S_AXIS_MM2S_CMD_ROW1_tvalid,
    output logic [71:0] S_AXIS_MM2S_CMD_ROW2_tdata,
    input logic S_AXIS_MM2S_CMD_ROW2_tready,
    output logic S_AXIS_MM2S_CMD_ROW2_tvalid,
    output logic [71:0] S_AXIS_MM2S_CMD_ROW3_tdata,
    input logic S_AXIS_MM2S_CMD_ROW3_tready,
    output logic S_AXIS_MM2S_CMD_ROW3_tvalid,
    output logic [71:0] S_AXIS_MM2S_CMD_ROW4_tdata,
    input logic S_AXIS_MM2S_CMD_ROW4_tready,
    output logic S_AXIS_MM2S_CMD_ROW4_tvalid,
    output logic [71:0] S_AXIS_S2MM_CMD_OUTPUT_tdata,
    input logic S_AXIS_S2MM_CMD_OUTPUT_tready,
    output logic S_AXIS_S2MM_CMD_OUTPUT_tvalid,
	
	input logic [7:0] M_AXIS_MM2S_STS_0_tdata, 
	input logic M_AXIS_MM2S_STS_0_tvalid, 
	output logic M_AXIS_MM2S_STS_0_tready,
	
    
    (* MARK_DEBUG = "TRUE" *) input logic [71:0] datamove_inst,
    (* MARK_DEBUG = "TRUE" *) output logic datamove_inst_ready,
    (* MARK_DEBUG = "TRUE" *) input logic datamove_inst_valid,
    
    output logic [4:0] axi_dma_0_M_AXIS_MM2S_tdest, //store from inst, pop out on last
    output logic [4:0] axi_dma_0_M_AXIS_MM2S_tid, //store from inst, pop out on last
    input logic axi_dma_0_M_AXIS_MM2S_tlast,
    input logic axi_dma_0_M_AXIS_MM2S_tready,
    input logic axi_dma_0_M_AXIS_MM2S_tvalid,
    
    output logic [4:0] M_AXIS_MM2S_4_tid, //store from inst, pop out on last
    output logic [4:0] M_AXIS_MM2S_4_tdest, //store from inst, pop out on last
    input logic M_AXIS_MM2S_4_tlast,
    input logic M_AXIS_MM2S_4_tready,
    input logic M_AXIS_MM2S_4_tvalid,
    
    output logic [4:0] M_AXIS_MM2S_0_tid, //store from inst, pop out on last
    output logic [4:0] M_AXIS_MM2S_0_tdest, //store from inst, pop out on last
    input logic M_AXIS_MM2S_0_tlast,
    input logic M_AXIS_MM2S_0_tready,
    input logic M_AXIS_MM2S_0_tvalid
  );

  logic [4:0] MISC_TDEST;
  logic [4:0] MISC_TID;
  logic MISC_Instruction;
  axi_stream_tid_tdest_fifo misc_stream_fifo (
  .clk(clk),                  // input wire clk
  .srst(!resetn),                // input wire srst
  .din({MISC_TDEST,MISC_TID}),                  // input wire [9 : 0] din
  .wr_en(MISC_Instruction),              // input wire wr_en
  .rd_en(axi_dma_0_M_AXIS_MM2S_tvalid && axi_dma_0_M_AXIS_MM2S_tready && axi_dma_0_M_AXIS_MM2S_tlast),  // input wire rd_en
  .dout({axi_dma_0_M_AXIS_MM2S_tdest,axi_dma_0_M_AXIS_MM2S_tid}),       // output wire [9 : 0] dout
  .full(),                // output wire full
  .empty(),              // output wire empty
  .wr_rst_busy(),  // output wire wr_rst_busy
  .rd_rst_busy()  // output wire rd_rst_busy
);
  logic [4:0] MRF_TDEST;
  logic [4:0] MRF_TID;
  logic MRF_Instruction;
  axi_stream_tid_tdest_fifo MRF_stream_fifo (
  .clk(clk),                  // input wire clk
  .srst(!resetn),                // input wire srst
  .din({MRF_TDEST,MRF_TID}),                  // input wire [9 : 0] din
  .wr_en(MRF_Instruction),              // input wire wr_en
  .rd_en(M_AXIS_MM2S_4_tvalid && M_AXIS_MM2S_4_tready && M_AXIS_MM2S_4_tlast),  // input wire rd_en
  .dout({M_AXIS_MM2S_4_tdest,M_AXIS_MM2S_4_tid}),       // output wire [9 : 0] dout
  .full(),                // output wire full
  .empty(),              // output wire empty
  .wr_rst_busy(),  // output wire wr_rst_busy
  .rd_rst_busy()  // output wire rd_rst_busy
);
  logic [4:0] VRF_TDEST;
  logic [4:0] VRF_TID;
  logic VRF_Instruction;
  axi_stream_tid_tdest_fifo VRF_stream_fifo (
  .clk(clk),                  // input wire clk
  .srst(!resetn),                // input wire srst
  .din({VRF_TDEST,VRF_TID}),                  // input wire [9 : 0] din
  .wr_en(VRF_Instruction),              // input wire wr_en
  .rd_en(M_AXIS_MM2S_0_tvalid && M_AXIS_MM2S_0_tready && M_AXIS_MM2S_0_tlast),  // input wire rd_en
  .dout({M_AXIS_MM2S_0_tdest,M_AXIS_MM2S_0_tid}),       // output wire [9 : 0] dout
  .full(),                // output wire full
  .empty(),              // output wire empty
  .wr_rst_busy(),  // output wire wr_rst_busy
  .rd_rst_busy()  // output wire rd_rst_busy
);
   
   (* MARK_DEBUG = "TRUE" *) logic new_inst_valid;
   (* MARK_DEBUG = "TRUE" *) logic new_inst_fetch;
   (* MARK_DEBUG = "TRUE" *) logic [127:0] new_inst_data;
   npu_inst_fifo datamover_inst_fifo (
     .s_aclk            (slow_clk),  
     .m_aclk            (clk),      
     .s_aresetn         (resetn),  
     .s_axis_tvalid     (datamove_inst_valid),  
     .s_axis_tready     (datamove_inst_ready),  
     .s_axis_tdata      ({{(128-$bits(datamove_inst)){1'b0}},datamove_inst}),    
     .m_axis_tvalid     (new_inst_valid),  
     .m_axis_tready     (new_inst_fetch),  
     .m_axis_tdata      (new_inst_data)    
);
   logic new_mrf_inst_valid;
   logic new_mrf_inst_fetch;
   logic mrf_ready_in;
   logic mrf_valid_in;
   logic [127:0] new_mrf_inst_data;
   npu_inst_fifo datamover_mrf_inst_fifo (
     .s_aclk            (clk),   
     .m_aclk            (clk),      
     .s_aresetn         (resetn),  
     .s_axis_tvalid     (mrf_valid_in),  
     .s_axis_tready     (mrf_ready_in),  
     .s_axis_tdata      (new_inst_data),    
     .m_axis_tvalid     (new_mrf_inst_valid),  
     .m_axis_tready     (new_mrf_inst_fetch),  
     .m_axis_tdata      (new_mrf_inst_data)    
);
   logic new_vrf_inst_valid;
   logic new_vrf_inst_fetch;
   logic vrf_ready_in;
   logic vrf_valid_in;
   logic [127:0] new_vrf_inst_data;
   npu_inst_fifo datamover_vrf_inst_fifo (
     .s_aclk            (clk),  
     .m_aclk            (clk),       
     .s_aresetn         (resetn),  
     .s_axis_tvalid     (vrf_valid_in),  
     .s_axis_tready     (vrf_ready_in),  
     .s_axis_tdata      (new_inst_data),    
     .m_axis_tvalid     (new_vrf_inst_valid),  
     .m_axis_tready     (new_vrf_inst_fetch),  
     .m_axis_tdata      (new_vrf_inst_data)    
);
   logic new_op_inst_valid;
   logic new_op_inst_fetch;
   logic op_ready_in;
   logic op_valid_in;
   logic [127:0] new_op_inst_data;
   npu_inst_fifo datamover_op_inst_fifo ( 
     .s_aclk            (clk),   
     .m_aclk            (clk),      
     .s_aresetn         (resetn),  
     .s_axis_tvalid     (op_valid_in),   
     .s_axis_tready     (op_ready_in),  
     .s_axis_tdata      (new_inst_data),  
     .m_axis_tvalid     (new_op_inst_valid),  //op_fifo_empty
     .m_axis_tready     (new_op_inst_fetch),  
     .m_axis_tdata      (new_op_inst_data)    
);
   logic new_misc_inst_valid;
   logic new_misc_inst_fetch;
   logic misc_ready_in;
   logic misc_valid_in;
   logic [127:0] new_misc_inst_data;
   npu_inst_fifo datamover_misc_inst_fifo (
     .s_aclk            (clk),    
     .m_aclk            (clk),     
     .s_aresetn         (resetn),  
     .s_axis_tvalid     (misc_valid_in), 
     .s_axis_tready     (misc_ready_in),  
     .s_axis_tdata      (new_inst_data),   
     .m_axis_tvalid     (new_misc_inst_valid),  
     .m_axis_tready     (new_misc_inst_fetch),  
     .m_axis_tdata      (new_misc_inst_data)    
);

  //FIFO Mux
always_comb begin
     misc_valid_in = 0;
     new_inst_fetch = 0;
     mrf_valid_in = 0;
     vrf_valid_in = 0;
     op_valid_in = 0;
     MISC_Instruction = 0;
     MRF_Instruction = 0; 
     VRF_Instruction = 0; 
	if(!new_inst_data[1:1] || (!new_op_inst_valid && !S_AXIS_S2MM_CMD_OUTPUT_tvalid)) //Hold the instruction here if it waits for outputs
     case(new_inst_data[71:67]) 
          7: begin //output fifo
            new_inst_fetch = op_ready_in;
            op_valid_in = new_inst_valid;
          end

          1: begin //vrf fifo
            new_inst_fetch = vrf_ready_in;
            vrf_valid_in = new_inst_valid;
            VRF_Instruction = new_inst_valid && mrf_ready_in;
            VRF_TDEST = new_inst_data[71:67];
            VRF_TID = new_inst_data[66:62];
          end

          14: begin //mrf col maj
            new_inst_fetch = mrf_ready_in;
            mrf_valid_in = new_inst_valid;
            MRF_Instruction = new_inst_valid && mrf_ready_in;
            MRF_TDEST = new_inst_data[71:67];
            MRF_TID = new_inst_data[66:62];
          end
          
          0: begin //mrf bias
            new_inst_fetch = mrf_ready_in;
            mrf_valid_in = new_inst_valid;
            MRF_Instruction = new_inst_valid && mrf_ready_in;
            MRF_TDEST = new_inst_data[71:67];
            MRF_TID = new_inst_data[66:62];
          end

          15: begin //mrf row maj
            new_inst_fetch = mrf_ready_in;
            mrf_valid_in = new_inst_valid;
            MRF_Instruction = new_inst_valid && mrf_ready_in;
            MRF_TDEST = new_inst_data[71:67];
            MRF_TID = new_inst_data[66:62];
          end
          
          default: begin //all other vectors
            new_inst_fetch = misc_ready_in;
            misc_valid_in = new_inst_valid;
            MISC_Instruction = new_inst_valid && misc_ready_in;
            MISC_TDEST = new_inst_data[71:67];
            MISC_TID = new_inst_data[66:62];
          end

     endcase
end
   
   
   logic misc_cmd_valid;
   logic misc_cmd_ready;
   logic [3:0] misc_cmd_tag;
   assign misc_cmd_tag = 0;
   logic [31:0] misc_cmd_address;
   logic misc_cmd_EOF;
   logic [15:0] misc_cmd_length;
   logic [127:72] extra_bits_misc;
   npu_inst_fifo misc_datamover_inst_fifo (
     .s_aclk            (clk),    
     .m_aclk            (clk),     
     .s_aresetn         (resetn),  
     .s_axis_tvalid     (misc_cmd_valid),  
     .s_axis_tready     (misc_cmd_ready),  
     .s_axis_tdata      ({57'b0,4'b0,misc_cmd_tag,misc_cmd_address,1'b0,misc_cmd_EOF,6'b0,1'b1,7'b0,misc_cmd_length}),    
     .m_axis_tvalid     (S_AXIS_MM2S_CMD_MISC_tvalid),  
     .m_axis_tready     (S_AXIS_MM2S_CMD_MISC_tready),  
     .m_axis_tdata      ({extra_bits_misc,S_AXIS_MM2S_CMD_MISC_tdata})    
);

	//Note: the status data (M_AXIS_MM2S_STS_0_tdata) is available from the DMA but not used here
	logic outstanding;
	always_ff @ (posedge clk) begin
		if(!resetn)
			outstanding <= 0;
		else begin
			if(S_AXIS_MM2S_CMD_MRF_tvalid && S_AXIS_MM2S_CMD_MRF_tready)
				outstanding <= 1;
			if(M_AXIS_MM2S_STS_0_tvalid && outstanding)
				outstanding <= 0;
		end
	end	
   assign M_AXIS_MM2S_STS_0_tready = 1;
   logic mrf_cmd_valid;
   logic mrf_cmd_ready;
   logic [3:0] mrf_cmd_tag;
   assign mrf_cmd_tag = 0;
   logic [31:0] mrf_cmd_address;
   logic mrf_cmd_EOF;
   logic [15:0] mrf_cmd_length;
   logic [127:72] extra_bits_mrf;
   logic data_ready;
   assign S_AXIS_MM2S_CMD_MRF_tvalid = data_ready && !outstanding;
   npu_inst_fifo  mrf_datamover_inst_fifo (
     .s_aclk            (clk),   
     .m_aclk            (clk),      
     .s_aresetn         (resetn),  
     .s_axis_tvalid     (mrf_cmd_valid),  
     .s_axis_tready     (mrf_cmd_ready),  
     .s_axis_tdata      ({57'b0,4'b0,mrf_cmd_tag,mrf_cmd_address,1'b0,mrf_cmd_EOF,6'b0,1'b1,7'b0,mrf_cmd_length}),    
     .m_axis_tvalid     (data_ready),  
     .m_axis_tready     (S_AXIS_MM2S_CMD_MRF_tready && !outstanding),  
     .m_axis_tdata      ({extra_bits_mrf,S_AXIS_MM2S_CMD_MRF_tdata})    
);

   logic row_cmd_valid [3:0];
   logic row_cmd_ready [3:0];
   logic [3:0] row_cmd_tag [3:0];
   logic [31:0] row_cmd_address [3:0];
   logic row_cmd_EOF [3:0];
   logic [15:0] row_cmd_length [3:0];
   logic [127:72] extra_bits_row [3:0];
   logic [71:0] data_bits_row [3:0];
   logic row_maxis_valid [3:0];
   logic row_maxis_ready [3:0];
   
   always_ff @ (posedge clk) begin
        S_AXIS_MM2S_CMD_ROW4_tvalid <= row_maxis_valid[3];
        S_AXIS_MM2S_CMD_ROW3_tvalid <= row_maxis_valid[2];
        S_AXIS_MM2S_CMD_ROW2_tvalid <= row_maxis_valid[1];
        S_AXIS_MM2S_CMD_ROW1_tvalid <= row_maxis_valid[0];
        
        S_AXIS_MM2S_CMD_ROW4_tdata <= data_bits_row[3];
        S_AXIS_MM2S_CMD_ROW3_tdata <= data_bits_row[2];
        S_AXIS_MM2S_CMD_ROW2_tdata <= data_bits_row[1];
        S_AXIS_MM2S_CMD_ROW1_tdata <= data_bits_row[0];
        
        row_cmd_address[0][30:5] <= new_vrf_inst_data[61:36];
        row_cmd_address[0][4:0] <= 0;
        row_cmd_address[0][31] <= 0;
        row_cmd_length [0][15:5] <= new_vrf_inst_data[35:26];
        row_cmd_length [0][4:0] <= 0;
        
        row_cmd_address[1][30:5] <= new_vrf_inst_data[61:36] + new_vrf_inst_data[25:15];
        row_cmd_address[1][4:0] <= 0;
        row_cmd_address[1][31] <= 0;
        row_cmd_length [1][15:5] <= new_vrf_inst_data[35:26];
        row_cmd_length [1][4:0] <= 0;
        
        row_cmd_address[2][30:5] <= new_vrf_inst_data[61:36] + 2*new_vrf_inst_data[25:15];
        row_cmd_address[2][4:0] <= 0;
        row_cmd_address[2][31] <= 0;
        row_cmd_length [2][15:5] <= new_vrf_inst_data[35:26];
        row_cmd_length [2][4:0] <= 0;
        
        row_cmd_address[3][30:5] <= new_vrf_inst_data[61:36] + 3*new_vrf_inst_data[25:15];
        row_cmd_address[3][4:0] <= 0;
        row_cmd_address[3][31] <= 0;
        row_cmd_length [3][15:5] <= new_vrf_inst_data[35:26];
        row_cmd_length [3][4:0] <= 0;
        
        row_cmd_valid[3] <= new_vrf_inst_valid;
        row_cmd_valid[2] <= new_vrf_inst_valid;
        row_cmd_valid[1] <= new_vrf_inst_valid;
        row_cmd_valid[0] <= new_vrf_inst_valid;
        
   end
   
   always_comb begin
        row_maxis_ready[3] = S_AXIS_MM2S_CMD_ROW4_tready;
        row_maxis_ready[2] = S_AXIS_MM2S_CMD_ROW3_tready;
        row_maxis_ready[1] = S_AXIS_MM2S_CMD_ROW2_tready;
        row_maxis_ready[0] = S_AXIS_MM2S_CMD_ROW1_tready;
        
        new_vrf_inst_fetch = row_cmd_ready[3] && row_cmd_ready[2] && row_cmd_ready[1] && row_cmd_ready[0];
   end
   
   
generate
 for(genvar row = 0; row < 4; row++) begin : row_FIFO
    assign row_cmd_EOF[row] = 1;
    assign row_cmd_tag[row] = 0;
   npu_inst_fifo row_FIFO (
     .s_aclk            (clk),     
     .m_aclk            (clk),    
     .s_aresetn         (resetn),  
     .s_axis_tvalid     (row_cmd_valid[row] && new_vrf_inst_fetch), //what if 3 rows are ready? still not valid.
     .s_axis_tready     (row_cmd_ready[row]),  
     .s_axis_tdata      ({57'b0,4'b0,row_cmd_tag[row],row_cmd_address[row],1'b0,row_cmd_EOF[row],6'b0,1'b1,7'b0,row_cmd_length[row]}),     
     .m_axis_tvalid     (row_maxis_valid[row]),  
     .m_axis_tready     (row_maxis_ready[row]),  
     .m_axis_tdata      ({extra_bits_row[row],data_bits_row[row]})    
);
end 
endgenerate

   logic [3:0] output_cmd_tag;
   assign output_cmd_tag = 0;
   logic [31:0] output_cmd_address;
   assign output_cmd_address[30:5] = new_op_inst_data[61:36];
   assign output_cmd_address[4:0] = 0;
   assign output_cmd_address[31] = 0;
   logic output_cmd_EOF;
   assign output_cmd_EOF = 1;
   logic [15:0] output_cmd_length;
   assign output_cmd_length[15:5] = new_op_inst_data[35:26];
   assign output_cmd_length[4:0] = 0;
   logic [127:72] extra_bits_output;
   npu_inst_fifo datamover_output_inst_fifo ( 
     .s_aclk            (clk),     
     .m_aclk            (clk),    
     .s_aresetn         (resetn),  
     .s_axis_tvalid     (new_op_inst_valid),  
     .s_axis_tready     (new_op_inst_fetch),  
     .s_axis_tdata      ({57'b0,4'b0,output_cmd_tag,output_cmd_address,1'b0,output_cmd_EOF,6'b0,1'b1,7'b0,output_cmd_length}),     
     .m_axis_tvalid     (S_AXIS_S2MM_CMD_OUTPUT_tvalid),   //op_fifo2_empty
     .m_axis_tready     (S_AXIS_S2MM_CMD_OUTPUT_tready),  
     .m_axis_tdata      ({extra_bits_output,S_AXIS_S2MM_CMD_OUTPUT_tdata})    
);
   
   
/////////////////////////////////////
// State Machine to process instructions

logic [127:0]     curr_misc_inst; 
logic [127:0]     curr_mrf_inst; 
typedef enum {IDLE,  FETCH_INST, ISSUE_INST} state;
state curr_misc_state, curr_mrf_state, next_misc_state, next_mrf_state;

// Decode signals from current instruction
always_ff @ (posedge clk) begin
     if (!resetn) begin
          curr_misc_state <= IDLE;
          curr_mrf_state <= IDLE;
     end begin
          curr_misc_state <= next_misc_state;
          curr_mrf_state <= next_mrf_state;
     end
end

logic [12:0] mrf_loops;
logic [12:0] misc_loops;
// Next State Decoder
always_comb begin
    next_mrf_state = IDLE;
    next_misc_state = IDLE;
     case (curr_mrf_state)
          IDLE: begin
               if (new_mrf_inst_valid)
                    next_mrf_state = FETCH_INST;
               else
                    next_mrf_state = IDLE;
          end

          FETCH_INST: begin
                next_mrf_state = ISSUE_INST;
          end

          ISSUE_INST: begin
               if ((mrf_loops == curr_mrf_inst[14:2]-1) && mrf_cmd_ready)
                    if (new_mrf_inst_valid)
                         next_mrf_state = FETCH_INST;
                    else
                         next_mrf_state = IDLE;
               else
                    next_mrf_state = ISSUE_INST;
          end
     endcase
          case (curr_misc_state)
          IDLE: begin
               if (new_misc_inst_valid)
                    next_misc_state = FETCH_INST;
               else
                    next_misc_state = IDLE;
          end

          FETCH_INST: begin
                next_misc_state = ISSUE_INST;
          end

          ISSUE_INST: begin
               if ((misc_loops == curr_misc_inst[14:2]-1) && misc_cmd_ready) begin
                    if (new_misc_inst_valid)
                         next_misc_state = FETCH_INST;
                    else
                         next_misc_state = IDLE;
               end
               else
                    next_misc_state = ISSUE_INST;
          end
     endcase
end

logic [31:0] misc_cmd_address_offset;
logic [31:0] mrf_cmd_address_offset;
// Output Decoder
always_comb begin
     new_misc_inst_fetch = 1'b0;
     new_mrf_inst_fetch = 1'b0;
     case(curr_mrf_state)
          IDLE: begin
                mrf_cmd_valid = 0;
          end

          FETCH_INST: begin
               new_mrf_inst_fetch  = 1'b1;
               mrf_cmd_valid = 0;
          end

          ISSUE_INST: begin
               mrf_cmd_address[31:0] = {1'b0,curr_mrf_inst[61:36], 5'b0} + mrf_cmd_address_offset;
               mrf_cmd_EOF = (mrf_loops == curr_mrf_inst[14:2]-1);
               mrf_cmd_length[15:0] = {curr_mrf_inst[35:26], 5'b0};
               mrf_cmd_valid = 1;
          end
     endcase
     case(curr_misc_state)
          IDLE: begin
                misc_cmd_valid = 0;
          end
          
          FETCH_INST: begin
               new_misc_inst_fetch  = 1'b1;
               misc_cmd_valid = 0;
          end

          ISSUE_INST: begin
               misc_cmd_address[31:0] = {1'b0,curr_misc_inst[61:36],5'b0} + misc_cmd_address_offset;
               misc_cmd_EOF = (misc_loops == curr_misc_inst[14:2]-1);
               misc_cmd_length[15:0] = {curr_misc_inst[35:26], 5'b0};
               misc_cmd_valid = 1;
          end
     endcase
end

//Count current inst
always_ff @ (posedge clk) begin
     if (!resetn) begin
          curr_mrf_inst <= 'd0;
          curr_misc_inst <= 'd0;
          mrf_loops <= 0;
          misc_loops <= 0;
          misc_cmd_address_offset <= 0;
          mrf_cmd_address_offset <= 0;
     end else begin
          if (new_mrf_inst_fetch == 1'b1)
               curr_mrf_inst <= new_mrf_inst_data;
          if (new_misc_inst_fetch == 1'b1)
               curr_misc_inst <= new_misc_inst_data;
          if (curr_mrf_state == ISSUE_INST) begin
                if(mrf_cmd_ready) begin
                    mrf_loops <= mrf_loops + 1;
                    mrf_cmd_address_offset <= mrf_cmd_address_offset + {curr_mrf_inst[25:15], 5'b0};
                end
          end
          else begin
                mrf_loops <= 0;
                mrf_cmd_address_offset <= 0;
          end
          if (curr_misc_state == ISSUE_INST) begin
                if(misc_cmd_ready) begin 
                    misc_loops <= misc_loops + 1;  
                    misc_cmd_address_offset <= misc_cmd_address_offset + {curr_misc_inst[25:15], 5'b0};
                end
          end
          else begin
                misc_loops <= 0;
                misc_cmd_address_offset <= 0;
          end
     end
end
endmodule
   
   
   
   