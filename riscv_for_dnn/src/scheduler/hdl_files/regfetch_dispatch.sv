//Module to fetch value from CSR reg and dispatch data to different units

import main_pkg::*;

module regfetch_dispatch 
(
     input                             clk,
	 input                             csr_clk,
     input                             rstn,

     //CSR interface from toplevel
     input [$clog2(NUM_CSR_REGS)-1:0]  csr_addr,
     input                             csr_en,
     input                             csr_ren,
     output [CSR_DATA_WIDTH-1:0]       csr_rdata,
	 
	 //Scoreboard Flags
	 input [1:NUM_SCOREBOARD_ENTRIES-1]	SB_flags,
	 input [1:NUM_SCOREBOARD_ENTRIES-1]	SB_xfer_flags,
     input                              sb_empty_n,

     //Decoder Stage input
     input decoded_inst                decoder_stage,

     //Config Packets
     output sf_tm_vectWr_config        vectWr_config_packet,
     output logic                      vectWr_config_valid,

     output sf_mfu_config              mfu1_config_packet,
     output logic                      mfu1_config_valid,

     output sf_mfu_config              mfu2_config_packet,
     output logic                      mfu2_config_valid,

     output sf_extVrf_config           extVrf_config_packet,
     output logic                      extVrf_config_valid,

     output sf_mvm_config              mvm_config_packet,
     output logic                      mvm_config_valid,
     
     output sf_softmax_config          sm_config_packet,
     output logic                      sm_config_valid,
	 
	 output sf_softmax_config          ln_config_packet,
     output logic                      ln_config_valid,

     //explicit MVM config params to MVM unit
     output scr_mvm_config             mvm_params
);

//-------------------------------------------------------------------------------------
// Signals and Declarations
//-------------------------------------------------------------------------------------
logic [CSR_DATA_WIDTH-1:0] reg_array [NUM_CSR_REGS-1:0];
logic [CSR_DATA_WIDTH-1:0] reg_rddata;

//-------------------------------------------------------------------------------------
// CSR registers. Writes are through the OPCODE and reads are asynchronous.
//-------------------------------------------------------------------------------------
always_ff @ (posedge clk) begin
     if(!rstn) begin
          for(int i = 0; i < NUM_CSR_REGS; i++) begin //This is the Opcode set of CSRs (RO to proc)
               reg_array[i] <= 'd0;
          end
     end
     else begin
		  reg_array[NUM_CSR_REGS-1] <= SB_flags; //prep outgoing clock crossing
		  reg_array[NUM_CSR_REGS-2] <= SB_xfer_flags; //prep outgoing clock crossing
          if((!sb_empty_n || !decoder_stage.rest[0]) && (decoder_stage.opcode == OPCODE_CSR))
                reg_array[decoder_stage.vrf_field_1] <= decoder_stage.dma_info;
     end
end


