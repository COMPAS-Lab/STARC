module Synchronizer (
    input           clk, resetn,
	input	[1:0]   currState,
    input           in,
    output  logic   out
);
    logic regIn;
    
    logic sync_reg0, sync_reg1;
    
    always_ff @( posedge clk ) begin
        if (resetn == 0) begin
            out <= 0;
            regIn <= 0;
            sync_reg0 <= 0;
            sync_reg1 <= 0;
        end else begin
            sync_reg0 <= in;
            sync_reg1 <= sync_reg0;
			if( currState == 0) begin
				regIn <= sync_reg1;
				out <= (regIn == 0) && (sync_reg1 == 1);
			end
        end
    end
endmodule
