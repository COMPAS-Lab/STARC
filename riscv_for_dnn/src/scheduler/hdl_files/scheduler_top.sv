//Top module for scheduler logic

import main_pkg::*;

module scheduler_top
(
     input                                   clk,
	 input                                   csr_clk,
     input                                   rstn,

     //Instruction FIFO write interface
     (* MARK_DEBUG = "TRUE" *) input                                   npu_inst_fifo_wr_valid,
     (* MARK_DEBUG = "TRUE" *) input [INST_SIZE-1:0]                   npu_inst_fifo_wr_data,
     (* MARK_DEBUG = "TRUE" *) output                                  npu_inst_fifo_wr_ready,

     //Configuration packets to all sub unit
     output sf_tm_vectWr_config              sf_tm_vectWr_config_packet,
     output logic                            sf_tm_vectWr_config_valid,

     output sf_mfu_config                    sf_mfu1_config_packet,
     output logic                            sf_mfu1_config_valid,

     output sf_mfu_config                    sf_mfu2_config_packet,
     output logic                            sf_mfu2_config_valid,

     output sf_extVrf_config                 sf_extVrf_config_packet,
     output logic                            sf_extVrf_config_valid,

     output sf_mvm_config                    sf_mvm_config_packet,
     output logic                            sf_mvm_config_valid,
     
     output sf_softmax_config                sf_sm_config_packet,
     output logic                            sf_sm_config_valid,
	 
	 output sf_softmax_config                sf_ln_config_packet,
     output logic                            sf_ln_config_valid,

     //Feedback from different execution unit to detect structural hazard
     input                                   tm_vectWr_config_ready,
     input                                   mfu1_config_ready,
     input                                   mfu2_config_ready,
     input                                   extVrf_config_ready,
     input                                   mvm_config_ready,
     input                                   sm_config_ready,
	 input                                   ln_config_ready,

     //Status from Tensor Manager to track pending transactions
     input xfer_status                       vector_xfer_status [NUM_AXIS_IC_SLAVES-1:0],
     
     //Status from Execution Units to hold off any new vector writes
     input exec_status                       mvm_exec_status,
     input exec_status                       mfu1_exec_status,
     input exec_status                       mfu2_exec_status,
     input exec_status                       extVrf_exec_status,
     input exec_status                       softmax_exec_status,
	 input exec_status                       layernorm_exec_status,

     //CSR write interface
     input [$clog2(NUM_CSR_REGS)-1:0]        csr_addr,
     input                                   csr_en,
     input                                   csr_ren,
     output [CSR_DATA_WIDTH-1:0]             csr_rdata,
     
     //Output to MVM for matrix config
     output scr_mvm_config                   mvm_params
     
);

//-----------------------------------------------------------------------
// Signals and Declarations
//-----------------------------------------------------------------------
(* MARK_DEBUG = "TRUE" *) logic                               npu_inst_fifo_rd_valid;
(* MARK_DEBUG = "TRUE" *) logic [INST_SIZE-1:0]               npu_inst_fifo_rd_data;
(* MARK_DEBUG = "TRUE" *) logic                               npu_inst_fifo_rd_ready;
logic [INST_SIZE-1:0]               curr_inst;

logic [OPCODE_SIZE-1:0]             dec2sb_opcode;
logic [$clog2(MAX_TID_PENDING)-1:0] dec2sb_tid1;     
logic [$clog2(MAX_TID_PENDING)-1:0] dec2sb_tid2;
logic [$clog2(MAX_TID_PENDING)-1:0] dec2sb_tid3;
logic                               dec2sb_set_pend_exec_tid1;
logic                               dec2sb_set_pend_exec_tid2;
logic                               dec2sb_set_pend_exec_tid3;

logic                               decoder_halt;
logic                               dispatch_halt;
decoded_inst                        decstage_inp;                  
decoded_inst                        decoder_stage;                  
sb_entry                            sb2dec_chk_tid1_data;
sb_entry                            sb2dec_chk_tid2_data;
sb_entry                            sb2dec_chk_tid3_data;
logic [NUM_SCOREBOARD_ENTRIES-1:1]	SB_flags;
logic [NUM_SCOREBOARD_ENTRIES-1:1]	SB_xfer_flags;
logic                               sb_full;
logic                               sb_empty_n;
logic [$clog2(MAX_TID_PENDING)-1:0] dec2sb_chk_tid1;
logic [$clog2(MAX_TID_PENDING)-1:0] dec2sb_chk_tid2;
logic [$clog2(MAX_TID_PENDING)-1:0] dec2sb_chk_tid3;


sf_tm_vectWr_config                 vectWr_config_packet;
sf_mfu_config                       mfu1_config_packet;
sf_mfu_config                       mfu2_config_packet;
sf_extVrf_config                    extVrf_config_packet;
sf_mvm_config                       mvm_config_packet;
sf_softmax_config                   sm_config_packet;
sf_softmax_config                   ln_config_packet;
logic                               vectWr_config_valid;
logic                               mfu1_config_valid;
logic                               mfu2_config_valid;
logic                               extVrf_config_valid;
logic                               mvm_config_valid;
logic                               sm_config_valid;
logic                               ln_config_valid;
logic                               vrf_vectWr_config_valid; 

