//Vector Activation Unit
//`include "main_pkg.sv"
import main_pkg::*;

module mfu_vactiv(
    input clk,
    input rstn,
    
    //Instruction / Runtime Configuration
    input en,
    input [1:0] activ_sel,
    input [MAX_VRF_DEPTH_SIZE - 1:0] vrf_offset,
    input [$clog2(MAX_V_SIZE)-1:0] v_size,

    // VRF interface align with mfu_vadd
    input vrf_ena, // enable memory in the add example there are 2 memories
    input vrf_wea, // write enable
    input [MAX_VRF_DEPTH_SIZE - 1:0] vrf_waddr,
    input [N*DATA_WIDTH - 1:0] vrf_wdin, 
    
    //Input FIFO write interface
    input ififo_ivalid,
    input [N*DATA_WIDTH - 1:0] ififo_idata,
    output ififo_iready,

    //Output FIFO write interface
    output ofifo_ivalid,
    output logic [N*DATA_WIDTH - 1:0] ofifo_idata,
    input ofifo_iready,

    // Operation mode input
    input [1:0] mfu_op_sel
    );
    // Expected signal from MFU
    localparam MODE_NOP  = 2'b00;
    localparam MODE_ADD  = 2'b01;
    localparam MODE_MULT = 2'b10;
    localparam MODE_PLA  = 2'b11;

    // BRAM
    logic [N*DATA_WIDTH - 1:0] vrf_rdout;
    logic [MAX_VRF_DEPTH_SIZE - 1:0] vrf_raddr;
    logic vrf_enb;

    logic load_params;
    
    // Input FIFO to align with VADD and VMULT
    logic ififo_ovalid;
    logic [N*DATA_WIDTH-1:0] ififo_odata;
    logic ififo_oready;

    logic [1:0] operation_mode;

    always_comb begin
        case (mfu_op_sel)
            2'b01: begin
                operation_mode = MODE_MULT;
            end
            2'b10: begin
                operation_mode = MODE_ADD;
            end
            2'b11: begin
                operation_mode = MODE_PLA;
            end
            default: begin
                operation_mode = MODE_NOP;
            end 
        endcase
    end

    datapath_fifo mfu_unified_ififo (
        .s_aclk(clk),
        .s_aresetn(rstn),
        .s_axis_tvalid(ififo_ivalid),
        .s_axis_tready(ififo_iready),
        .s_axis_tdata(ififo_idata),
        .m_axis_tvalid(ififo_ovalid),
        .m_axis_tready(ififo_oready),
        .m_axis_tdata(ififo_odata)  
    );

    //VRF file
    xpm_memory_sdpram #(
       .ADDR_WIDTH_A($clog2(MFU_ADD_VRF_DEPTH)),  
       .ADDR_WIDTH_B($clog2(MFU_ADD_VRF_DEPTH)),  
       .BYTE_WRITE_WIDTH_A(N*DATA_WIDTH),  
       .MEMORY_PRIMITIVE("auto"),      
       .MEMORY_SIZE(MFU_ADD_VRF_DEPTH*N*DATA_WIDTH),    
       .READ_DATA_WIDTH_B(N*DATA_WIDTH),   
       .READ_LATENCY_B(VRF_RD_LATENCY),      
       .WRITE_DATA_WIDTH_A(N*DATA_WIDTH)
    )
    mfu_vactiv_vrf (
       .dbiterrb(),  
       .sbiterrb(),        
                     
       //PORT A connected with Tensor Manager interface       
       .clka(clk),    
       .ena(vrf_ena),  
       .wea(vrf_wea),        
       .addra(vrf_waddr[$clog2(MFU_ADD_VRF_DEPTH)-1:0]), 
       .dina(vrf_wdin), 

       //PORT B connected with VV ADDITION read register file interface       
       .clkb(clk),              
       .addrb(vrf_raddr[$clog2(MFU_ADD_VRF_DEPTH)-1:0]), 
       .doutb(vrf_rdout),            
       .enb(vrf_enb),     
                               
       .injectdbiterra(1'b0), 
       .injectsbiterra(1'b0),
       .regceb(1'b0),
       .rstb(~rstn),         
       .sleep(1'b0)  
    );

    // FSM to stream data for VADD/VMULT
    enum {IDLE, VALID, ADDR_INCR, DONE} state, next_state;
    
    logic reload_valid_dly_cntr;
    logic stream_vrf_valid;
    logic vrf_enb_dis;
    logic [1:0] valid_gen_dly_cntr;
    logic pla_ready_in;
    logic pla_params_ready;

    // State register
    always_ff @( posedge clk ) begin
        if (rstn == 0) begin
            state <= IDLE;
        end
        else begin
            state <= next_state;
        end
    end

    // Next state logic
    always_comb begin
        case (state)
            IDLE: begin
                if (en == 1'b1 && valid_gen_dly_cntr == 'd1) begin
                    next_state = VALID;
                end
                else begin
                    next_state = IDLE;
                end
            end
            VALID: begin
                if ((vrf_raddr - vrf_offset == v_size - 1) && pla_params_ready) begin
                    next_state = DONE;
                end
                else if (pla_params_ready) begin
                    next_state = ADDR_INCR;
                end
                else begin
                    next_state = VALID;
                end
            end
            ADDR_INCR: begin
                if (valid_gen_dly_cntr == 'd1) begin
                    next_state = VALID;
                end
                else begin
                    next_state = ADDR_INCR;
                end
            end
            DONE: begin
                if (!en) begin
                    next_state = IDLE;
                end
                else begin
                    next_state = DONE;
                end
            end
            default: next_state = IDLE;
        endcase
    end

    always_comb begin
        reload_valid_dly_cntr = 1'b0;
        stream_vrf_valid = 1'b0;
        vrf_enb_dis = 1'b0;
        case (state)
            IDLE: begin
                if (en) begin
                    reload_valid_dly_cntr = 1'b0;
                end
            end
            VALID: begin
                stream_vrf_valid = 1'b1;
                reload_valid_dly_cntr = 1'b1;
            end
            ADDR_INCR: begin
                stream_vrf_valid = 1'b0;
            end
            DONE: begin
                vrf_enb_dis = 1'b1;
            end
        endcase
    end

    // Register to fetch and send (PLA) or stream (VADD, VMULT)
    always_ff @( posedge clk ) begin
        if (rstn == 0) begin
            vrf_raddr <= 0;
            valid_gen_dly_cntr <= VRF_RD_LATENCY;
        end
        else begin
            // Latency counter
            if ((state == IDLE) && en) begin
                valid_gen_dly_cntr <= VRF_RD_LATENCY;
            end
            else if (reload_valid_dly_cntr == 1) begin
                valid_gen_dly_cntr <= VRF_RD_LATENCY;
            end
            else if (valid_gen_dly_cntr > 1) begin
                valid_gen_dly_cntr <= valid_gen_dly_cntr - 1;
            end

            // Address counter
            if (en == 0) begin
                vrf_raddr <= vrf_offset;
            end
            else if ((stream_vrf_valid == 1) && (pla_params_ready == 1)) begin
                vrf_raddr <= vrf_raddr + 1;
            end
        end
    end

    // MUX for valid signal
    logic unified_params_valid;

    always_comb begin
        // Continuous BRAM stream for ALL modes
        vrf_enb = en && !vrf_enb_dis;
        unified_params_valid = stream_vrf_valid;

        // Generate the 1-cycle reset pulse for the PLA parameters
        if (operation_mode == MODE_PLA) begin
            load_params = (state == IDLE && en); 
        end
        else begin
            load_params = en;
        end
    end

    //-----------------------------------------------------
    // DESIGN: PLA Engine Array
    //-----------------------------------------------------

    mfu_vactiv_pla #(
        .DATA_WIDTH(DATA_WIDTH),
        .N(N)
    ) pla_inst (
        .clk(clk),
        .reset(!rstn), 
        .dataIn(ififo_odata),
        .dataIn_valid(ififo_ovalid),
        .dataIn_ready(pla_ready_in),
        .dataOut(ofifo_idata),
        .dataOut_valid(ofifo_ivalid),
        .dataOut_ready(ofifo_iready),
        .params_valid(unified_params_valid),
        .params_data(vrf_rdout),
        .load_params(load_params),
        .params_ready(pla_params_ready),
        .operation_mode(operation_mode)
    );

    assign ififo_oready = pla_ready_in;

endmodule