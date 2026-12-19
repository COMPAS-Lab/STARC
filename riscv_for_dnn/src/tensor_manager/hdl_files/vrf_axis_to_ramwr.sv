//This module helps transforming the AXIS from AXIS interconnect in tensor manager to RAM WR interface for a destination REGISTER FILE

`define EN_REGISTER_SLICE   //Optional Register Slice

import main_pkg::*;

module vrf_axis_to_ramwr #( parameter DEST_ID = OOB_VRF, parameter DEST_ID2 = OOB_VRF, parameter USE_DEST_ID2 = 0)
(
     input clk,
     input rstn,

     //AXI4 Stream interface
     input  big_axi4s  axis_m2s,
     output logic axis_s2m_tready,
     
     //RAM WR interface
     output big_ramWr_intf ramWr_out,

     //Base addres from each new instruction from Top Level Decoder
     input sf_tm_inst_valid,
     input sf_tm_vectWr_config vWr_inst_packet,
     output baseAddr_fifo_s_ready,

     //To MVM for DEST_ID MVM_MRF: Weights vs Bias
     output [2:0] mvm_mrf_weight_biasn,
     output [0:0] mvm_mrf_MSB,

     //To ScoreBoard
     input all_rows_done 

);



//Signal and Declarations
logic                          baseAddr_fifo_s_valid;
logic [2:0]                     mvm_mrf_weight_biasn_reg;
logic [0:0]                     mvm_mrf_MSB_reg;
logic [MAX_VRF_DEPTH_SIZE+2:0]   baseAddr_fifo_s_data;
logic                          baseAddr_fifo_m_valid;
logic                          baseAddr_fifo_m_ready;
logic [MAX_VRF_DEPTH_SIZE+2:0]   baseAddr_fifo_m_data;
logic [MAX_VRF_DEPTH_SIZE-1:0] baseAddr;
logic [MAX_VRF_DEPTH_SIZE-1:0] addr_incr;
logic                          en_next_fetch, en_next_fetch_del;
big_ramWr_intf                     ramWr_out_int;
big_ramWr_intf                     ramWr_out_reg;
xfer_status                    xfer_done_int, xfer_done_reg;
logic                          tlast_del, tlast_pulse, first_valid;

//DATA FIFO to hold base address for each pending instruction
assign baseAddr_fifo_s_valid = (vWr_inst_packet.dest == DEST_ID) ? sf_tm_inst_valid : 1'b0; //mrf weights and bias same 3 LSBs for dest id 
assign baseAddr_fifo_s_data  = {vWr_inst_packet.mrf_weights, vWr_inst_packet.base_addr};    //msb 3 only for mrf weights destination

    tm_axis_ramwr_addr_fifo baseAddr_fifo (
       .s_aclk            (clk),      
       .s_aresetn         (rstn),  
       .s_axis_tvalid     (baseAddr_fifo_s_valid),  
       .s_axis_tready     (baseAddr_fifo_s_ready),  //Not Used, scoreboard will ensure no overflow
       .s_axis_tdata      ({{{16-$bits(baseAddr_fifo_s_data)}{1'b0}},baseAddr_fifo_s_data}),    
       .m_axis_tvalid     (baseAddr_fifo_m_valid),  
       .m_axis_tready     (baseAddr_fifo_m_ready),  
       .m_axis_tdata      (baseAddr_fifo_m_data)    
    );

assign baseAddr = baseAddr_fifo_m_data[MAX_VRF_DEPTH_SIZE-1:0];

//FSM to handle every new data transfer
typedef enum {IDLE, XFER, FETCH_NEXT, STALL} state;
state curr_state, next_state; 
// This module is different from big_axis_to_ramwr and axis_to_ramwr.
// this module uses STALL and waits for all_rows_done before fetching the next transfer.
// Adding the same DRAIN state here broke that row coordination.
always_comb begin
     case (curr_state)
          IDLE: begin
               if(baseAddr_fifo_m_valid) begin
                    next_state = XFER;
               end
               else begin
                    next_state = IDLE;
               end
          end
          
          XFER: begin  //State for data xfer, waits for tlast pulse signal
               if(tlast_pulse && all_rows_done) begin
                    next_state = FETCH_NEXT;
               end
               else if(tlast_pulse) begin
                    next_state = STALL;
               end
               else begin
                    next_state = XFER;
               end
          end
          
          STALL: begin //State for data xfer, waits for tlast pulse signal from other rows
               if(all_rows_done) begin
                    next_state = FETCH_NEXT;
               end
               else begin
                    next_state = STALL;
               end
          end
          
          FETCH_NEXT: begin  //Read Pointer in base Address FIFO incremented to get next valid base address
               if(baseAddr_fifo_m_valid) begin
                    next_state = XFER;
               end 
               else begin
                    next_state = IDLE;
               end
          end

     endcase
end

always_ff @(posedge clk) begin
     if(!rstn) begin
          curr_state        <= IDLE;
          en_next_fetch_del <= 1'b0;
          tlast_del         <= 1'b0;
          first_valid       <= 1'b1;
     end
     else begin
          curr_state        <= next_state;
          en_next_fetch_del <= en_next_fetch;
          if(first_valid && axis_m2s.tvalid) begin  //mitigates corner case where xfer size is just 1, IXC sends out X on tlast before that
            tlast_del       <= axis_m2s.tlast;
            first_valid     <= 1'b0;
          end
          else if(!first_valid)
            tlast_del       <= axis_m2s.tlast;
          
     end
end
assign tlast_pulse = axis_m2s.tlast && axis_m2s.tvalid;// && ~tlast_del;

always_comb begin
       axis_s2m_tready = 1'b0;
       en_next_fetch    = 1'b0;
       case(curr_state)
            IDLE: begin
                 if(baseAddr_fifo_m_valid) begin
                      axis_s2m_tready = 1'b1;
                 end
            end

            XFER: begin
                 axis_s2m_tready = 1'b1;
                 if(tlast_pulse && all_rows_done) begin
                      en_next_fetch = 1'b1;
                 end

            end
            
            STALL: begin
                 if(all_rows_done) begin
                      en_next_fetch = 1'b1;
                 end

            end

            FETCH_NEXT: begin
                 if(baseAddr_fifo_m_valid) begin
                      axis_s2m_tready = 1'b1;
                 end
            end

       endcase            
end

assign baseAddr_fifo_m_ready = en_next_fetch && ~en_next_fetch_del;

//Adder to Increment RAM WR ADDRESS
always_ff @(posedge clk) begin
     if(!rstn) begin
          addr_incr <= 'd0;
     end
     else begin
          if(tlast_pulse) begin
               addr_incr <= 'd0;
          end
          else if (axis_m2s.tvalid && axis_s2m_tready) begin
               addr_incr <= addr_incr + 'd1;
          end
     end
end

//RAM WR Interface
assign ramWr_out_int.waddr =  baseAddr + addr_incr; //addr_incr becomes 0 and new baseAddr gets loaded on posedge after tlast
assign ramWr_out_int.wea   =  axis_m2s.tvalid && axis_s2m_tready;
assign ramWr_out_int.ena   =  axis_m2s.tvalid && axis_s2m_tready;
assign ramWr_out_int.wdata =  axis_m2s.tdata;

//Optional Register Slice
`ifdef EN_REGISTER_SLICE
     always_ff@(posedge clk) begin
          if(!rstn) begin
               ramWr_out_reg <= '{'b0,'b0,'d0,'d0};
               xfer_done_reg <= '{'d0,'b0};
               mvm_mrf_weight_biasn_reg <= 0;
               mvm_mrf_MSB_reg <= 0;
          end 
          else begin
               ramWr_out_reg <= ramWr_out_int;
               xfer_done_reg <= xfer_done_int;
               mvm_mrf_MSB_reg <= baseAddr_fifo_m_data[0:0];
               mvm_mrf_weight_biasn_reg <= baseAddr_fifo_m_data[MAX_VRF_DEPTH_SIZE+2:MAX_VRF_DEPTH_SIZE];
          end
     end
     assign xfer_done_status = xfer_done_reg;
     assign ramWr_out        = ramWr_out_reg;
     assign mvm_mrf_MSB = mvm_mrf_MSB_reg;
     assign mvm_mrf_weight_biasn = mvm_mrf_weight_biasn_reg;
`else
     assign xfer_done_status = xfer_done_int;
     assign ramWr_out        = ramWr_out_int;
     assign mvm_mrf_MSB = baseAddr_fifo_m_data[0:0];
     assign mvm_mrf_weight_biasn = baseAddr_fifo_m_data[MAX_VRF_DEPTH_SIZE+2:MAX_VRF_DEPTH_SIZE];
`endif


endmodule