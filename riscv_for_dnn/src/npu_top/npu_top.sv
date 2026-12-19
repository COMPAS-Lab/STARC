/////////////////////////////////////////////////
// Module: npu_top
// Description: Top level module for the NPU
/////////////////////////////////////////////////

import main_pkg::*;

module npu_top (
     input     clk,
	 input     csr_clk,
     input     resetn,

     input [INST_SIZE -1:0]                   npu_inst,
     input                                    npu_inst_valid,
     output                                   npu_inst_ready,

     input [M*DATA_WIDTH -1:0]                dma2npu_axis_tdata,
     input                                    dma2npu_axis_tvalid,
     input                                    dma2npu_axis_tlast,
     input [$clog2(MAX_TID_PENDING)-1:0]      dma2npu_axis_tid,
     input [$clog2(NUM_AXIS_IC_SLAVES)-1:0]   dma2npu_axis_tdest,
     output                                   dma2npu_axis_tready,

     output [N*DATA_WIDTH -1:0]               npu2dma_axis_tdata,
     output                                   npu2dma_axis_tvalid,
     output                                   npu2dma_axis_tlast,
     output [$clog2(MAX_TID_PENDING)-1:0]     npu2dma_axis_tid,
     output [$clog2(NUM_AXIS_IC_SLAVES)-1:0]  npu2dma_axis_tdest,
     input                                    npu2dma_axis_tready,
     
     input                                   M_AXIS_MM2S_0_tvalid,
     input                                   M_AXIS_MM2S_0_tlast,
     input [$clog2(MAX_TID_PENDING)-1:0]     M_AXIS_MM2S_0_tid, //route this to scoreboard, account for 4 non-detemrinistic channels.
     input [$clog2(NUM_AXIS_IC_SLAVES)-1:0]  M_AXIS_MM2S_0_tdest,
     input  [M*DATA_WIDTH-1:0]               M_AXIS_MM2S_0_tdata,
     output                                  M_AXIS_MM2S_0_tready, 
     
     input                                   M_AXIS_MM2S_1_tvalid,
     input                                   M_AXIS_MM2S_1_tlast,
     input  [M*DATA_WIDTH-1:0]               M_AXIS_MM2S_1_tdata,
     output                                  M_AXIS_MM2S_1_tready, 
     
     input                                   M_AXIS_MM2S_2_tvalid,
     input                                   M_AXIS_MM2S_2_tlast,
     input  [M*DATA_WIDTH-1:0]               M_AXIS_MM2S_2_tdata,
     output                                  M_AXIS_MM2S_2_tready, 

     input                                   M_AXIS_MM2S_3_tvalid,
     input                                   M_AXIS_MM2S_3_tlast,
     input  [M*DATA_WIDTH-1:0]               M_AXIS_MM2S_3_tdata,
     output                                  M_AXIS_MM2S_3_tready, 
     
     input                                   M_AXIS_MM2S_4_tvalid,
     input                                   M_AXIS_MM2S_4_tlast,
     input  [$clog2(MAX_TID_PENDING)-1:0]    M_AXIS_MM2S_4_tid, //check that this routes to scoreboard
     input  [$clog2(NUM_AXIS_IC_SLAVES)-1:0] M_AXIS_MM2S_4_tdest, //this isn't getting routed, how is tdest handled for DPU?
     input  [M*DATA_WIDTH-1:0]               M_AXIS_MM2S_4_tdata,
     output                                  M_AXIS_MM2S_4_tready, 
     

     input [$clog2(NUM_CSR_REGS)-1:0]   csr_addr,
     input                        csr_en,
     input                        csr_ren,
     output [CSR_DATA_WIDTH-1:0]  csr_rdata
);

// RAM write interfaces from tensor managers to different register files
big_ramWr_intf     mvm_mrf_ramWr;
big_ramWr_intf     mvm_vrf_ramWr [NUM_ROWS-1: 0];
ramWr_intf     ext_vrf_ramWr;
ramWr_intf     mfu1_add_vrf_ramWr;
ramWr_intf     mfu1_mult_vrf_ramWr;
ramWr_intf     mfu2_add_vrf_ramWr;
ramWr_intf     mfu2_mult_vrf_ramWr;
ramWr_intf     softmax_vrf_ramWr;
ramWr_intf     layernorm_vrf_ramWr;

// Data interface from MVM
logic [N*DATA_WIDTH-1:0]  mvm_ofifo_data;
logic                     mvm_ofifo_valid;
logic                     mvm_ofifo_ready;

// Data interface from external VRF
logic [N*DATA_WIDTH-1:0]  ext_vrf_ofifo_data;
logic                     ext_vrf_ofifo_valid;
logic                     ext_vrf_ofifo_ready;

