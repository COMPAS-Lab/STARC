import main_pkg::*;

module mvm_top (
    input clk,
    input resetn,

    // MVM instruction interface
    input sf_mvm_config           mvm_config_packet,
    input                         sf_mvm_inst_valid,
    output                        mvm_dec_inst_ready,

    output exec_status            mvm_exec_status,
    
    // MVM register interface
    input scr_mvm_config          mvm_reg_if,

    // VRF interface
	input big_ramWr_intf 		mvm_vrf_ramWr [NUM_ROWS-1 : 0],
    
    // MRF interface
    input                              mvm_mrf_ena,
    input                              mvm_mrf_wea,
    input [$clog2(MVM_VRF_DEPTH)-1:0]  mvm_mrf_waddr,
    input [M*DATA_WIDTH-1:0]           mvm_mrf_wdin,
    input [2:0]                        mvm_mrf_weight_biasn,
    input [0:0]                        mvm_mrf_MSB,

    // FIFO interface
    output                          mvm_ofifo_valid,
    output [N*DATA_WIDTH-1:0]       mvm_ofifo_data,
    input                           mvm_ofifo_ready

);


// Mult counter signals
logic [$clog2(MAX_NUM_WEIGHTS_PER_DPU*NUM_ROWS)-1:0]                    mult_cntr, mult_cntr_max;

logic [$clog2(MAX_NUM_WEIGHTS_PER_DPU)-1:0]       low_vec_read_cntr;
logic [$clog2(MAX_NUM_GRPS*NUM_ROWS)-1:0]   high_vec_read_cntr, high_vec_read_cntr_max;

logic mult_cntr_en, all_vec_read_cntr_en;
logic mult_cntr_rst, all_vec_read_cntr_rst;

logic [NUM_DPU-1:0] wr_ofifo_valid_int;

logic [$clog2(MAX_NUM_WEIGHTS_PER_DPU)-1:0] numWeiPerDpu_cntr;

logic [NUM_ROWS-1 : 0] read_vrf;
logic new_inst_valid, new_inst_fetch;
logic wr_ofifo_valid, wr_ofifo_ready;
logic [N*DATA_WIDTH-1:0] wr_ofifo_data; // Note: assumes that NUM_DPU == N

//VRF Write Reg Signals
logic [NUM_ROWS-1 : 0]                                mvm_vrf_ena_reg;
logic [NUM_ROWS-1 : 0]                                mvm_vrf_wea_reg;
logic [NUM_ROWS-1 : 0][MAX_VRF_DEPTH_SIZE-1:0]        mvm_vrf_waddr_reg;
logic [NUM_ROWS-1 : 0][M*DATA_WIDTH-1:0]              mvm_vrf_wdin_reg;

// VRF Read I/F Signals
logic [NUM_ROWS-1 : 0] mvm_vrf_enb;
logic [NUM_ROWS-1 : 0] mvm_vrf_web;
logic [NUM_ROWS-1 : 0][MAX_VRF_DEPTH_SIZE-1:0]         mvm_vrf_raddr;
logic [NUM_ROWS-1 : 0][M*DATA_WIDTH-1:0]               mvm_vrf_rdata;

// DPU Datain Signals
logic [M*DATA_WIDTH - 1: 0]   dpu_Wdatain;
logic                         dpu_Wdatain_valid;
logic [NUM_ROWS-1 : 0][M*DATA_WIDTH - 1: 0]   dpu_Idatain;
logic [NUM_ROWS-1 : 0][M-1 : 0]                       dpu_Idatain_valid;
logic [2:0]                   dataLable;
logic [0:0]                   doubleBuffLoad;
logic [0:0]                   doubleBuffOp;

// Internal signals for MVM configuration fields
logic [$clog2(MAX_NUM_GRPS)-1:0]                numGrpsVec_int;
logic [$clog2(MAX_NUM_WEIGHTS_PER_DPU)-1:0]     numWeiPerDpu_int;
logic [($clog2(MAX_NUM_WEIGHTS_PER_DPU)+$clog2(MAX_NUM_WEIGHTS_PER_DPU)) -1:0]     numWeixnumGrps_int; 

// Calculating max values of data elements to be processed for each of the three functions of MVM
assign high_vec_read_cntr_max = numGrpsVec_int + NUM_ROWS;
assign mult_cntr_max = numWeiPerDpu_int;
assign numWeixnumGrps_int = numWeiPerDpu_int * numGrpsVec_int;

// Instruction FIFO
logic [$bits(mvm_config_packet)-1:0]     mvm_inst_data, new_inst_data;
sf_mvm_config                            new_inst_struct;

assign mvm_inst_data = mvm_config_packet;

