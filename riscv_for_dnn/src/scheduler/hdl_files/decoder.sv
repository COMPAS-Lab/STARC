//Decoder for NPU instructions. Expecting 64 bit input instructions


import main_pkg::*;

module decoder
(
     //IF stage
     input [INST_SIZE-1:0] curr_inst,

     //Check for data hazards : Decoder-SB interface
     output logic [$clog2(MAX_TID_PENDING)-1:0] dec2sb_chk_tid1, 
     output logic [$clog2(MAX_TID_PENDING)-1:0] dec2sb_chk_tid2,
     output logic [$clog2(MAX_TID_PENDING)-1:0] dec2sb_chk_tid3,
     input  sb_entry                            sb2dec_chk_tid1_data,     
     input  sb_entry                            sb2dec_chk_tid2_data,
     input  sb_entry                            sb2dec_chk_tid3_data,
     input                                      sb_full,
     input                                      sb_empty_n,

     //halt for fetch stage
     output decoder_halt, 

     //Decoded output to stage
     output decoded_inst decstage_inp                  
);

//---------------------------------------------------------------------------
// Signals and Declarations
//---------------------------------------------------------------------------
logic [7:0]  xbar_config;
logic        data_hzd;
decoded_inst decstage_inp_1;                  
decoded_inst decstage_inp_2;                  