// Data interface to MFU1
logic [N*DATA_WIDTH-1:0]  mfu1_ififo_data;
logic                     mfu1_ififo_valid;
logic                     mfu1_ififo_ready;

// Data interface from MFU1
logic [N*DATA_WIDTH-1:0]  mfu1_ofifo_data;
logic                     mfu1_ofifo_valid;
logic                     mfu1_ofifo_ready;

// Data interface from MFU2
logic [N*DATA_WIDTH-1:0]  mfu2_ofifo_data;
logic                     mfu2_ofifo_valid;
logic                     mfu2_ofifo_ready;

// Data interface from Softmax
logic [N*DATA_WIDTH-1:0]  softmax_ofifo_data;
logic                     softmax_ofifo_valid;
logic                     softmax_ofifo_ready;

// Data interface from Layernorm
logic [N*DATA_WIDTH-1:0]  layernorm_ofifo_data;
logic                     layernorm_ofifo_valid;
logic                     layernorm_ofifo_ready;

// Intruction interface to MFU1
sf_mfu_config            mfu1_config_packet;
logic                    sf_mfu1_inst_valid;
logic                    mfu1_dec_inst_ready;

// Intruction interface to MFU2
sf_mfu_config            mfu2_config_packet;
logic                    sf_mfu2_inst_valid;
logic                    mfu2_dec_inst_ready;

// Intruction interface to external VRF
sf_extVrf_config         sf_extVrf_config_packet;
logic                    sf_extVrf_inst_valid;
logic                    extVrf_dec_inst_ready;

// Intruction interface to TM
sf_tm_vectWr_config      vWr_inst_packet;
logic                    sf_tm_inst_valid;
logic                    tm_dec_inst_ready;

// Intruction interface to SM
sf_softmax_config        sm_config_packet;
logic                    sf_sm_inst_valid;
logic                    sm_dec_inst_ready;

// Intruction interface to LN
sf_softmax_config        ln_config_packet;
logic                    sf_ln_inst_valid;
logic                    ln_dec_inst_ready;

// Intruction interface to MVM
sf_mvm_config            mvm_config_packet;
logic                    sf_mvm_inst_valid;
logic                    mvm_dec_inst_ready;
scr_mvm_config           mvm_params;
logic [2:0]              mvm_mrf_weight_biasn;
logic [0:0]              mvm_mrf_MSB;

xfer_status              vector_xfer_status[NUM_AXIS_IC_SLAVES-1:0];


//Exec Status
exec_status              mvm_exec_status;
exec_status              mfu1_exec_status;
exec_status              mfu2_exec_status;
exec_status              extVrf_exec_status;
exec_status              softmax_exec_status;
exec_status              layernorm_exec_status;

logic                    mfu1_src_sel;

// Scheduler_top unit
scheduler_top i_scheduler_top (
     .rstn                        (resetn),

     .npu_inst_fifo_wr_valid      (npu_inst_valid),
     .npu_inst_fifo_wr_data       (npu_inst),
     .npu_inst_fifo_wr_ready      (npu_inst_ready),

     .sf_tm_vectWr_config_packet  (vWr_inst_packet),
     .sf_tm_vectWr_config_valid   (sf_tm_inst_valid),
     .tm_vectWr_config_ready      (tm_dec_inst_ready),

     .sf_mfu1_config_packet       (mfu1_config_packet),
     .sf_mfu1_config_valid        (sf_mfu1_inst_valid),
     .mfu1_config_ready           (mfu1_dec_inst_ready),

     .sf_mfu2_config_packet       (mfu2_config_packet),
     .sf_mfu2_config_valid        (sf_mfu2_inst_valid),
     .mfu2_config_ready           (mfu2_dec_inst_ready),

     .sf_extVrf_config_packet     (sf_extVrf_config_packet),
     .sf_extVrf_config_valid      (sf_extVrf_inst_valid),
     .extVrf_config_ready         (extVrf_dec_inst_ready),

     .sf_mvm_config_packet        (mvm_config_packet),
     .sf_mvm_config_valid         (sf_mvm_inst_valid),
     .mvm_config_ready            (mvm_dec_inst_ready),
     
     .sf_sm_config_packet         (sm_config_packet),
     .sf_sm_config_valid          (sf_sm_inst_valid),
     .sm_config_ready             (sm_dec_inst_ready),
	 
	 .sf_ln_config_packet         (ln_config_packet),
     .sf_ln_config_valid          (sf_ln_inst_valid),
     .ln_config_ready             (ln_dec_inst_ready),

     .*
);


