module MsixController #(
	parameter numOfIntrs = 3
) (
	input   clk, resetn,
	//Msix Interface
	output  logic   [63:0]  msixAddress,
    output  logic   [31:0]  msixData,
    input           [3:0]   msixEnable,
    input                   msixFail, msixSent,
    output  logic           msixInt,
    input           [3:0]   msixMask,
    input           [7:0]   msixVfEnable,
    input           [7:0]   msixVfMask,
    //msix table interface: connnected to a bram
    output  logic           tableclk,
    output  logic           tablerst,
    output  logic   [31:0]  tableAddr,
    output  logic   [31:0]  tableDin,
    input           [31:0]  tableDout,
    output  logic           tableEn,
    output  logic           tableWe,
    //input interrupts, should be 1 pulse
    input           [numOfIntrs-1:0]    inputIntrs
);
	
    logic   [numOfIntrs-1:0]    syncInputIntrs;

	parameter	IDLE = 0;
	parameter	TRIG = 1;
    parameter   WAIT = 2;
    logic		[1:0]					state;
    logic       [1:0]               sendCounter;
    logic       [63:0]              msixAddrReg;

    //sync input interrupts
    genvar i;
    for (i = 0; i<numOfIntrs; i++) begin
        Synchronizer u_Synchronizer(
        	.clk(clk),
            .resetn(resetn),
			.currState(state),
            .in(inputIntrs[i]),
            .out(syncInputIntrs[i])
        );
    end

    logic   [31:0]    tableAddrLookUp    [2**(numOfIntrs-1):0];
    integer intr, tableEntry;
    initial begin
        for(intr = 1, tableEntry = 0; tableEntry <= (2**(numOfIntrs-1)); tableEntry++) begin
            if(tableEntry == 2**(intr-1)) begin
                tableAddrLookUp[tableEntry] = (intr - 1) * 16;
                intr += 1;
            end else
                tableAddrLookUp[tableEntry] = '0;
        end
    end
	
	//state machine to control interrupts triggering
    always_ff @( posedge clk ) begin : FSM
        if ( resetn == 0 ) begin
            state <= IDLE;
            msixAddress <= 0;
            msixData <= 0;
            msixInt <= 0;
            tableAddr <= 0;
            tableEn <= 0;
            sendCounter <= 0;
        end else begin
            case(state)
                IDLE: begin
                    sendCounter <= 0;
                    msixInt <= 0;
                    if ( syncInputIntrs == 0 ) begin
                        state <= IDLE;
                    end else begin
                        state <= TRIG;
                        tableAddr <= tableAddrLookUp[syncInputIntrs];
                        tableEn <= 1;
                    end
                end 

                TRIG: begin 
                    case(sendCounter)
                        0: begin
                            msixAddress <= 0;
                            msixInt <= 0;
                            msixData <= 0;
                            msixAddrReg <= 32'd0;
                            tableEn <= 1;
                            tableAddr <= tableAddr + 4;
                            sendCounter <= sendCounter + 1;
                        end

                        1: begin
                            msixAddress <= 0;
                            msixInt <= 0;
                            msixData <= 0;
                            msixAddrReg <= {32'd0, tableDout} + msixAddrReg;
                            tableEn <= 1;
                            tableAddr <= tableAddr + 4;
                            sendCounter <= sendCounter + 1;
                        end

                        2: begin
                            msixAddress <= 0;
                            msixData <= 0;
                            msixInt <= 0;
                            msixAddrReg <= {tableDout, 32'd0} + msixAddrReg;
                            tableEn <= 0;
                            tableAddr <= 0;
                            sendCounter <= sendCounter + 1;
                        end
                        
                        3: begin
                            msixAddress <= msixAddrReg;
                            msixData <= tableDout;
                            msixInt <= 1;
                            tableEn <= 0;
                            tableAddr <= 0;
                            sendCounter <= 0;
                            state <= WAIT;
                        end
                    endcase
                end

                WAIT: begin
                    msixInt <= 0;
                    if(msixSent == 1) begin
                        state <= IDLE;
                        msixAddress <= 0;
                        msixData <= 0;
                    end
                end

                default: begin
                    state <= IDLE;
                    msixAddress <= 0;
                    msixData <= 0;
                    msixInt <= 0;
                    tableAddr <= 0;
                    tableEn <= 0;
                    sendCounter <= 0;
                end
            endcase
        end
    end
    
    //unused outputs
    assign tableDin = 0;
    assign tableWe = 0;
    assign tableclk = clk;
    assign tablerst = ~resetn;

endmodule