//---------------------------------------------------------------------------
// Decoding
//---------------------------------------------------------------------------
always_comb begin
     xbar_config       = 'd0;
     dec2sb_chk_tid1   = 'd0;
     dec2sb_chk_tid2   = 'd0;
     dec2sb_chk_tid3   = 'd0;
     data_hzd          = 1'b0;
     case(curr_inst[10:7])
          OPCODE_VWR : begin
               decstage_inp_1.dma_info           = 0;          
               decstage_inp_1.rest               = {{{$bits(decstage_inp_1.rest)-6}{1'b0}},curr_inst[62:57]};
               decstage_inp_1.sb_pend_exec_ctrl3 = 0;
               decstage_inp_1.sb_pend_exec_ctrl2 = 0;
               decstage_inp_1.sb_pend_exec_ctrl1 = curr_inst[63] ? PEND_EXEC_NOP : PEND_EXEC_SET;
               decstage_inp_1.vrf_field_2        = curr_inst[52:40];
               decstage_inp_1.vrf_field_1        = curr_inst[23:11];
               decstage_inp_1.reg_addr           = 0;   
               decstage_inp_1.tid_field3         = 0;               
               decstage_inp_1.tid_field2         = 0;
               decstage_inp_1.tid_field1         = {curr_inst[64],curr_inst[56:53]}; 
               decstage_inp_1.opcode             = OPCODE_VWR;
               dec2sb_chk_tid1                   = {curr_inst[64],curr_inst[56:53]};
                  
                  if(sb2dec_chk_tid1_data.pend_exec || (sb2dec_chk_tid1_data.xfer_busy) || sb_full) //dont halt on MRF updates (bad)? && (curr_inst[62:59] != 0)
                    data_hzd = 1'b1;     
          end

          OPCODE_VRD : begin
               decstage_inp_1.dma_info           = 0;          
               decstage_inp_1.rest               = 0;
               decstage_inp_1.sb_pend_exec_ctrl3 = 0;
               decstage_inp_1.sb_pend_exec_ctrl2 = 0;
               decstage_inp_1.vrf_field_2        = 0;
               decstage_inp_1.vrf_field_1        = curr_inst[23:11];
               decstage_inp_1.reg_addr           = curr_inst[28:24];
               decstage_inp_1.tid_field3         = 0; 
               decstage_inp_1.tid_field2         = 0;
               decstage_inp_1.tid_field1         = curr_inst[33:29];
               decstage_inp_1.opcode             = OPCODE_VRD;
               dec2sb_chk_tid1                   = curr_inst[33:29];

               if(sb2dec_chk_tid1_data.xfer_busy)
                    data_hzd = 1'b1;

               if(curr_inst[34] == 1'b1)
                    decstage_inp_1.sb_pend_exec_ctrl1 = PEND_EXEC_CLEAR;
               else
                    decstage_inp_1.sb_pend_exec_ctrl1 = PEND_EXEC_NOP;
          end

          OPCODE_MFU1 : begin
               case (curr_inst[59:56])
                    0:  xbar_config = {SRC_VMULT  ,SRC_VADD   ,SRC_VACTIV  ,SRC_INP   };
                    1:  xbar_config = {SRC_VMULT  ,SRC_INP    ,SRC_VACTIV  ,SRC_VADD  };
                    2:  xbar_config = {SRC_INP    ,SRC_VADD   ,SRC_VACTIV  ,SRC_VMULT };
                    3:  xbar_config = {SRC_VMULT  ,SRC_VADD   ,SRC_INP     ,SRC_VACTIV};
                    4:  xbar_config = {SRC_VADD   ,SRC_INP    ,SRC_VACTIV  ,SRC_VMULT };
                    5:  xbar_config = {SRC_INP    ,SRC_VMULT  ,SRC_VACTIV  ,SRC_VADD  };
                    6:  xbar_config = {SRC_VMULT  ,SRC_INP    ,SRC_VADD    ,SRC_VACTIV};
                    7:  xbar_config = {SRC_VMULT  ,SRC_VACTIV ,SRC_INP     ,SRC_VADD  };
                    8:  xbar_config = {SRC_INP    ,SRC_VADD   ,SRC_VMULT   ,SRC_VACTIV};
                    9:  xbar_config = {SRC_VACTIV ,SRC_VADD   ,SRC_INP     ,SRC_VMULT };
                    10: xbar_config = {SRC_VADD   ,SRC_INP    ,SRC_VMULT   ,SRC_VACTIV};
                    11: xbar_config = {SRC_INP    ,SRC_VMULT  ,SRC_VADD    ,SRC_VACTIV};
                    12: xbar_config = {SRC_VACTIV ,SRC_INP    ,SRC_VADD    ,SRC_VMULT };
                    13: xbar_config = {SRC_VADD   ,SRC_VACTIV ,SRC_INP     ,SRC_VMULT };
                    14: xbar_config = {SRC_VACTIV ,SRC_VMULT  ,SRC_INP     ,SRC_VADD  };
                    15: xbar_config = {SRC_INP    ,SRC_VACTIV ,SRC_VMULT   ,SRC_VADD  };
               endcase
               decstage_inp_1.dma_info           = 0;               
               decstage_inp_1.rest            = {{{$bits(decstage_inp_1.rest)-11}{1'b0}},curr_inst[60], xbar_config, curr_inst[55:54]};
               decstage_inp_1.vrf_field_2     = curr_inst[36:24];
               decstage_inp_1.vrf_field_1     = curr_inst[23:11];
               decstage_inp_1.reg_addr        = curr_inst[41:37];
               decstage_inp_1.tid_field3      = 0; 
               decstage_inp_1.tid_field2      = curr_inst[51:47];
               decstage_inp_1.tid_field1      = curr_inst[46:42];
               decstage_inp_1.opcode          = OPCODE_MFU1;
               dec2sb_chk_tid2                = curr_inst[51:47];
               dec2sb_chk_tid1                = curr_inst[46:42];
               decstage_inp_1.sb_pend_exec_ctrl3 = 0;

               if(sb2dec_chk_tid1_data.xfer_busy || sb2dec_chk_tid2_data.xfer_busy)
                    data_hzd = 1'b1;
               
               if(curr_inst[52] == 1'b1)
                    decstage_inp_1.sb_pend_exec_ctrl1 = PEND_EXEC_CLEAR;
               else
                    decstage_inp_1.sb_pend_exec_ctrl1 = PEND_EXEC_NOP;
               
               if(curr_inst[53] == 1'b1)
                    decstage_inp_1.sb_pend_exec_ctrl2 = PEND_EXEC_CLEAR;
               else
                    decstage_inp_1.sb_pend_exec_ctrl2 = PEND_EXEC_NOP;
          end

          OPCODE_MFU2 : begin
               case (curr_inst[59:56])
                    0:  xbar_config = {SRC_VMULT  ,SRC_VADD   ,SRC_VACTIV  ,SRC_INP   };
                    1:  xbar_config = {SRC_VMULT  ,SRC_INP    ,SRC_VACTIV  ,SRC_VADD  };
                    2:  xbar_config = {SRC_INP    ,SRC_VADD   ,SRC_VACTIV  ,SRC_VMULT };
                    3:  xbar_config = {SRC_VMULT  ,SRC_VADD   ,SRC_INP     ,SRC_VACTIV};
                    4:  xbar_config = {SRC_VADD   ,SRC_INP    ,SRC_VACTIV  ,SRC_VMULT };
                    5:  xbar_config = {SRC_INP    ,SRC_VMULT  ,SRC_VACTIV  ,SRC_VADD  };
                    6:  xbar_config = {SRC_VMULT  ,SRC_INP    ,SRC_VADD    ,SRC_VACTIV};
                    7:  xbar_config = {SRC_VMULT  ,SRC_VACTIV ,SRC_INP     ,SRC_VADD  };
                    8:  xbar_config = {SRC_INP    ,SRC_VADD   ,SRC_VMULT   ,SRC_VACTIV};
                    9:  xbar_config = {SRC_VACTIV ,SRC_VADD   ,SRC_INP     ,SRC_VMULT };
                    10: xbar_config = {SRC_VADD   ,SRC_INP    ,SRC_VMULT   ,SRC_VACTIV};
                    11: xbar_config = {SRC_INP    ,SRC_VMULT  ,SRC_VADD    ,SRC_VACTIV};
                    12: xbar_config = {SRC_VACTIV ,SRC_INP    ,SRC_VADD    ,SRC_VMULT };
                    13: xbar_config = {SRC_VADD   ,SRC_VACTIV ,SRC_INP     ,SRC_VMULT };
                    14: xbar_config = {SRC_VACTIV ,SRC_VMULT  ,SRC_INP     ,SRC_VADD  };
                    15: xbar_config = {SRC_INP    ,SRC_VACTIV ,SRC_VMULT   ,SRC_VADD  };
               endcase
               decstage_inp_1.dma_info           = 0;               
               decstage_inp_1.rest            = {{{$bits(decstage_inp_1.rest)-10}{1'b0}},xbar_config, curr_inst[55:54]};
               decstage_inp_1.vrf_field_2     = curr_inst[36:24];
               decstage_inp_1.vrf_field_1     = curr_inst[23:11];
               decstage_inp_1.reg_addr        = curr_inst[41:37];
               decstage_inp_1.tid_field3      = 0; 
               decstage_inp_1.tid_field2      = curr_inst[51:47];
               decstage_inp_1.tid_field1      = curr_inst[46:42];
               decstage_inp_1.opcode          = OPCODE_MFU2;
               dec2sb_chk_tid2                = curr_inst[51:47];
               dec2sb_chk_tid1                = curr_inst[46:42];
               decstage_inp_1.sb_pend_exec_ctrl3 = 0;

               if(sb2dec_chk_tid1_data.xfer_busy || sb2dec_chk_tid2_data.xfer_busy)
                    data_hzd = 1'b1;
               
               if(curr_inst[52] == 1'b1)
                    decstage_inp_1.sb_pend_exec_ctrl1 = PEND_EXEC_CLEAR;
               else
                    decstage_inp_1.sb_pend_exec_ctrl1 = PEND_EXEC_NOP;
               
               if(curr_inst[53] == 1'b1)
                    decstage_inp_1.sb_pend_exec_ctrl2 = PEND_EXEC_CLEAR;
               else
                    decstage_inp_1.sb_pend_exec_ctrl2 = PEND_EXEC_NOP;
          end

          OPCODE_MVM : begin
               decstage_inp_1.dma_info        = 0;          
               decstage_inp_1.rest            = curr_inst[51:36];
               decstage_inp_1.vrf_field_2     = 0;
               decstage_inp_1.vrf_field_1     = curr_inst[23:11];
               decstage_inp_1.reg_addr        = 0;                    //NOTE: Explicit Reserved for MVM config params
               decstage_inp_1.tid_field3      = curr_inst[41:37]; 
               decstage_inp_1.tid_field2      = curr_inst[33:29];
               decstage_inp_1.tid_field1      = curr_inst[28:24];
               decstage_inp_1.opcode          = OPCODE_MVM;
               dec2sb_chk_tid3                = curr_inst[41:37];
               dec2sb_chk_tid2                = curr_inst[33:29];
               dec2sb_chk_tid1                = curr_inst[28:24];
               
               if(sb2dec_chk_tid1_data.xfer_busy || sb2dec_chk_tid2_data.xfer_busy || sb2dec_chk_tid3_data.xfer_busy)
                    data_hzd = 1'b1;
               
               if(curr_inst[34] == 1'b1)
                    decstage_inp_1.sb_pend_exec_ctrl1 = PEND_EXEC_CLEAR;
               else
                    decstage_inp_1.sb_pend_exec_ctrl1 = PEND_EXEC_NOP;
               
               if(curr_inst[35] == 1'b1)
                    decstage_inp_1.sb_pend_exec_ctrl2 = PEND_EXEC_CLEAR;
               else
                    decstage_inp_1.sb_pend_exec_ctrl2 = PEND_EXEC_NOP;
                    
                if(curr_inst[42] == 1'b1)
                    decstage_inp_1.sb_pend_exec_ctrl3 = PEND_EXEC_CLEAR;
               else
                    decstage_inp_1.sb_pend_exec_ctrl3 = PEND_EXEC_NOP;
          end
          
          OPCODE_SM : begin
               decstage_inp_1.dma_info           = 0;          
               decstage_inp_1.rest               = 0;
               decstage_inp_1.sb_pend_exec_ctrl3 = 0;
               decstage_inp_1.sb_pend_exec_ctrl2 = 0;
               decstage_inp_1.vrf_field_2        = 0;
               decstage_inp_1.vrf_field_1        = curr_inst[23:11];
               decstage_inp_1.reg_addr           = curr_inst[28:24];
               decstage_inp_1.tid_field3         = 0; 
               decstage_inp_1.tid_field2         = 0;
               decstage_inp_1.tid_field1         = curr_inst[33:29];
               decstage_inp_1.opcode             = OPCODE_SM;
               dec2sb_chk_tid1                   = curr_inst[33:29];

               if(sb2dec_chk_tid1_data.xfer_busy)
                    data_hzd = 1'b1;

               if(curr_inst[34] == 1'b1)
                    decstage_inp_1.sb_pend_exec_ctrl1 = PEND_EXEC_CLEAR;
               else
                    decstage_inp_1.sb_pend_exec_ctrl1 = PEND_EXEC_NOP;
          end
		  
		 OPCODE_LN : begin
               decstage_inp_1.dma_info           = 0;         
               decstage_inp_1.rest               = 0;
               decstage_inp_1.sb_pend_exec_ctrl3 = 0;
               decstage_inp_1.sb_pend_exec_ctrl2 = 0;
               decstage_inp_1.vrf_field_2        = 0;
               decstage_inp_1.vrf_field_1        = curr_inst[23:11];
               decstage_inp_1.reg_addr           = curr_inst[28:24];
               decstage_inp_1.tid_field3         = 0; 
               decstage_inp_1.tid_field2         = 0;
               decstage_inp_1.tid_field1         = curr_inst[33:29];
               decstage_inp_1.opcode             = OPCODE_LN;
               dec2sb_chk_tid1                   = curr_inst[33:29];

               if(sb2dec_chk_tid1_data.xfer_busy)
                    data_hzd = 1'b1;

               if(curr_inst[34] == 1'b1)
                    decstage_inp_1.sb_pend_exec_ctrl1 = PEND_EXEC_CLEAR;
               else
                    decstage_inp_1.sb_pend_exec_ctrl1 = PEND_EXEC_NOP;
          end
          
          
         OPCODE_CSR : begin
               decstage_inp_1.dma_info           = curr_inst[41:11];          
               decstage_inp_1.rest               = curr_inst[71:64];
               decstage_inp_1.sb_pend_exec_ctrl3 = 0;
               decstage_inp_1.sb_pend_exec_ctrl2 = 0;
               decstage_inp_1.sb_pend_exec_ctrl1 = 0;
               decstage_inp_1.vrf_field_2        = 0;
               decstage_inp_1.vrf_field_1        = curr_inst[54:43];
               decstage_inp_1.reg_addr           = 0;
               decstage_inp_1.tid_field3         = 0; 
               decstage_inp_1.tid_field2         = 0;
               decstage_inp_1.tid_field1         = 0;
               decstage_inp_1.opcode             = OPCODE_CSR;
               if(sb_empty_n && curr_inst[64])
                    data_hzd = 1'b1;
          end
		  

          default : begin
               decstage_inp_1.dma_info           = 0;
               decstage_inp_1.rest               = 0;
               decstage_inp_1.vrf_field_2        = 0;
               decstage_inp_1.vrf_field_1        = 0;
               decstage_inp_1.reg_addr           = 0;
               decstage_inp_1.tid_field3         = 0; 
               decstage_inp_1.tid_field2         = 0;
               decstage_inp_1.tid_field1         = 0;
               decstage_inp_1.opcode             = OPCODE_NOP;
               decstage_inp_1.sb_pend_exec_ctrl3 = PEND_EXEC_NOP;
               decstage_inp_1.sb_pend_exec_ctrl2 = PEND_EXEC_NOP;
               decstage_inp_1.sb_pend_exec_ctrl1 = PEND_EXEC_NOP;
          end
     endcase
end

//---------------------------------------------------------------------------
// Muxing with NOPs if halt is required
//---------------------------------------------------------------------------
assign decoder_halt = data_hzd;

assign decstage_inp_2 = '{0,0,0,0,0,0,0,0,0,0,0,OPCODE_NOP};   

always_comb begin
     if(decoder_halt)
          decstage_inp = decstage_inp_2;
     else
          decstage_inp = decstage_inp_1;
end

endmodule