//-----------------------------------------------------------------------
// NPU Instruction FIFO
//-----------------------------------------------------------------------
npu_inst_fifo i_npu_inst_fifo (
       .s_aclk            (csr_clk),      
       .s_aresetn         (rstn),  
       .s_axis_tvalid     (npu_inst_fifo_wr_valid),  
       .s_axis_tready     (npu_inst_fifo_wr_ready),  
       .s_axis_tdata      (npu_inst_fifo_wr_data),  
       .m_aclk            (clk),   
       .m_axis_tvalid     (npu_inst_fifo_rd_valid),  
       .m_axis_tready     (npu_inst_fifo_rd_ready),  
       .m_axis_tdata      (npu_inst_fifo_rd_data)    
    );

assign npu_inst_fifo_rd_ready = rstn && ~decoder_halt && ~dispatch_halt;    

//-----------------------------------------------------------------------
// FETCH
//-----------------------------------------------------------------------
always_ff @(posedge clk) begin
     if(!rstn || (!npu_inst_fifo_rd_valid && npu_inst_fifo_rd_ready))
          curr_inst <= 64'h3f;  //NOP
     else if(npu_inst_fifo_rd_valid && npu_inst_fifo_rd_ready)
          curr_inst <= npu_inst_fifo_rd_data;
     
end

//-----------------------------------------------------------------------
// DECODE
//-----------------------------------------------------------------------

//Decoding Module
decoder i_decoder (.*);

//Decoder stage
always_ff@(posedge clk) begin
     if(!rstn) begin
          decoder_stage <= 'd0;
     end
     else if (!dispatch_halt) begin
          decoder_stage <= decstage_inp;
     end
end

//Unpacking Signals for ScoreBoard entry addition/update
assign dec2sb_opcode             = decstage_inp.opcode ;
assign dec2sb_tid1               = decstage_inp.tid_field1; //for V_WR: tid value for new entry, for Exec Instructions: tid value to update pending execs
assign dec2sb_tid2               = decstage_inp.tid_field2; //for exec Instructions: tid value to update pending execs
assign dec2sb_tid3               = decstage_inp.tid_field3; //for exec Instructions: tid value to update pending execs
assign dec2sb_set_pend_exec_tid1 = (decstage_inp.sb_pend_exec_ctrl1 == PEND_EXEC_SET) ? 1'b1 : 1'b0;
assign dec2sb_set_pend_exec_tid2 = 1'b0;
assign dec2sb_set_pend_exec_tid3 = 1'b0;

//-----------------------------------------------------------------------
// SCORE BOARD
//-----------------------------------------------------------------------
scoreboard i_scoreboard (
     .resetn                 (rstn),
     .vector_exec_status     ({layernorm_exec_status, softmax_exec_status, mvm_exec_status, mfu1_exec_status, mfu2_exec_status, extVrf_exec_status}),
     .*
);

//-----------------------------------------------------------------------
// SCALAR FETCH + DISPATCH
//-----------------------------------------------------------------------

//Module
regfetch_dispatch i_regfetch_dispatch (.*);

//Stage
always_ff @(posedge clk) begin
     if(!rstn) begin
          sf_tm_vectWr_config_packet <= '{default : 0};
          sf_tm_vectWr_config_valid  <= 1'b0;        
          sf_mfu1_config_packet      <= '{default : 0};
          sf_mfu1_config_valid       <= 1'b0;
          sf_mfu2_config_packet      <= '{default : 0};
          sf_mfu2_config_valid       <= 1'b0;
          sf_extVrf_config_packet    <= '{default : 0};
          sf_extVrf_config_valid     <= 1'b0;
          sf_mvm_config_packet       <= '{default : 0};
          sf_mvm_config_valid        <= 1'b0;
          sf_sm_config_packet        <= '{default : 0};
          sf_sm_config_valid         <= 1'b0;
		  sf_ln_config_packet        <= '{default : 0};
          sf_ln_config_valid         <= 1'b0;
     end
     else if(!dispatch_halt) begin
          sf_tm_vectWr_config_packet <= vectWr_config_packet;
          sf_tm_vectWr_config_valid  <= vectWr_config_valid; 
          sf_mfu1_config_packet      <= mfu1_config_packet;     
          sf_mfu1_config_valid       <= mfu1_config_valid;      
          sf_mfu2_config_packet      <= mfu2_config_packet;     
          sf_mfu2_config_valid       <= mfu2_config_valid;      
          sf_extVrf_config_packet    <= extVrf_config_packet;   
          sf_extVrf_config_valid     <= extVrf_config_valid;    
          sf_mvm_config_packet       <= mvm_config_packet;      
          sf_mvm_config_valid        <= mvm_config_valid;      
          sf_sm_config_packet        <= sm_config_packet;
          sf_sm_config_valid         <= sm_config_valid;   
          sf_ln_config_packet        <= ln_config_packet;
          sf_ln_config_valid         <= ln_config_valid; 		  
     end
end

//-----------------------------------------------------------------------
// Structural Hazard Check (all are mutually exclusive conditions)
//-----------------------------------------------------------------------
always_comb begin
     if(sf_tm_vectWr_config_valid && !tm_vectWr_config_ready)
          dispatch_halt = 1'b1;
     else if (sf_extVrf_config_valid && !extVrf_config_ready)
          dispatch_halt = 1'b1;
     else if (sf_mfu1_config_valid && !mfu1_config_ready)
          dispatch_halt = 1'b1;
     else if (sf_mfu2_config_valid && !mfu2_config_ready)
          dispatch_halt = 1'b1;
     else if (sf_mvm_config_valid && !mvm_config_ready)
          dispatch_halt = 1'b1;
     else if (sf_sm_config_valid && !sm_config_ready)
          dispatch_halt = 1'b1;
	 else if (sf_ln_config_valid && !ln_config_ready)
          dispatch_halt = 1'b1;
     else
          dispatch_halt = 1'b0;
end

endmodule
