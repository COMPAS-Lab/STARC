//Top module for Tensor Manager. Contains all AXIS_S to RAM WR interfaces, AXIS IXC & one AXIS Master to send MFU2 output 

import main_pkg::*;

module tensor_manager_top
(
     input                                   clk,
     input                                   rstn,

     //AXIS MRF DMA interface from toplevel
     (* MARK_DEBUG = "TRUE" *) input                                   M_AXIS_MM2S_4_tvalid,
     (* MARK_DEBUG = "TRUE" *) input                                   M_AXIS_MM2S_4_tlast,
     input  [$clog2(MAX_TID_PENDING)-1:0]    M_AXIS_MM2S_4_tid,
     input  [$clog2(NUM_AXIS_IC_SLAVES)-1:0] M_AXIS_MM2S_4_tdest,
     input  [M*DATA_WIDTH-1:0]               M_AXIS_MM2S_4_tdata,
     (* MARK_DEBUG = "TRUE" *) output                                  M_AXIS_MM2S_4_tready, 

     //AXIS DMA Master interface from toplevel
     (* MARK_DEBUG = "TRUE" *) input                                   axis_m2s_dma_tvalid,
     (* MARK_DEBUG = "TRUE" *) input                                   axis_m2s_dma_tlast,
     input  [$clog2(MAX_TID_PENDING)-1:0]    axis_m2s_dma_tid,
     input  [$clog2(NUM_AXIS_IC_SLAVES)-1:0] axis_m2s_dma_tdest,
     input  [M*DATA_WIDTH-1:0]               axis_m2s_dma_tdata,
     (* MARK_DEBUG = "TRUE" *) output                                  axis_m2s_dma_tready, 
     
     //AXIS DMA Slave interface to toplevel
     (* MARK_DEBUG = "TRUE" *) output                                  axis_s2m_dma_tvalid,
     (* MARK_DEBUG = "TRUE" *) output                                  axis_s2m_dma_tlast,
     output [$clog2(MAX_TID_PENDING)-1:0]    axis_s2m_dma_tid,
     output [$clog2(NUM_AXIS_IC_SLAVES)-1:0] axis_s2m_dma_tdest,
     output [N*DATA_WIDTH-1:0]               axis_s2m_dma_tdata,
     (* MARK_DEBUG = "TRUE" *) input                                   axis_s2m_dma_tready,
       
     //MFU2 FIFO interface
     input                                   mfu_fifo_valid,
     input [N*DATA_WIDTH-1:0]                mfu_fifo_data,
     output                                  mfu_fifo_ready,

     //SOFTMAX FIFO interface
     input                                   sm_fifo_valid,
     input [N*DATA_WIDTH-1:0]                sm_fifo_data,
     output                                  sm_fifo_ready,
	 
	 //LAYERNORM FIFO interface
     input                                   ln_fifo_valid,
     input [N*DATA_WIDTH-1:0]                ln_fifo_data,
     output                                  ln_fifo_ready,

     //Decoder && TM interface for instruction write
     input                                   sf_tm_inst_valid,
     input  sf_tm_vectWr_config              vWr_inst_packet,
     output                                  tm_dec_inst_ready,

     //Signals to Update Scoreboard
     output xfer_status                      vector_xfer_status [NUM_AXIS_IC_SLAVES-1:0],

     //Signal to MVM to select b/wn weights and bias for MRF xfer
     output  [2:0]                           mvm_mrf_weight_biasn,
     output  [0:0]                           mvm_mrf_MSB,
     
     //Signals to Update Scoreboard
     input [$clog2(MAX_TID_PENDING)-1:0]     M_AXIS_MM2S_0_tid, //route this to scoreboard, account for 4 non-detemrinistic channels.
     input [$clog2(NUM_AXIS_IC_SLAVES)-1:0]  M_AXIS_MM2S_0_tdest,
	 
	 
	 //AXIS DMA Master interface from toplevel for VRF
     (* MARK_DEBUG = "TRUE" *) input                                   M_AXIS_MM2S_0_tvalid,
     (* MARK_DEBUG = "TRUE" *) input                                   M_AXIS_MM2S_0_tlast,
     input  [M*DATA_WIDTH-1:0]               M_AXIS_MM2S_0_tdata,
     (* MARK_DEBUG = "TRUE" *) output                                  M_AXIS_MM2S_0_tready, 
     
     //AXIS DMA Master interface from toplevel for VRF
     (* MARK_DEBUG = "TRUE" *) input                                   M_AXIS_MM2S_1_tvalid,
     (* MARK_DEBUG = "TRUE" *) input                                   M_AXIS_MM2S_1_tlast,
     input  [M*DATA_WIDTH-1:0]               M_AXIS_MM2S_1_tdata,
     (* MARK_DEBUG = "TRUE" *) output                                  M_AXIS_MM2S_1_tready, 
     
     //AXIS DMA Master interface from toplevel for VRF
     (* MARK_DEBUG = "TRUE" *) input                                   M_AXIS_MM2S_2_tvalid,
     (* MARK_DEBUG = "TRUE" *) input                                   M_AXIS_MM2S_2_tlast,
     input  [M*DATA_WIDTH-1:0]               M_AXIS_MM2S_2_tdata,
     (* MARK_DEBUG = "TRUE" *) output                                  M_AXIS_MM2S_2_tready, 
     
     //AXIS DMA Master interface from toplevel for VRF
     (* MARK_DEBUG = "TRUE" *) input                                   M_AXIS_MM2S_3_tvalid,
     (* MARK_DEBUG = "TRUE" *) input                                   M_AXIS_MM2S_3_tlast,
     input  [M*DATA_WIDTH-1:0]               M_AXIS_MM2S_3_tdata,
     (* MARK_DEBUG = "TRUE" *) output                                  M_AXIS_MM2S_3_tready, 

     //Register Files write interface
     output big_ramWr_intf                   mvm_mrf_ramWr,
	 output big_ramWr_intf 				 	 mvm_vrf_ramWr [NUM_ROWS-1 : 0],
	 
     output ramWr_intf                       ext_vrf_ramWr,
     output ramWr_intf                       mfu1_add_vrf_ramWr,
     output ramWr_intf                       mfu1_mult_vrf_ramWr,
     output ramWr_intf                       mfu2_add_vrf_ramWr,
     output ramWr_intf                       mfu2_mult_vrf_ramWr,
     output ramWr_intf                       softmax_vrf_ramWr,
	 output ramWr_intf                       layernorm_vrf_ramWr
);

