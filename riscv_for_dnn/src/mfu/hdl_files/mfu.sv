
//Multifunction Unit
//`include "main_pkg.sv"
import main_pkg::*;

module mfu
   (

    input                                    clk,
    input                                    rstn,
    
    //Scalar Fetch stage -> MFU interface, configuration packet
    input sf_mfu_config                      mfu_config_packet,
    input                                    sf_mfu_inst_valid,
    
    //MFU -> Decoder structural halt feedback
    output                                   mfu_dec_inst_ready,

    //Input FIFO SW selection (Used only for MFU1)
    output logic                             mfu_src_sel,

    //VRF interface
    input                                    vadd_vrf_ena,
    input                                    vadd_vrf_wea,
    input [MAX_VRF_DEPTH_SIZE-1:0]           vadd_vrf_waddr,
    input [N*DATA_WIDTH-1:0]                 vadd_vrf_wdin,

    input                                    vmult_vrf_ena,
    input                                    vmult_vrf_wea,
    input [MAX_VRF_DEPTH_SIZE-1:0]           vmult_vrf_waddr,
    input [N*DATA_WIDTH-1:0]                 vmult_vrf_wdin,
    
    //Input FIFO read interface
    input                                    rd_ififo_valid,
    input [N*DATA_WIDTH-1:0]                 rd_ififo_data,
    output logic                             rd_ififo_ready,

    //Output FIFO read interface
    output logic                             rd_ofifo_valid,
    output logic [N*DATA_WIDTH - 1 : 0]      rd_ofifo_data,
    input                                    rd_ofifo_ready,

    //Exec status to scoreboard
    output exec_status                       exec_status_packet

    );

    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //Signals and Declarations
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    logic                     wr_ififo_valid;
    logic [N*DATA_WIDTH-1:0]  wr_ififo_data;
    logic                     wr_ififo_ready;

    logic                     wr_ofifo_valid;
    logic [N*DATA_WIDTH-1:0]  wr_ofifo_data;
    logic                     wr_ofifo_ready;

    logic                     vmult_ififo_valid;
    logic [N*DATA_WIDTH-1:0]  vmult_ififo_data;
    logic                     vmult_ififo_ready;
    logic                     vmult_ofifo_valid;
    logic [N*DATA_WIDTH-1:0]  vmult_ofifo_data;
    logic                     vmult_ofifo_ready;
    
    logic                     vadd_ififo_valid;
    logic [N*DATA_WIDTH-1:0]  vadd_ififo_data;
    logic                     vadd_ififo_ready;
    logic                     vadd_ofifo_valid;
    logic [N*DATA_WIDTH-1:0]  vadd_ofifo_data;
    logic                     vadd_ofifo_ready;
    
    logic                     vactiv_ififo_valid;
    logic [N*DATA_WIDTH-1:0]  vactiv_ififo_data;
    logic                     vactiv_ififo_ready;
    logic                     vactiv_ofifo_valid;
    logic [N*DATA_WIDTH-1:0]  vactiv_ofifo_data;
    logic                     vactiv_ofifo_ready;

    logic vmult_en, vadd_en, vactiv_en;


    logic [1:0] vmult_src_sel;
    logic [1:0] vactiv_src_sel;
    logic [1:0] vadd_src_sel;
    logic [1:0] ofifo_src_sel;

    logic [$bits(mfu_config_packet)-1:0] mfu_inst_data;
    logic [$bits(mfu_config_packet)-1:0] curr_inst;
    logic                                new_inst_valid;
    logic                                new_inst_fetch;
    logic [$bits(mfu_config_packet)-1:0] new_inst_data;
    
    sf_mfu_config curr_inst_packet;

    logic [$clog2(MAX_V_SIZE)-1:0] inp_vsize_cntr;
    logic [$clog2(MAX_V_SIZE)-1:0] out_vsize_cntr;
    logic en_inst_read, en_inst_read_del;
    logic gate_src_xfer;
    logic mfu_en;
    logic mfu_done, mfu_done_dly;

    logic [$clog2(MAX_V_SIZE)-1:0]         v_size;
    logic [MAX_VRF_DEPTH_SIZE-1:0]         vadd_vrf_offset;
    logic [MAX_VRF_DEPTH_SIZE-1:0]         vmult_vrf_offset;
    logic [1:0]                            activ_sel;
    
    logic     rd_ififo_ready_int;
    
    logic [1:0] unified_op_sel;
    logic [MAX_VRF_DEPTH_SIZE-1:0] unified_vrf_offset;
    logic is_passthrough;
    logic unified_en;

    // Mode 0: Passthrough (Input directly to Output)
    assign is_passthrough = mfu_en && (ofifo_src_sel == SRC_INP);
    assign unified_en = mfu_en && !is_passthrough;

    // Use vadd_vrf_offset for all mode in experiment
    always_comb begin
          case (ofifo_src_sel)
               SRC_VADD: begin
                    unified_op_sel = 2'b10;
                    unified_vrf_offset = vadd_vrf_offset;
               end
               SRC_VMULT: begin
                    unified_op_sel = 2'b01;
                    unified_vrf_offset = vmult_vrf_offset;
               end
               SRC_VACTIV: begin
                    unified_op_sel = 2'b11;
                    unified_vrf_offset = vadd_vrf_offset;
               end
               default: begin
                    unified_op_sel = 2'b00;
                    unified_vrf_offset = vadd_vrf_offset;
               end
          endcase
    end

    logic unified_ififo_ready;
    logic unified_ofifo_valid;
    logic [N*DATA_WIDTH-1:0] unified_ofifo_data;

    // Unified design BRAM routing
    logic unified_vrf_ena;
    logic unified_vrf_wea;
    logic [MAX_VRF_DEPTH_SIZE-1:0] unified_vrf_waddr;
    logic [N*DATA_WIDTH-1:0] unified_vrf_wdin;

    // BRAM control
    always_comb begin
          if (vmult_vrf_ena == 1) begin
               unified_vrf_ena = vmult_vrf_ena;
               unified_vrf_wea = vmult_vrf_wea;
               unified_vrf_waddr = vmult_vrf_waddr;
               unified_vrf_wdin = vmult_vrf_wdin;
          end
          else begin 
               unified_vrf_ena = vadd_vrf_ena;
               unified_vrf_wea = vadd_vrf_wea;
               unified_vrf_waddr = vadd_vrf_waddr;
               unified_vrf_wdin = vadd_vrf_wdin;
          end
    end 

    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //vector activation unit
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    mfu_vactiv activ_inst(
        .*,
        .vrf_ena        (unified_vrf_ena),
        .vrf_wea        (unified_vrf_wea),
        .vrf_waddr      (unified_vrf_waddr),
        .vrf_wdin       (unified_vrf_wdin),
        .vrf_offset     (unified_vrf_offset), 
        .en             (unified_en),
        .ififo_ivalid   (rd_ififo_valid && ~gate_src_xfer),
        .ififo_idata    (rd_ififo_data),
        .ififo_iready   (unified_ififo_ready),
        .ofifo_ivalid   (unified_ofifo_valid),
        .ofifo_idata    (unified_ofifo_data),
        .ofifo_iready   (wr_ofifo_ready),
        .mfu_op_sel     (unified_op_sel)
    );

    // MUX to replace xbar
    always_comb begin
          // input -> output
          if (is_passthrough) begin
               wr_ofifo_valid = rd_ififo_valid && ~gate_src_xfer;
               wr_ofifo_data = rd_ififo_data;
               rd_ififo_ready_int = wr_ofifo_ready;
          end
          // MFU vadd / vmult / vactiv
          else begin
               wr_ofifo_valid = unified_ofifo_valid;
               wr_ofifo_data = unified_ofifo_data;
               rd_ififo_ready_int = unified_ififo_ready;
          end
    end
    
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //instruction FIFO
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    assign mfu_inst_data = mfu_config_packet;   //flatten struct
    inst_fifo mfu_inst_fifo (
       .s_aclk            (clk),      
       .s_aresetn         (rstn),  
       .s_axis_tvalid     (sf_mfu_inst_valid),  
       .s_axis_tready     (mfu_dec_inst_ready),  
       .s_axis_tdata      ({{(64-$bits(mfu_config_packet)){1'b0}},mfu_inst_data}),    
       .m_axis_tvalid     (new_inst_valid),  
       .m_axis_tready     (new_inst_fetch),  
       .m_axis_tdata      (new_inst_data)    
    );

    
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //Main MFU control FSM
    // -- tracks number of incoming native vectors, 
    // -- enables MFU operation, 
    // -- fetches next instruction
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    typedef  enum logic [1:0] {IDLE,  FETCH_INST, MFU_ENABLE, WAIT} state;
    state curr_state, next_state;

    always_comb begin
         case(curr_state)
              IDLE : begin
                   if(new_inst_valid)  //fetch new instruction when available
                        next_state = FETCH_INST;
                   else
                        next_state = IDLE;
              end

              FETCH_INST : begin
                   if(en_inst_read_del)  //extra cycle allows xbar to settle
                        next_state = MFU_ENABLE;
                   else
                        next_state = FETCH_INST;
              end

              MFU_ENABLE : begin
                   if(rd_ififo_valid && rd_ififo_ready_int && (inp_vsize_cntr == v_size-1)) //all vectors xferred
                        next_state = WAIT;
                   else
                        next_state = MFU_ENABLE;
              end

              WAIT : begin
                   if(mfu_done && new_inst_valid)
                        next_state <= FETCH_INST;
                   else if (mfu_done && ~new_inst_valid)
                        next_state <= IDLE;
                   else
                        next_state <= WAIT;
                    
              end
          endcase
    end

    always_ff @(posedge clk) begin
         if(!rstn) begin
              curr_state       <= IDLE;
              en_inst_read_del <= 1'b0;
              inp_vsize_cntr <= 'd0;
              out_vsize_cntr <= 'd0;
              mfu_done       <= 1'b0;
              mfu_done_dly   <= 1'b0;
              curr_inst      <= 'd0;
         end
         else begin
              //FSM transition
              curr_state       <= next_state;

              //Cntr to track when all vectors required by curr instruction have been input to the MFU
              if(!mfu_en) begin
                   inp_vsize_cntr <= 'd0;
              end
              else if(rd_ififo_valid && rd_ififo_ready_int && ~gate_src_xfer) begin
                   inp_vsize_cntr <= inp_vsize_cntr + 1;
              end

              //Cntr to track when all vectore required by curr instruction have been computed by the MFU and pushed to Output FIFO
              if(!mfu_en) begin
                   mfu_done       <= 1'b0;
                   out_vsize_cntr <= 'd0;
              end
              else if(out_vsize_cntr == v_size) 
                   mfu_done <= 1'b1;
              else if(wr_ofifo_valid && wr_ofifo_ready)  
                   out_vsize_cntr <= out_vsize_cntr + 1;

              //Next Instruction fetch
              en_inst_read_del <= en_inst_read;
              
              //buffer to store current instruction
              if (new_inst_fetch)
                   curr_inst <= new_inst_data;

              //delay mfu_done to create a singe cycle pulse
              mfu_done_dly <= mfu_done;

         end
    end

    assign new_inst_fetch = en_inst_read && ~en_inst_read_del;
    
    always_comb begin
         en_inst_read = 1'b0;
         mfu_en = 1'b0;
         gate_src_xfer = 1'b1;
         case(curr_state)
              IDLE : begin
              end

              FETCH_INST : begin
                   en_inst_read = 1'b1;
              end

              MFU_ENABLE : begin
                   mfu_en = 1'b1;
                   gate_src_xfer = 1'b0;
              end

              WAIT : begin
                   gate_src_xfer = 1'b1;
                   mfu_en = 1'b1; //NOTE : mfu_en needs to be disabled for >= 2 clks, before next set of computation to allow fp floating point IPs in mult and add units to reset
              end
            endcase
    end


    
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //Current Instruction decoding
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    assign curr_inst_packet = curr_inst;  //repack data packing into struct

    assign mfu_src_sel      = curr_inst_packet.sw_sel;
    assign vmult_src_sel    = curr_inst_packet.xbar_config[7:6];
    assign vadd_src_sel     = curr_inst_packet.xbar_config[5:4];
    assign vactiv_src_sel   = curr_inst_packet.xbar_config[3:2];
    assign ofifo_src_sel    = curr_inst_packet.xbar_config[1:0];
    assign v_size           = curr_inst_packet.v_size;
    assign vadd_vrf_offset  = curr_inst_packet.vadd_vrf_offset;
    assign vmult_vrf_offset = curr_inst_packet.vmult_vrf_offset;
    assign activ_sel        = curr_inst_packet.activ_sel;


    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //Exec Status from Current Instruction
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    assign exec_status_packet.tid2         = curr_inst_packet.chk_tid2;
    assign exec_status_packet.tid1         = curr_inst_packet.chk_tid1;
    assign exec_status_packet.clr_sb_tid2  = curr_inst_packet.clr_sb_chk_tid2;
    assign exec_status_packet.clr_sb_tid1  = curr_inst_packet.clr_sb_chk_tid1;
    assign exec_status_packet.done         = mfu_done && ~mfu_done_dly;
    
    assign rd_ififo_ready = rd_ififo_ready_int && ~gate_src_xfer;  
    
    
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //Output FIFO
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    datapath_fifo mfu_ofifo (
       .s_aclk          (clk),      
       .s_aresetn       (rstn),  
       .s_axis_tvalid   (wr_ofifo_valid),  
       .s_axis_tready   (wr_ofifo_ready),  
       .s_axis_tdata    (wr_ofifo_data),    
       .m_axis_tvalid   (rd_ofifo_valid),  
       .m_axis_tready   (rd_ofifo_ready),  
       .m_axis_tdata    (rd_ofifo_data)    
    );
    
endmodule