assign csr_rdata  = (csr_ren && csr_en) ? reg_array[csr_addr] : {(CSR_DATA_WIDTH){1'b0}};

assign reg_rddata = reg_array[decoder_stage.reg_addr];

assign mvm_params.numGrpsVec   = reg_array[0][$clog2(MAX_NUM_GRPS)-1:0];
assign mvm_params.numWeiPerDpu = reg_array[0][$clog2(MAX_NUM_WEIGHTS_PER_DPU)+$clog2(MAX_NUM_GRPS)-1:$clog2(MAX_NUM_GRPS)];

//-------------------------------------------------------------------------------------
// Routing to differnet config packets based on OPCODE
//-------------------------------------------------------------------------------------

always_comb begin
     vectWr_config_packet = '{default : 0};
     vectWr_config_valid  = 1'b0;
     mfu1_config_packet   = '{default : 0};
     mfu1_config_valid    = 1'b0;
     mfu2_config_packet   = '{default : 0};
     mfu2_config_valid    = 1'b0;
     extVrf_config_packet = '{default : 0};
     extVrf_config_valid  = 1'b0;
     mvm_config_packet    = '{default : 0};
     mvm_config_valid     = 1'b0;
     sm_config_packet    = '{default : 0};
     sm_config_valid     = 1'b0;
	 ln_config_packet    = '{default : 0};
     ln_config_valid     = 1'b0;

     case(decoder_stage.opcode)
          OPCODE_VWR : begin
               vectWr_config_packet.base_addr      = decoder_stage.vrf_field_2;
			   vectWr_config_packet.mrf_weights    = (decoder_stage.rest[5:2] == 4'd15) ? 3'b110 : ((decoder_stage.rest[5:2] == 4'd14) ? 3'b100 : 3'b000);
               vectWr_config_packet.dest           = (decoder_stage.rest[5:2] != 4'd15 && decoder_stage.rest[5:2] != 4'd14) ? decoder_stage.rest[5:2] : 4'd0;	//reserve 14 & 15 for MVM loads		   
               vectWr_config_packet.src            = decoder_stage.rest[1:0];     
               vectWr_config_packet.tid            = {decoder_stage.tid_field1[4:0]};
               vectWr_config_packet.xfer_size      = decoder_stage.vrf_field_1;
               vectWr_config_valid                 = 1'b1;
          end

          OPCODE_VRD : begin
	       if(decoder_stage.sb_pend_exec_ctrl1 == PEND_EXEC_CLEAR)
          		extVrf_config_packet.clr_sb_chk_tid1  = 1'b1;
	       else
          		extVrf_config_packet.clr_sb_chk_tid1  = 1'b0;
               extVrf_config_packet.chk_tid1       = decoder_stage.tid_field1;
               extVrf_config_packet.base_addr      = decoder_stage.vrf_field_1;
               extVrf_config_packet.v_size         = reg_rddata;
               extVrf_config_valid                 = 1'b1;
          end

          OPCODE_MFU1 : begin
	       if(decoder_stage.sb_pend_exec_ctrl1 == PEND_EXEC_CLEAR)
          		mfu1_config_packet.clr_sb_chk_tid1  = 1'b1;
	       else
          		mfu1_config_packet.clr_sb_chk_tid1  = 1'b0;
	       
	       if(decoder_stage.sb_pend_exec_ctrl2 == PEND_EXEC_CLEAR)
          		mfu1_config_packet.clr_sb_chk_tid2  = 1'b1;
	       else
	            mfu1_config_packet.clr_sb_chk_tid2  = 1'b0;

               mfu1_config_packet.chk_tid2         = decoder_stage.tid_field2;
               mfu1_config_packet.chk_tid1         = decoder_stage.tid_field1;
               mfu1_config_packet.sw_sel           = decoder_stage.rest[10];
               mfu1_config_packet.xbar_config      = decoder_stage.rest[9:2];
               mfu1_config_packet.activ_sel        = decoder_stage.rest[1:0];
               mfu1_config_packet.v_size           = reg_rddata;
               mfu1_config_packet.vadd_vrf_offset  = decoder_stage.vrf_field_2;
               mfu1_config_packet.vmult_vrf_offset = decoder_stage.vrf_field_1;
               mfu1_config_valid                   = 1'b1;
          end

          OPCODE_MFU2 : begin
	       if(decoder_stage.sb_pend_exec_ctrl1 == PEND_EXEC_CLEAR)
          		mfu2_config_packet.clr_sb_chk_tid1  = 1'b1;
	       else
          		mfu2_config_packet.clr_sb_chk_tid1  = 1'b0;
	       
	       if(decoder_stage.sb_pend_exec_ctrl2 == PEND_EXEC_CLEAR)
          		mfu2_config_packet.clr_sb_chk_tid2  = 1'b1;
	       else
          		mfu2_config_packet.clr_sb_chk_tid2  = 1'b0;
          		
               mfu2_config_packet.chk_tid2         = decoder_stage.tid_field2;
               mfu2_config_packet.chk_tid1         = decoder_stage.tid_field1;
               mfu2_config_packet.sw_sel           = 1'b0;
               mfu2_config_packet.xbar_config      = decoder_stage.rest[9:2];
               mfu2_config_packet.activ_sel        = decoder_stage.rest[1:0];
               mfu2_config_packet.v_size           = reg_rddata;
               mfu2_config_packet.vadd_vrf_offset  = decoder_stage.vrf_field_2;
               mfu2_config_packet.vmult_vrf_offset = decoder_stage.vrf_field_1;
               mfu2_config_valid                   = 1'b1;
          end

          OPCODE_MVM : begin
	       if(decoder_stage.sb_pend_exec_ctrl1 == PEND_EXEC_CLEAR)
          		mvm_config_packet.clr_sb_chk_tid1  = 1'b1;
	       else
          		mvm_config_packet.clr_sb_chk_tid1  = 1'b0;
	       
	       if(decoder_stage.sb_pend_exec_ctrl2 == PEND_EXEC_CLEAR)
          		mvm_config_packet.clr_sb_chk_tid2  = 1'b1;
	       else
          		mvm_config_packet.clr_sb_chk_tid2  = 1'b0;
                
           if(decoder_stage.sb_pend_exec_ctrl3 == PEND_EXEC_CLEAR)
          		mvm_config_packet.clr_sb_chk_tid3  = 1'b1;
	       else
          		mvm_config_packet.clr_sb_chk_tid3  = 1'b0;
          		
               mvm_config_packet.chk_tid3          = decoder_stage.tid_field3; 
               mvm_config_packet.chk_tid2          = decoder_stage.tid_field2;
               mvm_config_packet.chk_tid1          = decoder_stage.tid_field1;
               mvm_config_packet.start_mult        = 1'b1;
               mvm_config_packet.weightLoadMSB     = decoder_stage.rest[0];
               mvm_config_packet.mvm_vrf_offset    = decoder_stage.vrf_field_1;
               mvm_config_packet.numGrpsVec        = reg_array[0][$clog2(MAX_NUM_GRPS)-1:0]; //input vector length 
               mvm_config_packet.numWeiPerDpu      = reg_array[0][$clog2(MAX_NUM_WEIGHTS_PER_DPU) + $clog2(MAX_NUM_GRPS)-1:$clog2(MAX_NUM_GRPS)]; //output vector length
               mvm_config_valid                    = 1'b1;     
          end
          
          OPCODE_SM : begin
	       if(decoder_stage.sb_pend_exec_ctrl1 == PEND_EXEC_CLEAR)
          	   sm_config_packet.clr_sb_chk_tid1  = 1'b1;
	       else
          	   sm_config_packet.clr_sb_chk_tid1  = 1'b0;
          	   
              sm_config_packet.chk_tid1       = decoder_stage.tid_field1;
              sm_config_packet.base_addr      = decoder_stage.vrf_field_1;
              sm_config_packet.v_size         = reg_rddata;
              sm_config_valid                 = 1'b1;
          end
		  
		  OPCODE_LN : begin
	       if(decoder_stage.sb_pend_exec_ctrl1 == PEND_EXEC_CLEAR)
          	   ln_config_packet.clr_sb_chk_tid1  = 1'b1;
	       else
          	   ln_config_packet.clr_sb_chk_tid1  = 1'b0;
               ln_config_packet.chk_tid1       = decoder_stage.tid_field1;
               ln_config_packet.base_addr      = decoder_stage.vrf_field_1;
               ln_config_packet.v_size         = reg_rddata;
               ln_config_valid                 = 1'b1;
          end
          
          
     endcase
end

endmodule