//------------------------------------------------------------
//Signals and Declarations
//------------------------------------------------------------
big_axi4s s00;
axi4s s01, s02, s03;
logic s00_tready;
logic s01_tready;
logic s02_tready;
logic s03_tready;

big_axi4s big_mstr        [1:0];
axi4s mstr        [NUM_AXIS_IC_SLAVES-1:2];
logic [NUM_AXIS_IC_SLAVES-1:0] mstr_tready ;

axi4s axis_m2s_internal;
logic axis_m2s_internal_tready;

axi4s sm_axis_m2s_internal;
logic sm_axis_m2s_internal_tready;

axi4s ln_axis_m2s_internal;
logic ln_axis_m2s_internal_tready;

logic [NUM_AXIS_IC_SLAVES-2:0] baseAddr_inst_fifo_rdy;
logic axis_m2s_internal_inst_rdy;
logic axis_m2s_sm_internal_inst_rdy;
logic axis_m2s_ln_internal_inst_rdy;

ramWr_intf ramWr_packet [NUM_AXIS_IC_SLAVES-2:2];
logic mstr_7_tlast_del,first_valid;

logic [2:0] mvm_mrf_weight_biasn_int[NUM_AXIS_IC_SLAVES-2:0];
logic mvm_mrf_MSB_int;