mvm_inst_fifo i_inst_fifo (
     .s_aclk            (clk),      
     .s_aresetn         (resetn),  
     .s_axis_tvalid     (sf_mvm_inst_valid),  
     .s_axis_tready     (mvm_dec_inst_ready),  
     .s_axis_tdata      ({{(64-$bits(mvm_config_packet)){1'b0}},mvm_inst_data}),    
     .m_axis_tvalid     (new_inst_valid),  
     .m_axis_tready     (new_inst_fetch),  
     .m_axis_tdata      (new_inst_data)    
);

assign new_inst_struct = new_inst_data; // packing into struct

/////////////////////////////////////
// State Machine to read instructions

logic [$bits(mvm_config_packet)-1:0]     curr_inst; 
sf_mvm_config                    curr_inst_struct;
typedef enum {IDLE,  FETCH_INST, MULT, WAIT_FOR_MULT_END} state;
state curr_state, next_state;

assign curr_inst_struct = curr_inst; // packing into struct

// Decode signals from current instruction
always_ff @ (posedge clk) begin
     if (!resetn) begin
          curr_state <= IDLE;
     end begin
          curr_state <= next_state;
     end
end

// Next State Decoder
always_comb begin
    next_state = IDLE;
     case (curr_state)
          IDLE: begin
               if (new_inst_valid)
                    next_state = FETCH_INST;
               else
                    next_state = IDLE;
          end

          FETCH_INST: begin
               if (new_inst_struct.start_mult)
                    next_state = MULT;
               else
                    next_state = FETCH_INST;
          end

          MULT: begin
               if (low_vec_read_cntr == (mult_cntr_max - 1) && high_vec_read_cntr == high_vec_read_cntr_max - 1)
                    next_state = WAIT_FOR_MULT_END;
               else
                    next_state = MULT;
          end

          WAIT_FOR_MULT_END: begin
               if (mult_cntr >= (NUM_ROWS * mult_cntr_max) -1)
                    if (new_inst_valid)
                         next_state = FETCH_INST;
                    else
                         next_state = IDLE;
               else
                    next_state = WAIT_FOR_MULT_END;
          end

     endcase
end

generate
    for(genvar i = 0; i < NUM_ROWS; i++) begin : mvm_vrf_read_ctrl
        always_comb begin
            read_vrf[i] = 1'b0;
            case(curr_state)
                IDLE: begin
                end
        
                FETCH_INST: begin
                end
        
                MULT: begin
                //Read while this row has started and has not finished. Note: does not predict an upcoming overflow.
                    read_vrf[i] = (high_vec_read_cntr >=  i) && (high_vec_read_cntr < numGrpsVec_int + i) ? 1'b1 : 1'b0;
                end
        
                WAIT_FOR_MULT_END: begin
                end
        
            endcase
        end
    end 
endgenerate 

// Output Decoder
always_comb begin
     new_inst_fetch = 1'b0;

     mult_cntr_en = 1'b0;
     mult_cntr_rst = 1'b1;
     all_vec_read_cntr_en = 1'b0;
     all_vec_read_cntr_rst = 1'b1;

     case(curr_state)
          IDLE: begin
          end

          FETCH_INST: begin
               new_inst_fetch     = 1'b1;
          end

          MULT: begin
               all_vec_read_cntr_en = 1'b1;
               all_vec_read_cntr_rst = 1'b0;
               mult_cntr_en = 1'b1;
               mult_cntr_rst = 1'b0;
          end

          WAIT_FOR_MULT_END: begin
               mult_cntr_en = 1'b1;
               mult_cntr_rst = 1'b0;
          end

     endcase
end

// Capturing current inst
always_ff @ (posedge clk) begin
     if (!resetn) begin
          curr_inst <= 'd0;
     end else begin
          if (new_inst_fetch == 1'b1)
               curr_inst <= new_inst_data;
     end
end

// Counters to keep track of data elements fed to input
always_ff @ (posedge clk) begin
     if (!resetn) begin
          low_vec_read_cntr <= 'b0;
          high_vec_read_cntr <= 'b0;
     end else begin
          // vector read counter
          if (all_vec_read_cntr_rst) begin
               low_vec_read_cntr <= 'b0;
               high_vec_read_cntr <= 'b0;
          end else begin
            if (all_vec_read_cntr_en && wr_ofifo_ready) // Blocking using ready to put back-pressure from output fifo
               if (low_vec_read_cntr == mult_cntr_max -1) begin //this fixes row 2, but it might break rows 3+
                    low_vec_read_cntr <= 'b0;
                    high_vec_read_cntr <= high_vec_read_cntr + 1;
                end else
                    low_vec_read_cntr <= low_vec_read_cntr + 1;
            end

     end
end

// Counters to keep track of output elements written to the fifo
always_ff @ (posedge clk) begin
     if (!resetn) begin
          mult_cntr <= 'b0;
     end else begin
          if (mult_cntr_rst)
               mult_cntr <= 'b0;
          else if (mult_cntr_en && wr_ofifo_ready && wr_ofifo_valid) // Counting the number of elements written to the out fifo
               mult_cntr <= mult_cntr + 1;
     end
end

// Assigning dataLable
// Inputs do not need a label because they have their own valid signal. The
// label is only used for weights and biases, and depends on the input signal
// from the MRF write interface
always_comb begin
     dataLable = 3'b000; //NOP
     if (mvm_mrf_ena == 1'b1) begin
          if (mvm_mrf_weight_biasn == 3'b100) begin
               dataLable = 3'b011; //3 is COL-MAJOR
          end else 
		  if (mvm_mrf_weight_biasn == 3'b110) begin
               dataLable = 3'b101; // 5 is ROW-MAJOR
          end else begin
               dataLable = 3'b100; //4 is Bias
          end
     end
end

// Assigning MVM configuration fields
// When multiplication is in progress, take the value from the current
// instruction packet, otherwise take it from the top level. The purpose of
// doing this is so that value of these parameters do no change while the
// computations are in progress
always_comb begin
     if ((curr_state == MULT) || (curr_state == WAIT_FOR_MULT_END)) begin
          numGrpsVec_int = curr_inst_struct.numGrpsVec;
          numWeiPerDpu_int = curr_inst_struct.numWeiPerDpu;
     end else begin
          numGrpsVec_int = mvm_reg_if.numGrpsVec;
          numWeiPerDpu_int = mvm_reg_if.numWeiPerDpu;
     end
end

// Asserting mvm_done signal along with correct TIDs once the multiplication is
// done; This is to clear the scoreboard and to allow vector manager to send-in
// the new data for VRF and MRF

//9/1/23 clocking these signals for timing issues:
always_ff@ (posedge clk) begin
    mvm_exec_status.done <= ((curr_state == WAIT_FOR_MULT_END) && (next_state != WAIT_FOR_MULT_END));
    mvm_exec_status.tid1 <= curr_inst_struct.chk_tid1;
    mvm_exec_status.tid2 <= curr_inst_struct.chk_tid2;
    mvm_exec_status.tid3 <= curr_inst_struct.chk_tid3;
    mvm_exec_status.clr_sb_tid1 <= curr_inst_struct.clr_sb_chk_tid1;
    mvm_exec_status.clr_sb_tid2 <= curr_inst_struct.clr_sb_chk_tid2;
    mvm_exec_status.clr_sb_tid3 <= curr_inst_struct.clr_sb_chk_tid3;
end
assign doubleBuffOp = curr_inst_struct.weightLoadMSB;
assign doubleBuffLoad = mvm_mrf_MSB;

// VRF Read interface controller
assign mvm_vrf_web = 'b0;

// VRF Read address generator
// Holding the same read address for numWeiPerDpu cycles as a way to hold the
// same data for that long. This is based on DPU requirements
always_ff @ (posedge clk) begin
     if (!resetn) begin
          numWeiPerDpu_cntr <= 'b0;
     end else begin
          if (mvm_vrf_enb[0] || mvm_vrf_enb[NUM_ROWS-1]) begin
               if (numWeiPerDpu_cntr == numWeiPerDpu_int-1) begin
                    numWeiPerDpu_cntr <= 'b0;
               end else begin
                    numWeiPerDpu_cntr <= numWeiPerDpu_cntr + 1;
               end
          end
     end
end

generate
    for(genvar i = 0; i < NUM_ROWS; i++) begin : mvm_vrf_read_logic
        
        assign mvm_vrf_enb[i] = read_vrf[i] && wr_ofifo_ready; // Blocking using ready to put back-pressure from output fifo
    
        always_ff @ (posedge clk) begin
            if (!resetn) begin
                mvm_vrf_raddr[i] <= 'b0;
            end else begin
                if (!mvm_vrf_enb[0] && !mvm_vrf_enb[NUM_ROWS-1]) //if we have not started and are not near the end of the proccessing
                    mvm_vrf_raddr[i] <= new_inst_struct.mvm_vrf_offset; //load all default offsets
                else begin
                    if (numWeiPerDpu_cntr == numWeiPerDpu_int-1 && mvm_vrf_enb[i]) begin //if the count has expired and this vrf has already started
                            mvm_vrf_raddr[i] <= mvm_vrf_raddr[i] + 1;
                    end
                end
            end
        end
    end 
endgenerate 


////////////////////////////////
// VRF
////////////////////////////////
generate
    for(genvar i = 0; i < NUM_ROWS; i++) begin : mvm_vrf_inst
    
        always_ff@(posedge clk) begin
            mvm_vrf_waddr_reg[i] <= mvm_vrf_ramWr[i].waddr;
            mvm_vrf_wdin_reg[i] <= mvm_vrf_ramWr[i].wdata;
            if(!resetn) begin
               mvm_vrf_ena_reg[i] <= 0;
               mvm_vrf_wea_reg[i] <= 0;
            end 
            else begin
               mvm_vrf_ena_reg[i] <= mvm_vrf_ramWr[i].ena;
               mvm_vrf_wea_reg[i] <= mvm_vrf_ramWr[i].wea;
            end
        end
 
xpm_memory_sdpram #(
     .ADDR_WIDTH_A($clog2(MVM_VRF_DEPTH)),  
     .ADDR_WIDTH_B($clog2(MVM_VRF_DEPTH)),  
     .BYTE_WRITE_WIDTH_A(M*DATA_WIDTH),  
     .MEMORY_PRIMITIVE("auto"),      
     .MEMORY_SIZE(MVM_VRF_DEPTH*M*DATA_WIDTH),    
     .READ_DATA_WIDTH_B(M*DATA_WIDTH),   
     .READ_LATENCY_B(0),      
     .WRITE_DATA_WIDTH_A(M*DATA_WIDTH)
)
i_mvm_vrf (
     .dbiterrb(),  
     .sbiterrb(),        
                   
     //PORT A connected with Tensor Manager interface  
     .clka(clk),    
     .ena(mvm_vrf_ena_reg[i]),  
     .wea(mvm_vrf_wea_reg[i]),        
     .addra(mvm_vrf_waddr_reg[i][$clog2(MVM_VRF_DEPTH)-1:0]), 
     .dina(mvm_vrf_wdin_reg[i]), 
     
     //PORT B connected with VV DPU array
     .clkb(clk),              
     .addrb(mvm_vrf_raddr[i][$clog2(MVM_VRF_DEPTH)-1:0]), 
     .doutb(mvm_vrf_rdata[i]),            
     .enb(mvm_vrf_enb[i]),     
                             
     .injectdbiterra(1'b0), 
     .injectsbiterra(1'b0),
     .regceb(1'b0),
     .rstb(!resetn),         
     .sleep(1'b0)  
);
    end 
endgenerate 

////////////////////////////////
// DPU Array wrapper
////////////////////////////////

generate
    for(genvar i = 0; i < NUM_ROWS; i++) begin : mvm_vrf_outputs
        assign dpu_Idatain_valid[i] = ((curr_state == MULT) || (curr_state == WAIT_FOR_MULT_END)) ? {M{mvm_vrf_enb[i]}} : {M{1'b0}};
        assign dpu_Idatain[i] =  mvm_vrf_rdata[i];
    end 
endgenerate 

assign dpu_Wdatain = (((dataLable == 3'b010) || (dataLable == 3'b011) || (dataLable == 3'b101) || (dataLable == 3'b100)) ? mvm_mrf_wdin : {M*DATA_WIDTH{1'b0}});
assign dpu_Wdatain_valid = (((dataLable == 3'b010) || (dataLable == 3'b011) || (dataLable == 3'b101) || (dataLable == 3'b100)) ? (mvm_mrf_wea && mvm_mrf_ena) : 1'b0);

DpuArrayTopWrapper iDpu (
     .clk                          (clk),
     .io_softrstn                  (resetn),
     .io_dataLable                 (dataLable),
     .io_doubleBuffLoad            (doubleBuffLoad),
     .io_doubleBuffOp              (doubleBuffOp),
     .io_dimConfig_numWeiPerDpu    (numWeiPerDpu_int),
     .io_dimConfig_numGrpsVec      (numGrpsVec_int),
     .io_dimConfig_numWeixnumGrps  (numWeixnumGrps_int),
     .io_WdataIn_valid              ({M{dpu_Wdatain_valid}}),
     .io_WdataIn_payload            (dpu_Wdatain),
     .io_IdataIn_valid              (dpu_Idatain_valid),
     .io_IdataIn_payload            (dpu_Idatain),
     .io_dataOut_valid             (wr_ofifo_valid_int),
     .io_dataOut_payload           (wr_ofifo_data)
);

assign wr_ofifo_valid = |wr_ofifo_valid_int;

// Output FIFO
datapath_fifo i_mvm_fifo (
     .s_aclk          (clk),      
     .s_aresetn       (resetn),  
     .s_axis_tvalid   (wr_ofifo_valid),  
     .s_axis_tready   (wr_ofifo_ready),  // To be used to block reads from VRF for mult
     .s_axis_tdata    (wr_ofifo_data),    
     .m_axis_tvalid   (mvm_ofifo_valid),  
     .m_axis_tready   (mvm_ofifo_ready),  
     .m_axis_tdata    (mvm_ofifo_data)    
);

endmodule
