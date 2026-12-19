import main_pkg::*;

module scoreboard (
	input	clk,
	input	resetn,
	
	// From decoder
	input  [$clog2(MAX_TID_PENDING) - 1:0]	dec2sb_tid1,
	input  [$clog2(MAX_TID_PENDING) - 1:0]	dec2sb_tid2,
    input  [$clog2(MAX_TID_PENDING) - 1:0]	dec2sb_tid3,
	input  [OPCODE_SIZE-1:0]		dec2sb_opcode,
	input					dec2sb_set_pend_exec_tid1,
	input					dec2sb_set_pend_exec_tid2,
    input					dec2sb_set_pend_exec_tid3,

	// From Tensor manager
	input  xfer_status			vector_xfer_status [NUM_AXIS_IC_SLAVES-1:0],
	
	// From execution units
	(* MARK_DEBUG = "TRUE" *) input  exec_status			vector_exec_status [NUM_EXEC_UNITS-1:0],

	// To Decoder
	input [$clog2(MAX_TID_PENDING)-1:0]	dec2sb_chk_tid1, 
    input [$clog2(MAX_TID_PENDING)-1:0] 	dec2sb_chk_tid2,
    input [$clog2(MAX_TID_PENDING)-1:0] 	dec2sb_chk_tid3,
	output logic [1:NUM_SCOREBOARD_ENTRIES-1]	SB_flags,	
	output logic [1:NUM_SCOREBOARD_ENTRIES-1]	SB_xfer_flags,
	output logic        		sb_full,
    output logic        		sb_empty_n,
	output sb_entry				sb2dec_chk_tid1_data,
    output sb_entry				sb2dec_chk_tid3_data,
	output sb_entry				sb2dec_chk_tid2_data
);

sb_entry	sb_table [1:NUM_SCOREBOARD_ENTRIES-1];
(* MARK_DEBUG = "TRUE" *) logic		sb_table_xfer_busy[1:NUM_SCOREBOARD_ENTRIES-1];
(* MARK_DEBUG = "TRUE" *) logic		sb_table_pend_exec[1:NUM_SCOREBOARD_ENTRIES-1];

logic		set_pend_exec[1:NUM_SCOREBOARD_ENTRIES-1];
logic		clr_pend_exec[1:NUM_SCOREBOARD_ENTRIES-1];


///////////////////
// Logic to write the sb_table

always_comb begin
	for (int i=1; i < NUM_SCOREBOARD_ENTRIES; i++) begin
		sb_table[i] = {sb_table_xfer_busy[i], sb_table_pend_exec[i]};
		SB_flags[i] = sb_table_pend_exec[i];
		SB_xfer_flags[i] = sb_table_xfer_busy[i];
	end
end

///////////////////
// Logic to update xfer busy bits

always @ (posedge clk) begin
	if (!resetn) begin
		sb_table_xfer_busy <= '{default:1'b0};
	end else begin
		if (dec2sb_opcode == OPCODE_VWR)  // If new V_WR inst, initialise an entry in the SB
			sb_table_xfer_busy[dec2sb_tid1] <= 1'b1; 

		// de-assert xfer_busy bit once a particular transfer
		// has been done from TM/VRF
		for (int j=0; j < NUM_AXIS_IC_SLAVES; j++) begin
			if (vector_xfer_status[j].tlast == 1'b1) begin
				sb_table_xfer_busy[vector_xfer_status[j].tid] <= 1'b0;
			end
		end
	end
end

///////////////////
// Logic to update pend exec bits

// Decoding incr and decr pend_exec signals based on the inputs
always_comb begin
	set_pend_exec = '{default:1'b0};
	clr_pend_exec = '{default:1'b0};
	if (dec2sb_opcode == OPCODE_VWR) begin
		set_pend_exec[dec2sb_tid1] = dec2sb_set_pend_exec_tid1;
		// If tid1 and tid2 are different vectors, set the 2nd one too
		if (dec2sb_tid1 != dec2sb_tid2) begin
			set_pend_exec[dec2sb_tid2] = dec2sb_set_pend_exec_tid2;
		end
        if ((dec2sb_tid1 != dec2sb_tid3) && (dec2sb_tid2 != dec2sb_tid3)) begin
			set_pend_exec[dec2sb_tid3] = dec2sb_set_pend_exec_tid3;
		end
	end
	// Decrementing pending execs for a vector based on
	// input from execution units
	for (int k=0; k < NUM_EXEC_UNITS; k++) begin 
		if (vector_exec_status[k].done == 1'b1) begin
			if (vector_exec_status[k].clr_sb_tid1 == 1'b1)
				clr_pend_exec[vector_exec_status[k].tid1] = 1'b1;
			// if tid1 and tid2 are different vectors, clear the 2nd one too
			if (vector_exec_status[k].tid1 != vector_exec_status[k].tid2) begin
				if (vector_exec_status[k].clr_sb_tid2 == 1'b1)
					clr_pend_exec[vector_exec_status[k].tid2] = 1'b1;
			end
            if ((vector_exec_status[k].tid1 != vector_exec_status[k].tid3) && (vector_exec_status[k].tid2 != vector_exec_status[k].tid3)) begin
				if (vector_exec_status[k].clr_sb_tid3 == 1'b1)
					clr_pend_exec[vector_exec_status[k].tid3] = 1'b1;
			end
		end
	end
end

// Updating pend_exec values based on incr and decr signals in the
// clock cycle before the edge
always @ (posedge clk) begin
	if (!resetn) begin
		sb_table_pend_exec <= '{default:1'b0};
	end else begin
		for (int ii=1; ii < NUM_SCOREBOARD_ENTRIES; ii++) begin
			if (set_pend_exec[ii] && !clr_pend_exec[ii])
				sb_table_pend_exec[ii] <= 1'b1;
			if (!set_pend_exec[ii] && clr_pend_exec[ii])
				sb_table_pend_exec[ii] <= 1'b0;
		end
	end
end

///////////////////
// Logic to control sb_full
always_comb begin
sb_full = 1'b1;
sb_empty_n = 1'b0;
for(int  i = 1; i < NUM_SCOREBOARD_ENTRIES; i++) begin
     sb_full = sb_full && (sb_table_xfer_busy[i] || sb_table_pend_exec[i]); // AND'ing all elements of the unpacked array
     sb_empty_n = sb_empty_n || sb_table_pend_exec[i];
end
end
///////////////////
// Logic to drive sb2dec data

always_comb begin
	if (dec2sb_chk_tid1 == 'b0)
		sb2dec_chk_tid1_data = {1'b0, 1'b0};
	else
		sb2dec_chk_tid1_data = sb_table[dec2sb_chk_tid1];

	if (dec2sb_chk_tid2 == 'b0)
		sb2dec_chk_tid2_data = {1'b0, 1'b0};
	else
		sb2dec_chk_tid2_data = sb_table[dec2sb_chk_tid2];
        
    if (dec2sb_chk_tid3 == 'b0)
		sb2dec_chk_tid3_data = {1'b0, 1'b0};
	else
		sb2dec_chk_tid3_data = sb_table[dec2sb_chk_tid3];
end

endmodule