big_axi4s input_axis_port [NUM_ROWS-1:0];
logic [NUM_ROWS-1:0] latched_last;
logic [$clog2(MAX_TID_PENDING)-1:0] latched_tid;
logic pulse_last;

//-------------------------------------------------------------
//AXIS_M to convert MFU2 output to AXIS
//-------------------------------------------------------------
fifo_to_axism #(.SRC_ID(2)) axis_m2s_internal_inst 
  (
          .clk                  (clk),
          .rstn                 (rstn),
          .axism_packet         (axis_m2s_internal),
          .axism_tready         (axis_m2s_internal_tready),
          .sf_tm_inst_valid     (sf_tm_inst_valid),
          .vWr_inst_packet      (vWr_inst_packet),
          .inst_fifo_ready      (axis_m2s_internal_inst_rdy),
          .mfu_fifo_valid       (mfu_fifo_valid),
          .mfu_fifo_ready       (mfu_fifo_ready),
          .mfu_fifo_data        (mfu_fifo_data)
  );
  
//-------------------------------------------------------------
//AXIS_M to convert SoftMax output to AXIS
//-------------------------------------------------------------
fifo_to_axism #(.SRC_ID(1)) axis_m2s_internal_inst2 
  (
          .clk                  (clk),
          .rstn                 (rstn),
          .axism_packet         (sm_axis_m2s_internal),
          .axism_tready         (sm_axis_m2s_internal_tready),
          .sf_tm_inst_valid     (sf_tm_inst_valid),
          .vWr_inst_packet      (vWr_inst_packet),
          .inst_fifo_ready      (axis_m2s_sm_internal_inst_rdy),
          .mfu_fifo_valid       (sm_fifo_valid),
          .mfu_fifo_ready       (sm_fifo_ready),
          .mfu_fifo_data        (sm_fifo_data)
  );

//-------------------------------------------------------------
//AXIS_M to convert LayerNorm output to AXIS
//-------------------------------------------------------------
fifo_to_axism #(.SRC_ID(3)) axis_m2s_internal_inst3 
  (
          .clk                  (clk),
          .rstn                 (rstn),
          .axism_packet         (ln_axis_m2s_internal),
          .axism_tready         (ln_axis_m2s_internal_tready),
          .sf_tm_inst_valid     (sf_tm_inst_valid),
          .vWr_inst_packet      (vWr_inst_packet),
          .inst_fifo_ready      (axis_m2s_ln_internal_inst_rdy),
          .mfu_fifo_valid       (ln_fifo_valid),
          .mfu_fifo_ready       (ln_fifo_ready),
          .mfu_fifo_data        (ln_fifo_data)
  );

//-----------------------------------------------------------------------------------
//Create AXIS master to interconnect(ixc) slave packets
// S00 is AXI DMA
// S01 is Internal AXIS from MFU2 FIFO
// S02 is Internal Softmax
// S02 is Internal Layernorm
//-----------------------------------------------------------------------------------

assign big_mstr[0].tvalid = M_AXIS_MM2S_4_tvalid;
assign big_mstr[0].tlast = M_AXIS_MM2S_4_tlast;
assign big_mstr[0].tid = M_AXIS_MM2S_4_tid;
assign big_mstr[0].tdest = M_AXIS_MM2S_4_tdest;
assign big_mstr[0].tdata = M_AXIS_MM2S_4_tdata;
assign M_AXIS_MM2S_4_tready = mstr_tready[0];

assign s00.tid                   = axis_m2s_dma_tid   ;
assign s00.tdest                 = axis_m2s_dma_tdest ;
assign s00.tlast                 = axis_m2s_dma_tlast ;
assign s00.tdata                 = axis_m2s_dma_tdata ;
assign s00.tvalid                = axis_m2s_dma_tvalid;
assign axis_m2s_dma_tready       = s00_tready         ;

assign s01                       = axis_m2s_internal  ;
assign axis_m2s_internal_tready  = s01_tready         ;