// Tensor manager unit
tensor_manager_top i_tensor_manager_top (
     .rstn                     (resetn),

     .axis_m2s_dma_tvalid      (dma2npu_axis_tvalid),
     .axis_m2s_dma_tlast       (dma2npu_axis_tlast),
     .axis_m2s_dma_tid         (dma2npu_axis_tid),
     .axis_m2s_dma_tdest       (dma2npu_axis_tdest),
     .axis_m2s_dma_tdata       (dma2npu_axis_tdata),
     .axis_m2s_dma_tready      (dma2npu_axis_tready), 

     .axis_s2m_dma_tvalid      (npu2dma_axis_tvalid),
     .axis_s2m_dma_tlast       (npu2dma_axis_tlast),
     .axis_s2m_dma_tid         (npu2dma_axis_tid),
     .axis_s2m_dma_tdest       (npu2dma_axis_tdest),
     .axis_s2m_dma_tdata       (npu2dma_axis_tdata),
     .axis_s2m_dma_tready      (npu2dma_axis_tready),

     .mfu_fifo_valid           (mfu2_ofifo_valid),
     .mfu_fifo_data            (mfu2_ofifo_data),
     .mfu_fifo_ready           (mfu2_ofifo_ready),
     
     .sm_fifo_valid            (softmax_ofifo_valid),
     .sm_fifo_data             (softmax_ofifo_data),
     .sm_fifo_ready            (softmax_ofifo_ready),
	 
	 .ln_fifo_valid            (layernorm_ofifo_valid),
     .ln_fifo_data             (layernorm_ofifo_data),
     .ln_fifo_ready            (layernorm_ofifo_ready),
	 
	 .M_AXIS_MM2S_0_tid   (M_AXIS_MM2S_0_tid),
     .M_AXIS_MM2S_0_tdest (M_AXIS_MM2S_0_tdest),
      
     .M_AXIS_MM2S_0_tvalid(M_AXIS_MM2S_0_tvalid),
     .M_AXIS_MM2S_0_tlast (M_AXIS_MM2S_0_tlast),
     .M_AXIS_MM2S_0_tdata (M_AXIS_MM2S_0_tdata),
     .M_AXIS_MM2S_0_tready(M_AXIS_MM2S_0_tready),
     
     .M_AXIS_MM2S_1_tvalid(M_AXIS_MM2S_1_tvalid),
     .M_AXIS_MM2S_1_tlast (M_AXIS_MM2S_1_tlast),
     .M_AXIS_MM2S_1_tdata (M_AXIS_MM2S_1_tdata),
     .M_AXIS_MM2S_1_tready(M_AXIS_MM2S_1_tready),
     
     .M_AXIS_MM2S_2_tvalid(M_AXIS_MM2S_2_tvalid),
     .M_AXIS_MM2S_2_tlast (M_AXIS_MM2S_2_tlast),
     .M_AXIS_MM2S_2_tdata (M_AXIS_MM2S_2_tdata),
     .M_AXIS_MM2S_2_tready(M_AXIS_MM2S_2_tready),
     
     .M_AXIS_MM2S_3_tvalid(M_AXIS_MM2S_3_tvalid),
     .M_AXIS_MM2S_3_tlast (M_AXIS_MM2S_3_tlast),
     .M_AXIS_MM2S_3_tdata (M_AXIS_MM2S_3_tdata),
     .M_AXIS_MM2S_3_tready(M_AXIS_MM2S_3_tready),
     
     .*
);

// MVM unit
mvm_top i_mvm_top (

     .mvm_mrf_ena       (mvm_mrf_ramWr.ena),
     .mvm_mrf_wea       (mvm_mrf_ramWr.wea),
     .mvm_mrf_waddr     (mvm_mrf_ramWr.waddr),
     .mvm_mrf_wdin      (mvm_mrf_ramWr.wdata),


	 .mvm_vrf_ramWr		(mvm_vrf_ramWr),

     .mvm_reg_if        (mvm_params),

     .*
);


// External VRF control module
ext_vrf_rd_ctrl i_ext_vrf (
     .clk                    (clk),
     .rstn                   (resetn),

     .extVrf_wr_intf         (ext_vrf_ramWr),

     .data_fifo_rd_valid     (ext_vrf_ofifo_valid),
     .data_fifo_rd_ready     (ext_vrf_ofifo_ready),
     .data_fifo_rd_data      (ext_vrf_ofifo_data),

     .*
);

