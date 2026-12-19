//This modules uses V_WR instructions and converts data coming from MFU2 FIFO output to AXIS_M interface.
//AXIS_M acts as master for AXIS interconnect in Tensor Manager

import main_pkg::*;

module fifo_to_axism #(parameter SRC_ID = 0)
(
     input clk,
     input rstn,

     //AXI4 Stream interface
     output axi4s  axism_packet,
     input logic   axism_tready,
     
     //Base addres from each new instruction from Top Level Decoder
     input  sf_tm_inst_valid,
     input  sf_tm_vectWr_config vWr_inst_packet,
     output inst_fifo_ready,

     //FIFO interface
     input  mfu_fifo_valid,
     output mfu_fifo_ready,
     input [N*DATA_WIDTH-1:0] mfu_fifo_data

);

//--------------------------------------------------------------
//Signals and Declarations
//--------------------------------------------------------------
localparam INST_SIZE = $clog2(NUM_AXIS_IC_SLAVES) + $clog2(MAX_TID_PENDING) + MAX_VRF_DEPTH_SIZE;
logic inst_fifo_valid;
logic [INST_SIZE-1:0] inst_fifo_data;
logic [INST_SIZE-1:0] new_inst;
logic [INST_SIZE-1:0] curr_inst;
logic fetch, fetch_del;
logic tlast;
logic en_xfer;
logic [MAX_VRF_DEPTH_SIZE-1:0] xfer_cntr;
logic fetch_new_inst;

typedef struct packed {
          logic [$clog2(MAX_TID_PENDING)-1:0]     tid;
          logic [$clog2(NUM_AXIS_IC_SLAVES)-1:0]  tdest;                         
          logic [MAX_VRF_DEPTH_SIZE-1:0]          xfer_size;
} curr_inst_struct;
curr_inst_struct curr_inst_packet;

//--------------------------------------------------------------
//Instruction FIFO
//--------------------------------------------------------------
 assign inst_fifo_valid = (vWr_inst_packet.src == SRC_ID) ? sf_tm_inst_valid : 1'b0;  //only if V_WR instruction uses MFU FIFO as Master
 assign inst_fifo_data  = {vWr_inst_packet.tid, vWr_inst_packet.dest[$clog2(NUM_AXIS_IC_SLAVES)-1:0], vWr_inst_packet.xfer_size};

 axism_inst_fifo inst_fifo (
       .s_aclk            (clk),      
       .s_aresetn         (rstn),  
       .s_axis_tvalid     (inst_fifo_valid),  
       .s_axis_tready     (inst_fifo_ready),  
       .s_axis_tdata      ({{32-INST_SIZE{1'b0}},inst_fifo_data}),    
       .m_axis_tvalid     (new_inst_valid),  
       .m_axis_tready     (fetch_new_inst),  
       .m_axis_tdata      (new_inst)    
    );


//--------------------------------------------------------------
//FSM to load a new instruction and keep track of data transferred
//--------------------------------------------------------------
typedef enum {IDLE, XFER} fsm;
fsm next_state, curr_state;

always_comb begin
	case(curr_state)
		IDLE: begin
			if(new_inst_valid)
				next_state <= XFER;
			else
				next_state <= IDLE;
		end

		XFER:begin
			if(tlast && axism_tready)
				next_state <= IDLE;
			else
				next_state <= XFER;
		end
	endcase
end

always_ff @(posedge clk) begin
	if(!rstn) begin
		curr_state <= IDLE;
		xfer_cntr  <= 'd0;
		curr_inst  <= 'd0;
		fetch_del  <= 'd0;
	end
	else begin
		curr_state <= next_state;

		fetch_del <= fetch;

		if(fetch_new_inst)
			curr_inst <= new_inst;

		if(en_xfer && mfu_fifo_valid && axism_tready)
			xfer_cntr <= xfer_cntr + 'd1;
		else if (en_xfer == 'b0)
			xfer_cntr <= 'd0;
	end
end
assign  curr_inst_packet = curr_inst;  //repack into struct
assign  fetch_new_inst = fetch & ~fetch_del;

always_comb begin
	fetch           = 1'b0;
	en_xfer         = 1'b0;
        tlast           = 1'b0;
	case(curr_state)
		IDLE: begin
			if(new_inst_valid) 
				fetch = 1'b1;
		end
		XFER: begin
			en_xfer = 1'b1;
			
			if(mfu_fifo_valid && (xfer_cntr == curr_inst_packet.xfer_size -1))
				tlast = 1'b1;
		end	
	endcase
end

//--------------------------------------------------------------
//Creating AXI4 Master and data FIFO interface using FSM controls
//--------------------------------------------------------------
assign mfu_fifo_ready      = en_xfer ? axism_tready   : 1'b0;
assign axism_packet.tvalid = en_xfer ? mfu_fifo_valid : 1'b0;
assign axism_packet.tdata  = mfu_fifo_data;
assign axism_packet.tid    = curr_inst_packet.tid;
assign axism_packet.tdest  = curr_inst_packet.tdest;
assign axism_packet.tlast  = tlast; 

endmodule