assign s02                       = sm_axis_m2s_internal  ;
assign sm_axis_m2s_internal_tready  = s02_tready         ;

assign s03                       = ln_axis_m2s_internal  ;
assign ln_axis_m2s_internal_tready  = s03_tready         ;

//------------------------------------------------------------------------------------
//Generate Instruction Ready Signal
//------------------------------------------------------------------------------------
assign tm_dec_inst_ready = (& baseAddr_inst_fifo_rdy) && axis_m2s_internal_inst_rdy && axis_m2s_sm_internal_inst_rdy && axis_m2s_ln_internal_inst_rdy;

//-------------------------------------------------------------
//AXIS interconnect - 4 slave intf and 10 master intf
//-------------------------------------------------------------
tm_axis_ixc axis_ixc_inst (
  .ACLK                            (clk),                  
  .ARESETN                         (rstn),                 
  .S00_AXIS_ACLK                   (clk),                  
  .S01_AXIS_ACLK                   (clk),   
  .S02_AXIS_ACLK                   (clk),   
  .S03_AXIS_ACLK                   (clk),  
  .S00_AXIS_ARESETN                (rstn),                 
  .S01_AXIS_ARESETN                (rstn),   
  .S02_AXIS_ARESETN                (rstn),  
  .S03_AXIS_ARESETN                (rstn),  
  .S00_AXIS_TVALID                 (s00.tvalid),           
  .S01_AXIS_TVALID                 (s01.tvalid),           
  .S02_AXIS_TVALID                 (s02.tvalid),           
  .S03_AXIS_TVALID                 (s03.tvalid),           
  .S00_AXIS_TREADY                 (s00_tready),           
  .S01_AXIS_TREADY                 (s01_tready),           
  .S02_AXIS_TREADY                 (s02_tready),           
  .S03_AXIS_TREADY                 (s03_tready),           
  .S00_AXIS_TDATA                  (s00.tdata),            
  .S01_AXIS_TDATA                  (s01.tdata),            
  .S02_AXIS_TDATA                  (s02.tdata),            
  .S03_AXIS_TDATA                  (s03.tdata),            
  .S00_AXIS_TLAST                  (s00.tlast),            
  .S01_AXIS_TLAST                  (s01.tlast),            
  .S02_AXIS_TLAST                  (s02.tlast),            
  .S03_AXIS_TLAST                  (s03.tlast),            
  .S00_AXIS_TID                    (s00.tid),              
  .S01_AXIS_TID                    (s01.tid),              
  .S02_AXIS_TID                    (s02.tid),              
  .S03_AXIS_TID                    (s03.tid),              
  .S00_AXIS_TDEST                  (s00.tdest),            
  .S01_AXIS_TDEST                  (s01.tdest),            
  .S02_AXIS_TDEST                  (s02.tdest),            
  .S03_AXIS_TDEST                  (s03.tdest),            
  .M00_AXIS_ACLK                   (clk),                 
  .M01_AXIS_ACLK                   (clk),                 
  .M02_AXIS_ACLK                   (clk),                 
  .M03_AXIS_ACLK                   (clk),                 
  .M04_AXIS_ACLK                   (clk),                 
  .M05_AXIS_ACLK                   (clk),                 
  .M06_AXIS_ACLK                   (clk),                 
  .M07_AXIS_ACLK                   (clk),  
  .M08_AXIS_ACLK                   (clk),   
  .M09_AXIS_ACLK                   (clk),  
  .M00_AXIS_ARESETN                (rstn),                
  .M01_AXIS_ARESETN                (rstn),                
  .M02_AXIS_ARESETN                (rstn),                
  .M03_AXIS_ARESETN                (rstn),                
  .M04_AXIS_ARESETN                (rstn),                
  .M05_AXIS_ARESETN                (rstn),                
  .M06_AXIS_ARESETN                (rstn),                
  .M07_AXIS_ARESETN                (rstn),   
  .M08_AXIS_ARESETN                (rstn),   
  .M09_AXIS_ARESETN                (rstn),   
  .M00_AXIS_TVALID                 (),    //old MRF      
  .M01_AXIS_TVALID                 (),     //old VRF     
  .M02_AXIS_TVALID                 (mstr[2].tvalid),          
  .M03_AXIS_TVALID                 (mstr[3].tvalid),          
  .M04_AXIS_TVALID                 (mstr[4].tvalid),          
  .M05_AXIS_TVALID                 (mstr[5].tvalid),          
  .M06_AXIS_TVALID                 (mstr[6].tvalid),          
  .M07_AXIS_TVALID                 (mstr[7].tvalid),         
  .M08_AXIS_TVALID                 (mstr[8].tvalid),    
  .M09_AXIS_TVALID                 (mstr[9].tvalid),    
  .M00_AXIS_TREADY                 (0),   //old MRF        
  .M01_AXIS_TREADY                 (0),   //old VRF        
  .M02_AXIS_TREADY                 (mstr_tready[2]),          
  .M03_AXIS_TREADY                 (mstr_tready[3]),          
  .M04_AXIS_TREADY                 (mstr_tready[4]),          
  .M05_AXIS_TREADY                 (mstr_tready[5]),          
  .M06_AXIS_TREADY                 (mstr_tready[6]),          
  .M07_AXIS_TREADY                 (mstr_tready[7]),   
  .M08_AXIS_TREADY                 (mstr_tready[8]),  
  .M09_AXIS_TREADY                 (mstr_tready[9]),  
  .M00_AXIS_TDATA                  (),    //old MRF            
  .M01_AXIS_TDATA                  (),  //old VRM         
  .M02_AXIS_TDATA                  (mstr[2].tdata),           
  .M03_AXIS_TDATA                  (mstr[3].tdata),           
  .M04_AXIS_TDATA                  (mstr[4].tdata),           
  .M05_AXIS_TDATA                  (mstr[5].tdata),           
  .M06_AXIS_TDATA                  (mstr[6].tdata),           
  .M07_AXIS_TDATA                  (mstr[7].tdata),      
  .M08_AXIS_TDATA                  (mstr[8].tdata),   
  .M09_AXIS_TDATA                  (mstr[9].tdata),   
  .M00_AXIS_TLAST                  (),    //old MRF             
  .M01_AXIS_TLAST                  (),    //old VRF 
  .M02_AXIS_TLAST                  (mstr[2].tlast),           
  .M03_AXIS_TLAST                  (mstr[3].tlast),           
  .M04_AXIS_TLAST                  (mstr[4].tlast),           
  .M05_AXIS_TLAST                  (mstr[5].tlast),           
  .M06_AXIS_TLAST                  (mstr[6].tlast),           
  .M07_AXIS_TLAST                  (mstr[7].tlast),     
  .M08_AXIS_TLAST                  (mstr[8].tlast),   
  .M09_AXIS_TLAST                  (mstr[9].tlast),   
  .M00_AXIS_TID                    (),    //old MRF             
  .M01_AXIS_TID                    (),     //old VRF         
  .M02_AXIS_TID                    (mstr[2].tid),             
  .M03_AXIS_TID                    (mstr[3].tid),             
  .M04_AXIS_TID                    (mstr[4].tid),             
  .M05_AXIS_TID                    (mstr[5].tid),             
  .M06_AXIS_TID                    (mstr[6].tid),             
  .M07_AXIS_TID                    (mstr[7].tid),      
  .M08_AXIS_TID                    (mstr[8].tid),    
  .M09_AXIS_TID                    (mstr[9].tid), 
  .M00_AXIS_TDEST                  (),    //old MRF            
  .M01_AXIS_TDEST                  (),     //old VRF       
  .M02_AXIS_TDEST                  (mstr[2].tdest),           
  .M03_AXIS_TDEST                  (mstr[3].tdest),           
  .M04_AXIS_TDEST                  (mstr[4].tdest),           
  .M05_AXIS_TDEST                  (mstr[5].tdest),           
  .M06_AXIS_TDEST                  (mstr[6].tdest),           
  .M07_AXIS_TDEST                  (mstr[7].tdest),    
  .M08_AXIS_TDEST                  (mstr[8].tdest),   
  .M09_AXIS_TDEST                  (mstr[9].tdest),   
  .S00_DECODE_ERR                  (), 
  .S01_DECODE_ERR                  (), 
  .S02_DECODE_ERR                  (),
  .S03_DECODE_ERR                  (),
  .M04_SPARSE_TKEEP_REMOVED        (), 
  .M05_SPARSE_TKEEP_REMOVED        (), 
  .M06_SPARSE_TKEEP_REMOVED        (), 
  .M07_SPARSE_TKEEP_REMOVED        (),
  .M08_SPARSE_TKEEP_REMOVED        (),    
  .M09_SPARSE_TKEEP_REMOVED        ()    
);