// Switching logic for MFU 1 input data based on src_sel signal
always_comb begin
     mfu1_ififo_valid      = 1'b0;
     mfu1_ififo_data       = {(N*DATA_WIDTH){1'b0}};
     mvm_ofifo_ready       = 1'b0;
     ext_vrf_ofifo_ready   = 1'b0;
     if (mfu1_src_sel == 1'b1) begin // From MVM
          mfu1_ififo_valid     = mvm_ofifo_valid;
          mfu1_ififo_data      = mvm_ofifo_data;
          mvm_ofifo_ready      = mfu1_ififo_ready;
     end else begin                  // From external VRF
          mfu1_ififo_valid     = ext_vrf_ofifo_valid;
          mfu1_ififo_data      = ext_vrf_ofifo_data;
          ext_vrf_ofifo_ready  = mfu1_ififo_ready;
     end
end

// MFU 1 Unit
mfu i_mfu_1 (
     .clk                    (clk),
     .rstn                   (resetn),

     .mfu_config_packet      (mfu1_config_packet),
     .sf_mfu_inst_valid      (sf_mfu1_inst_valid),
     .mfu_dec_inst_ready     (mfu1_dec_inst_ready),

     .mfu_src_sel            (mfu1_src_sel),

     .vadd_vrf_ena           (mfu1_add_vrf_ramWr.ena),
     .vadd_vrf_wea           (mfu1_add_vrf_ramWr.wea),
     .vadd_vrf_waddr         (mfu1_add_vrf_ramWr.waddr),
     .vadd_vrf_wdin          (mfu1_add_vrf_ramWr.wdata),

     .vmult_vrf_ena          (mfu1_mult_vrf_ramWr.ena),
     .vmult_vrf_wea          (mfu1_mult_vrf_ramWr.wea),
     .vmult_vrf_waddr        (mfu1_mult_vrf_ramWr.waddr),
     .vmult_vrf_wdin         (mfu1_mult_vrf_ramWr.wdata),

     .rd_ififo_valid         (mfu1_ififo_valid),
     .rd_ififo_data          (mfu1_ififo_data),
     .rd_ififo_ready         (mfu1_ififo_ready),

     .rd_ofifo_valid         (mfu1_ofifo_valid),
     .rd_ofifo_data          (mfu1_ofifo_data),
     .rd_ofifo_ready         (mfu1_ofifo_ready),

     .exec_status_packet     (mfu1_exec_status)
);

// MFU 2 Unit
mfu i_mfu_2 (
     .clk                    (clk),
     .rstn                   (resetn),

     .mfu_config_packet      (mfu2_config_packet),
     .sf_mfu_inst_valid      (sf_mfu2_inst_valid),
     .mfu_dec_inst_ready     (mfu2_dec_inst_ready),

     .mfu_src_sel            (),

     .vadd_vrf_ena           (mfu2_add_vrf_ramWr.ena),
     .vadd_vrf_wea           (mfu2_add_vrf_ramWr.wea),
     .vadd_vrf_waddr         (mfu2_add_vrf_ramWr.waddr),
     .vadd_vrf_wdin          (mfu2_add_vrf_ramWr.wdata),

     .vmult_vrf_ena          (mfu2_mult_vrf_ramWr.ena),
     .vmult_vrf_wea          (mfu2_mult_vrf_ramWr.wea),
     .vmult_vrf_waddr        (mfu2_mult_vrf_ramWr.waddr),
     .vmult_vrf_wdin         (mfu2_mult_vrf_ramWr.wdata),

     .rd_ififo_valid         (mfu1_ofifo_valid),
     .rd_ififo_data          (mfu1_ofifo_data),
     .rd_ififo_ready         (mfu1_ofifo_ready),

     .rd_ofifo_valid         (mfu2_ofifo_valid),
     .rd_ofifo_data          (mfu2_ofifo_data),
     .rd_ofifo_ready         (mfu2_ofifo_ready),
     
     .exec_status_packet     (mfu2_exec_status)
);

// SOFTMAX Unit
softmax i_softmax (
     .clk                    (clk),
     .rstn                   (resetn),

     .sm_config_packet      (sm_config_packet),
     .sf_sm_inst_valid      (sf_sm_inst_valid),
     .sm_dec_inst_ready     (sm_dec_inst_ready),

     .softmax_vrf_ramWr     (softmax_vrf_ramWr),

     .rd_ofifo_valid         (softmax_ofifo_valid),
     .rd_ofifo_data          (softmax_ofifo_data),
     .rd_ofifo_ready         (softmax_ofifo_ready),
     
     .exec_status_packet     (softmax_exec_status)
);

// LAYERNORM Unit
layernorm i_layernorm (
     .clk                    (clk),
     .rstn                   (resetn),

     .ln_config_packet      (ln_config_packet),
     .sf_ln_inst_valid      (sf_ln_inst_valid),
     .ln_dec_inst_ready     (ln_dec_inst_ready),

     .layernorm_vrf_ramWr     (layernorm_vrf_ramWr),

     .rd_ofifo_valid         (layernorm_ofifo_valid),
     .rd_ofifo_data          (layernorm_ofifo_data),
     .rd_ofifo_ready         (layernorm_ofifo_ready),
     
     .exec_status_packet     (layernorm_exec_status)
);


endmodule
