package main_pkg;

     //---------------------------------------------------------------------------------------------------
     // Parameters
     //----------------------------------------------------------------------------------------------------
     parameter XIL = 0;
     parameter ALT = 1;
     parameter N = 8;                                    //native vector size
     parameter SM_N = 8;                                 //native softmax vector size
     parameter M = 8;                                    //native vector size before MVM; Also number of mults in each DPU
     parameter FPGA_TYPE = XIL;
     parameter DATA_WIDTH = 32;                          //data width of one element
     parameter VRF_RD_LATENCY = 1;                       //BRAM read latency used for implementing VRFs
     parameter MAX_VRF_DEPTH_SIZE = 13;                  //2^13-1 depth possible on VRFs as per ISA
     parameter MAX_V_SIZE = 2**MAX_VRF_DEPTH_SIZE;       //max possible vector size, #elements = N in V_SIZE of 1
     parameter MFU_ADD_VRF_DEPTH  = 256;                 //Design BRAM depth for MFU VADDER VRF, limiting max v_size in design
     parameter MFU_MULT_VRF_DEPTH = 256;                 //Design BRAM depth for MFU VMULT VRF, limiting max v_size in design
     parameter MVM_VRF_DEPTH      = 512;                 //Design BRAM depth for MVM VRF, limiting max v_size in design
     parameter EXT_VRF_DEPTH      = 256;                 //Design BRAM depth for EXT VRF, limiting max v_size in design
     parameter SM_VRF_DEPTH       = 4096;                 //Design BRAM depth for SM VRF, limiting max v_size in design
     parameter NUM_AXIS_IC_SLAVES = 10;                   //Number of slaves which connect to AXIS interconnect in Tensor Manager
     parameter NUM_AXIS_IC_MASTERS = 4;                  //Number of masters which connect to AXIS interconnect in Tensor Manager
     parameter MAX_TID_PENDING = 31;                     //Max Number of V_WR transaction that can be pending at a time

     //Scheduler Related
     parameter INST_SIZE = 72;                           //RISCV to NPU instruction size = 72bits
     parameter OPCODE_SIZE = 4;                          //Maximum 16 instructions possible
     
     parameter OPCODE_NOP  = 0;                          //OPCODEs for different instructions
     parameter OPCODE_VWR  = 1;
     parameter OPCODE_VRD  = 2;
     parameter OPCODE_MFU1 = 3;
     parameter OPCODE_MFU2 = 4;
     parameter OPCODE_MVM  = 5;
     parameter OPCODE_SM   = 6;
	 parameter OPCODE_LN   = 7;
     parameter OPCODE_VRF   = 8;
     parameter OPCODE_CSR   = 9;
    
     parameter SRC_INP    = 2'b00;
     parameter SRC_VMULT  = 2'b01;
     parameter SRC_VADD   = 2'b10;
     parameter SRC_VACTIV = 2'b11;

     parameter NUM_EXEC_UNITS = 6; // LN, SM, MVM, MFU1, MFU2, extVrf

     // CSR related parameters
     parameter CSR_ADDR_WIDTH = 12;   
     parameter CSR_DATA_WIDTH = 64;
     parameter NUM_CSR_REGS   = 32;    

     // MVM related parameters
     parameter NUM_DPU = 8; // Is it okay to call it Native vector length of output
     parameter NUM_OF_MULTS_PER_DPU = M;
     parameter MAX_NUM_GRPS = 256;
     parameter MAX_NUM_WEIGHTS_PER_DPU = 64;
     parameter NUM_ROWS = 4;

     //Parameters for activation function select
     parameter logic [1:0] SIGM = 2'b00;
     parameter logic [1:0] TANH = 2'b01;
     parameter logic [1:0] RELU = 2'b10;
     parameter logic [1:0] GELU = 2'b11;

     //Parameters for RF DEST ID
     parameter logic [$clog2(NUM_AXIS_IC_SLAVES)-1:0] MVM_MRF          = 0;
     parameter logic [$clog2(NUM_AXIS_IC_SLAVES)-1:0] MVM_VRF          = 1;
     parameter logic [$clog2(NUM_AXIS_IC_SLAVES)-1:0] OOB_VRF          = 2;
     parameter logic [$clog2(NUM_AXIS_IC_SLAVES)-1:0] MFU1_ADD_VRF     = 3;
     parameter logic [$clog2(NUM_AXIS_IC_SLAVES)-1:0] MFU1_MULT_VRF    = 4; 
     parameter logic [$clog2(NUM_AXIS_IC_SLAVES)-1:0] MFU2_ADD_VRF     = 5;
     parameter logic [$clog2(NUM_AXIS_IC_SLAVES)-1:0] MFU2_MULT_VRF    = 6;
     parameter logic [$clog2(NUM_AXIS_IC_SLAVES)-1:0] AXI_DMA          = 7;
     parameter logic [$clog2(NUM_AXIS_IC_SLAVES)-1:0] SOFTMAX          = 8;
	 parameter logic [$clog2(NUM_AXIS_IC_SLAVES)-1:0] LAYERNORM        = 9;

     // Parameters for scoreboard
     parameter NUM_SCOREBOARD_ENTRIES = 32;

     //---------------------------------------------------------------------------------------------------
     // Structs
     //----------------------------------------------------------------------------------------------------
       
     //Struct for RAM WR interface 
     typedef struct packed {
          logic                                  ena;
          logic                                  wea;
          logic [N*DATA_WIDTH-1:0]               wdata;
          logic [MAX_VRF_DEPTH_SIZE-1:0]         waddr;
     } ramWr_intf;
     
     //Struct for Big RAM WR interface 
     typedef struct packed {
          logic                                  ena;
          logic                                  wea;
          logic [M*DATA_WIDTH-1:0]               wdata;
          logic [MAX_VRF_DEPTH_SIZE-1:0]         waddr;
     } big_ramWr_intf;
     

     //Struct for scoreboard inputs from tensor manager 
     typedef struct packed {
          logic [$clog2(MAX_TID_PENDING)-1:0] tid;
          logic                               tlast;
     } xfer_status;

     //Struct for scoreboard inputs from different exec units
     typedef struct packed {
          logic [$clog2(MAX_TID_PENDING)-1:0] tid2;
          logic                               clr_sb_tid2;
          logic [$clog2(MAX_TID_PENDING)-1:0] tid1;
          logic                               clr_sb_tid1;
          logic [$clog2(MAX_TID_PENDING)-1:0] tid3;
          logic                               clr_sb_tid3;
          logic                               done;
     } exec_status;

     //Struct for axi4s master to slave signals
     typedef struct packed {
        logic [$clog2(MAX_TID_PENDING)-1:0]    tid;
        logic                                  tvalid;
        logic                                  tlast;
        logic [$clog2(NUM_AXIS_IC_SLAVES)-1:0] tdest;
        logic [N*DATA_WIDTH-1:0]               tdata;
      } axi4s; 
      
     //Struct for axi4s master to slave signals
     typedef struct packed {
        logic [$clog2(MAX_TID_PENDING)-1:0]    tid;
        logic                                  tvalid;
        logic                                  tlast;
        logic [$clog2(NUM_AXIS_IC_SLAVES)-1:0] tdest;
        logic [M*DATA_WIDTH-1:0]               tdata;
      } big_axi4s; 
     
      //Struct for ScoreBoard entries
      typedef struct packed {
        logic       xfer_busy;
        logic       pend_exec;    
      } sb_entry;

     //Decoder output
     parameter logic [1:0] PEND_EXEC_NOP   = 2'b00;
     parameter logic [1:0] PEND_EXEC_SET   = 2'b01;
     parameter logic [1:0] PEND_EXEC_CLEAR = 2'b10;
     typedef struct packed {
          logic [31:0]                        dma_info;            //Bits to hold the DMA address for the VRF and any other opcode that uses immediates    
          logic [15:0]                        rest;                //Other bits to hold instruction specific information    
          logic [1:0]                         sb_pend_exec_ctrl3;  //field to control set and clear of pend exec field for sb             
          logic [1:0]                         sb_pend_exec_ctrl2;  //field to control set and clear of pend exec field for sb          
          logic [1:0]                         sb_pend_exec_ctrl1;  //field to control set and clear of pend exec field for sb                    
          logic [MAX_VRF_DEPTH_SIZE-1:0]      vrf_field_2;         //Base Address for execution instruction and V_WR instruction           
          logic [MAX_VRF_DEPTH_SIZE-1:0]      vrf_field_1;         //Transfer size for V_WR instruction, Base Address for execution instructions          
          logic [$clog2(NUM_CSR_REGS)-1:0]    reg_addr;            //CSR address
          logic [$clog2(MAX_TID_PENDING)-1:0] tid_field3;          //CHK_TID for instruction if required
          logic [$clog2(MAX_TID_PENDING)-1:0] tid_field2;          //CHK_TID for instruction if required
          logic [$clog2(MAX_TID_PENDING)-1:0] tid_field1;          //TID for V_WR instruction, CHK_TID for execution unit instruction
          logic [OPCODE_SIZE-1:0]             opcode;              //required for dispatch and scoreboard
     } decoded_inst;
     
     //For MFU instruction FIFO : configuration packet from SF stage
     typedef struct packed {
       logic [$clog2(MAX_TID_PENDING)-1:0]    chk_tid2;   
       logic [$clog2(MAX_TID_PENDING)-1:0]    chk_tid1;   
       logic                                  clr_sb_chk_tid2;   
       logic                                  clr_sb_chk_tid1;   
       logic                                  sw_sel;
       logic [7:0]                            xbar_config;
       logic [1:0]                            activ_sel;
       logic [$clog2(MAX_V_SIZE)-1:0]         v_size;
       logic [MAX_VRF_DEPTH_SIZE-1:0]         vadd_vrf_offset;
       logic [MAX_VRF_DEPTH_SIZE-1:0]         vmult_vrf_offset;
     } sf_mfu_config;

     //For Tensor Manager instruction FIFO : configuration packet from SF stage
     parameter SRC_AXIS_DMA = 0;
     parameter SRC_AXIS_MFU = 1;
     parameter SRC_AXIS_SM  = 2;
     typedef struct packed {
          logic [MAX_VRF_DEPTH_SIZE-1:0]          base_addr;
          logic [2:0]                             mrf_weights;
          logic [$clog2(NUM_AXIS_IC_SLAVES)-1:0]  dest;                         
          logic [$clog2(NUM_AXIS_IC_MASTERS)-1:0] src;                         
          logic [$clog2(MAX_TID_PENDING)-1:0]     tid;
          logic [MAX_VRF_DEPTH_SIZE-1:0]          xfer_size;
     } sf_tm_vectWr_config;

     //For External VRF read control instruction FIFO : configuration packet from SF stage
     typedef struct packed {
           logic [$clog2(MAX_TID_PENDING)-1:0]    chk_tid2;   
           logic [$clog2(MAX_TID_PENDING)-1:0]    chk_tid1;   
           logic                                  clr_sb_chk_tid2;   
           logic                                  clr_sb_chk_tid1;   
           logic [MAX_VRF_DEPTH_SIZE-1:0]         base_addr;
           logic [MAX_VRF_DEPTH_SIZE-1:0]         v_size;
     } sf_extVrf_config;
     
     //For Softmax instruction FIFO : configuration packet from SF stage
     typedef struct packed { 
           logic                                  start_softmax;
           logic [$clog2(MAX_TID_PENDING)-1:0]    chk_tid1;     
           logic                                  clr_sb_chk_tid1;   
           logic [MAX_VRF_DEPTH_SIZE-1:0]         base_addr;
           logic [MAX_VRF_DEPTH_SIZE-1:0]         v_size;
     } sf_softmax_config;


     //For MVM instruction FIFO : configuration packet from SF stage
    typedef struct packed {
          logic                                         start_mult;
          logic [$clog2(MVM_VRF_DEPTH)-1:0]             mvm_vrf_offset;
          logic [$clog2(MAX_NUM_GRPS)-1:0]              numGrpsVec;   // Sort of depth of input vector (assuming same native vector length
          logic [$clog2(MAX_NUM_WEIGHTS_PER_DPU)-1:0]   numWeiPerDpu; // Sort of depth of output vector (assuming same native vector length
          logic [$clog2(MAX_TID_PENDING)-1:0]           chk_tid3;
          logic [$clog2(MAX_TID_PENDING)-1:0]           chk_tid2;           
          logic [$clog2(MAX_TID_PENDING)-1:0]           chk_tid1;   
          logic                                         weightLoadMSB;
          logic                                         clr_sb_chk_tid3; 
          logic                                         clr_sb_chk_tid2;   
          logic                                         clr_sb_chk_tid1;          
     } sf_mvm_config;
            
     // Configuration Packet from CSR registers to MVM : configuration packet from SF stage
     typedef struct packed {
          logic [$clog2(MAX_NUM_GRPS)-1:0]              numGrpsVec; // Sort of depth of input vector (assuming same native vector length
          logic [$clog2(MAX_NUM_WEIGHTS_PER_DPU)-1:0]   numWeiPerDpu; // Sort of depth of output vector (assuming same native vector length
     } scr_mvm_config;

endpackage