//-------------------------------------------------------------
//BIG AXIS_S to BIG RAM WR interfaces
//-------------------------------------------------------------


big_axis_to_ramwr #(.DEST_ID(0)) axis_to_ramwr_inst
(
          .clk                     (clk),
          .rstn                    (rstn),
          .axis_m2s                (big_mstr[0]),
          .axis_s2m_tready         (mstr_tready[0]),
          .ramWr_out               (mvm_mrf_ramWr),
          .sf_tm_inst_valid        (sf_tm_inst_valid),
          .vWr_inst_packet         (vWr_inst_packet),
          .mvm_mrf_weight_biasn    (mvm_mrf_weight_biasn_int[0]),
          .mvm_mrf_MSB             (mvm_mrf_MSB_int),
          .baseAddr_fifo_s_ready   (baseAddr_inst_fifo_rdy[0]),
          .xfer_done_status        (vector_xfer_status[0]) 
);

//-------------------------------------------------------------
//AXIS_S to RAM WR interfaces (VRF for MVM)
//-------------------------------------------------------------
assign input_axis_port[0].tid                   = 0;
assign input_axis_port[0].tdest                 = 0;
assign input_axis_port[0].tlast                 = M_AXIS_MM2S_0_tlast;
assign input_axis_port[0].tdata                 = M_AXIS_MM2S_0_tdata;
assign input_axis_port[0].tvalid                = M_AXIS_MM2S_0_tvalid;

assign input_axis_port[1].tid                   = 0;
assign input_axis_port[1].tdest                 = 0;
assign input_axis_port[1].tlast                 = M_AXIS_MM2S_1_tlast;
assign input_axis_port[1].tdata                 = M_AXIS_MM2S_1_tdata; 
assign input_axis_port[1].tvalid                = M_AXIS_MM2S_1_tvalid;

assign input_axis_port[2].tid                   = 0;
assign input_axis_port[2].tdest                 = 0;
assign input_axis_port[2].tlast                 = M_AXIS_MM2S_2_tlast;
assign input_axis_port[2].tdata                 = M_AXIS_MM2S_2_tdata;
assign input_axis_port[2].tvalid                = M_AXIS_MM2S_2_tvalid;

assign input_axis_port[3].tid                   = 0;
assign input_axis_port[3].tdest                 = 0;
assign input_axis_port[3].tlast                 = M_AXIS_MM2S_3_tlast;
assign input_axis_port[3].tdata                 = M_AXIS_MM2S_3_tdata;
assign input_axis_port[3].tvalid                = M_AXIS_MM2S_3_tvalid;

always_ff@(posedge clk) begin //could 2 TIDs be going at once?
     if(!rstn) begin
          latched_tid <= 0;
          pulse_last <= 1'b0;
          latched_last <= 4'b0000;
     end 
     else begin
          pulse_last <= 1'b0;
          latched_last[0] <= (M_AXIS_MM2S_0_tlast && M_AXIS_MM2S_0_tvalid) | latched_last[0];
          latched_last[1] <= (M_AXIS_MM2S_1_tlast && M_AXIS_MM2S_1_tvalid) | latched_last[1];
          latched_last[2] <= (M_AXIS_MM2S_2_tlast && M_AXIS_MM2S_2_tvalid) | latched_last[2];
          latched_last[3] <= (M_AXIS_MM2S_3_tlast && M_AXIS_MM2S_3_tvalid) | latched_last[3];
          if ((M_AXIS_MM2S_0_tlast && M_AXIS_MM2S_0_tvalid) == 1'b1) begin
                latched_tid <= M_AXIS_MM2S_0_tid;
          end
          if (latched_last == 4'b1111) begin
                latched_last <= 4'b0000;
                pulse_last <= 1'b1;
          end
     end
end
assign vector_xfer_status[1] = '{latched_tid, pulse_last};

vrf_axis_to_ramwr #(.DEST_ID(1)) axis_to_ramwr_vrf0
(
		  .clk                     (clk),
          .rstn                    (rstn),
          .axis_m2s                (input_axis_port[0]),
          .axis_s2m_tready         (M_AXIS_MM2S_0_tready),
          .ramWr_out               (mvm_vrf_ramWr[0]),
          .sf_tm_inst_valid        (sf_tm_inst_valid),
          .vWr_inst_packet         (vWr_inst_packet),
          .mvm_mrf_weight_biasn    (),
          .baseAddr_fifo_s_ready   (baseAddr_inst_fifo_rdy[1]),
          .all_rows_done           (pulse_last) 
);

vrf_axis_to_ramwr #(.DEST_ID(1)) axis_to_ramwr_vrf1
(
		  .clk                     (clk),
          .rstn                    (rstn),
          .axis_m2s                (input_axis_port[1]),
          .axis_s2m_tready         (M_AXIS_MM2S_1_tready),
          .ramWr_out               (mvm_vrf_ramWr[1]),
          .sf_tm_inst_valid        (sf_tm_inst_valid),
          .vWr_inst_packet         (vWr_inst_packet),
          .mvm_mrf_weight_biasn    (),
          .baseAddr_fifo_s_ready   (),
          .all_rows_done           (pulse_last)  
);

vrf_axis_to_ramwr #(.DEST_ID(1)) axis_to_ramwr_vrf2
(
		  .clk                     (clk),
          .rstn                    (rstn),
          .axis_m2s                (input_axis_port[2]),
          .axis_s2m_tready         (M_AXIS_MM2S_2_tready),
          .ramWr_out               (mvm_vrf_ramWr[2]),
          .sf_tm_inst_valid        (sf_tm_inst_valid),
          .vWr_inst_packet         (vWr_inst_packet),
          .mvm_mrf_weight_biasn    (),
          .baseAddr_fifo_s_ready   (),
          .all_rows_done           (pulse_last) 
);

vrf_axis_to_ramwr #(.DEST_ID(1)) axis_to_ramwr_vrf3
(	  
		  .clk                     (clk),
          .rstn                    (rstn),
          .axis_m2s                (input_axis_port[3]),
          .axis_s2m_tready         (M_AXIS_MM2S_3_tready),
          .ramWr_out               (mvm_vrf_ramWr[3]),
          .sf_tm_inst_valid        (sf_tm_inst_valid),
          .vWr_inst_packet         (vWr_inst_packet),
          .mvm_mrf_weight_biasn    (),
          .baseAddr_fifo_s_ready   (),
          .all_rows_done           (pulse_last)  
);

//-------------------------------------------------------------
//AXIS_S to RAM WR interfaces
//-------------------------------------------------------------

generate
 for(genvar i = 2; i < 7; i++) begin : axis_s_ramWr
      axis_to_ramwr #(.DEST_ID(i)) axis_to_ramwr_inst

      (
                .clk                     (clk),
                .rstn                    (rstn),
                .axis_m2s                (mstr[i]),
                .axis_s2m_tready         (mstr_tready[i]),
                .ramWr_out               (ramWr_packet[i]),
                .sf_tm_inst_valid        (sf_tm_inst_valid),
                .vWr_inst_packet         (vWr_inst_packet),
                .mvm_mrf_weight_biasn    (mvm_mrf_weight_biasn_int[i]),
                .baseAddr_fifo_s_ready   (baseAddr_inst_fifo_rdy[i]),
                .xfer_done_status        (vector_xfer_status[i]) 
      );
 end
endgenerate

axis_to_ramwr #(.DEST_ID(8)) axis_to_ramwr_inst2 //Softmax was added later, so we need to skip 7 (DMA)

(
          .clk                     (clk),
          .rstn                    (rstn),
          .axis_m2s                (mstr[8]),
          .axis_s2m_tready         (mstr_tready[8]),
          .ramWr_out               (ramWr_packet[7]),
          .sf_tm_inst_valid        (sf_tm_inst_valid),
          .vWr_inst_packet         (vWr_inst_packet),
          .mvm_mrf_weight_biasn    (mvm_mrf_weight_biasn_int[7]),
          .baseAddr_fifo_s_ready   (baseAddr_inst_fifo_rdy[7]),
          .xfer_done_status        (vector_xfer_status[8]) 
);

axis_to_ramwr #(.DEST_ID(9)) axis_to_ramwr_inst3 //LayerNorm was added later, so we need to skip 7 (DMA)

(
          .clk                     (clk),
          .rstn                    (rstn),
          .axis_m2s                (mstr[9]),
          .axis_s2m_tready         (mstr_tready[9]),
          .ramWr_out               (ramWr_packet[8]),
          .sf_tm_inst_valid        (sf_tm_inst_valid),
          .vWr_inst_packet         (vWr_inst_packet),
          .mvm_mrf_weight_biasn    (mvm_mrf_weight_biasn_int[8]),
          .baseAddr_fifo_s_ready   (baseAddr_inst_fifo_rdy[8]),
          .xfer_done_status        (vector_xfer_status[9]) 
);

assign mvm_mrf_weight_biasn = mvm_mrf_weight_biasn_int[0];
assign mvm_mrf_MSB = mvm_mrf_MSB_int;

assign ext_vrf_ramWr         =  ramWr_packet[2];
assign mfu1_add_vrf_ramWr    =  ramWr_packet[3];
assign mfu1_mult_vrf_ramWr   =  ramWr_packet[4];
assign mfu2_add_vrf_ramWr    =  ramWr_packet[5];
assign mfu2_mult_vrf_ramWr   =  ramWr_packet[6];
assign softmax_vrf_ramWr     =  ramWr_packet[7];
assign layernorm_vrf_ramWr     =  ramWr_packet[8];

assign axis_s2m_dma_tvalid   =  mstr[7].tvalid;
assign axis_s2m_dma_tlast    =  mstr[7].tlast;
assign axis_s2m_dma_tid      =  mstr[7].tid;
assign axis_s2m_dma_tdest    =  mstr[7].tdest;
assign axis_s2m_dma_tdata    =  mstr[7].tdata;
assign mstr_tready[7]        =  axis_s2m_dma_tready;

always_ff @(posedge clk) begin   //needed to be added as from IXC TLAST is not cleared until next transactions, and a pulse is required for scoreboard
 if(!rstn) begin
   mstr_7_tlast_del <= 1'b0;
   first_valid <= 1'b1;
 end  
 else begin
   if(mstr[7].tvalid && first_valid) begin //required to mitigate X coming during during first valid and xfer size of 1
      mstr_7_tlast_del <= mstr[7].tlast;
      first_valid      <= 1'b0;
   end
   else if (!first_valid) 
      mstr_7_tlast_del <= mstr[7].tlast;
 end
end

assign vector_xfer_status[7] = '{mstr[7].tid, (mstr[7].tlast && ~mstr_7_tlast_del)};
endmodule


