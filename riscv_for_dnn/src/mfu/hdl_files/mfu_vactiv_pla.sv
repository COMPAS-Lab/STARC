import main_pkg::*;

module mfu_vactiv_pla #(
    parameter DATA_WIDTH = 32,
    parameter N = 8,
    parameter FP_LEQ_LATENCY = 3,
    parameter FP_MULT_LATENCY = 7,
    parameter MAX_SEGMENTS = 16
) (
    input clk,
    input reset,

    // parameters from wrapper
    input logic params_valid, 
    input logic [N*DATA_WIDTH-1:0] params_data,

    // input
    input [N*DATA_WIDTH - 1:0] dataIn,
    input dataIn_valid,
    output dataIn_ready,

    output params_ready, // for matrix b from BRAM

    // output
    output [N*DATA_WIDTH - 1:0] dataOut,
    output dataOut_valid,
    input dataOut_ready,

    // control signal
    input load_params,
    input [1:0] operation_mode
);
    localparam MODE_NOP  = 2'b00;
    localparam MODE_ADD  = 2'b01;
    localparam MODE_MULT = 2'b10;
    localparam MODE_PLA  = 2'b11;

    // state
    enum {IDLE, LOADING, READY, CALCULATING} state, next_state;

    // Loading Counters
    // pointer point to register to write
    logic [$clog2(MAX_SEGMENTS):0] load_ptr;

    // Track if parameters are currently valid in memory
    logic params_loaded;

    always_ff @(posedge clk) begin
        if (reset) begin
            params_loaded <= 1'b0;
        end
        else if (state == LOADING && next_state == READY) begin
            // Set once we transition out of LOADING
            params_loaded <= 1'b1;
        end 
    end

    // state register 
    always_ff @( posedge clk ) begin
        if (reset == 1) begin
            state <= IDLE;
        end
        else begin
            state <= next_state;
        end
    end

    // next state logic
    always_comb begin
        case (state)
            IDLE: begin
                if (load_params == 1) begin
                    if (operation_mode == MODE_PLA && !params_loaded) begin
                        next_state = LOADING;
                    end
                    else begin
                        next_state = READY; // skip loading parameters for ADD/MULT or cached PLA
                    end
                end
                else begin
                    next_state = IDLE;
                end 
            end

            LOADING: begin
                // Do not leave LOADING until all 16 parameter segments are fetched
                if (load_ptr >= MAX_SEGMENTS) begin
                    next_state = READY;
                end
                else begin
                    next_state = LOADING;
                end
            end

            READY: begin
                // Priority 1: Check for new PLA parameters
                if (load_params == 1 && operation_mode == MODE_PLA && !params_loaded) begin
                    next_state = LOADING;
                end
                // Priority 2: Process data
                else if (dataIn_valid == 1) begin
                    next_state = CALCULATING;
                end
                else begin
                    next_state = READY;
                end
            end

            CALCULATING: begin
                // Priority 1: Check for new PLA parameters
                if (load_params == 1 && operation_mode == MODE_PLA && !params_loaded) begin
                    next_state = LOADING;
                end
                // Priority 2: Process data
                else if (dataIn_valid == 0) begin
                    next_state = READY;
                end
                else begin
                    next_state = CALCULATING;
                end
            end

            default: next_state = IDLE;
        endcase
    end

    // Stage # 1 Parameters loading
    logic [DATA_WIDTH - 1:0] weight [MAX_SEGMENTS - 1:0];
    logic [DATA_WIDTH - 1:0] bias [MAX_SEGMENTS - 1:0];
    logic [DATA_WIDTH - 1:0] x_start [MAX_SEGMENTS - 1:0];
    logic [DATA_WIDTH - 1:0] x_end [MAX_SEGMENTS - 1:0];

    // Loading data 
    // Assign the parameters
    always_ff @( posedge clk ) begin
        if (reset == 1 || (operation_mode == MODE_PLA && state != LOADING && next_state == LOADING)) begin
            load_ptr <= 0;
        end

        // Load parameters 2 segments at the time
        else if (state == LOADING && params_valid == 1) begin
            if (load_ptr < MAX_SEGMENTS) begin

                // Segment n
                weight[load_ptr]  <= params_data[DATA_WIDTH - 1:0];
                bias[load_ptr]    <= params_data[2*DATA_WIDTH - 1:DATA_WIDTH];
                x_start[load_ptr] <= params_data[3*DATA_WIDTH - 1:2*DATA_WIDTH];
                x_end[load_ptr]   <= params_data[4*DATA_WIDTH - 1:3*DATA_WIDTH];

                // Segment n + 1
                weight[load_ptr + 1]  <= params_data[5*DATA_WIDTH - 1:4*DATA_WIDTH];
                bias[load_ptr + 1]    <= params_data[6*DATA_WIDTH - 1:5*DATA_WIDTH];
                x_start[load_ptr + 1] <= params_data[7*DATA_WIDTH - 1:6*DATA_WIDTH];
                x_end[load_ptr + 1]   <= params_data[8*DATA_WIDTH - 1:7*DATA_WIDTH];

                // increment by 2
                load_ptr <= load_ptr + 2;
            end
        end

    end

    // check if parameters are loaded
    logic ready_to_cal;
    assign ready_to_cal = (state == READY || state == CALCULATING);

    // check valid segment
    logic [$clog2(MAX_SEGMENTS+1)-1:0] segment_count_n;
    
    always_comb begin
        segment_count_n = 0;
        for (int i = 0; i < MAX_SEGMENTS; i++) begin
            if (x_start[i] != 0 || x_end[i] != 0) begin
                segment_count_n += 1;
            end
        end
    end

    // check if it is mode PLA
    logic is_mode_pla;
    assign is_mode_pla = (operation_mode == MODE_PLA) ? 1 : 0;

    // Pararelle Math Lane
    generate
        // N elements in vector input
        for (genvar n = 0; n < N; n++) begin : vector_lanes
            // Slice input
            logic [DATA_WIDTH-1:0] lane_dataInA;
            logic [DATA_WIDTH-1:0] lane_dataInB;
            // Lane 0 gets bits [31:0], Lane 1 gets [63:32], etc.
            assign lane_dataInA = dataIn[DATA_WIDTH*(n+1)-1 -: DATA_WIDTH];
            assign lane_dataInB = params_data[DATA_WIDTH*(n+1)-1 -: DATA_WIDTH];

            // Safe read en drive by comparator
            logic [MAX_SEGMENTS:0] linecmp_ready; 
            logic safe_read_en;
            
            // FIFO#1 data Input FIFO
            logic [DATA_WIDTH-1:0] lane_dataInA_ofifo;
            logic leq_ready;
            logic passthru_dataIn_empty;
            logic passthru_dataIn_full;

            // ready signal
            logic mul_in_ready_a;
            logic mul_in_ready_b;
            logic add_in_ready_a;
            logic add_in_ready_b;

            assign leq_ready = mul_in_ready_a;

            logic lane_dataIn_ready;
            logic lane_params_ready;

            // signal for Multiplication buffer
            logic passthru_mulIn_full;

            always_comb begin
                if (operation_mode == MODE_PLA) begin
                    lane_dataIn_ready = !(passthru_dataIn_full || passthru_mulIn_full);
                    lane_params_ready = 1'b1;
                end
                else if (operation_mode == MODE_ADD) begin
                    lane_dataIn_ready = add_in_ready_a;
                    lane_params_ready = add_in_ready_b;
                end
                else if (operation_mode == MODE_MULT) begin
                    lane_dataIn_ready = mul_in_ready_a;
                    lane_params_ready = mul_in_ready_b;
                end
                // MODE NOP
                else begin
                    lane_dataIn_ready = 1'b1;
                    lane_params_ready = 1'b1;
                end
            end

            if (n == 0) begin
                assign dataIn_ready = lane_dataIn_ready;
                assign params_ready = lane_params_ready;
            end

            assign safe_read_en = ready_to_cal & linecmp_ready[0] & (!passthru_dataIn_empty);

            // FIFO data input
            dataFifo_32bit_256deep passthru_dataInA(
                .din(lane_dataInA),
                .wr_en(dataIn_valid & lane_dataIn_ready & is_mode_pla),
                .full(passthru_dataIn_full),
                .dout(lane_dataInA_ofifo),
                .empty(passthru_dataIn_empty),
                .rd_en(safe_read_en),
                .clk(clk)
            );

            // Stage # 2 Segment comparison

            logic [DATA_WIDTH-1:0] leq_input_data;
            logic leq_input_valid;

            always_comb begin
                if (operation_mode == MODE_PLA) begin
                    leq_input_data = lane_dataInA_ofifo;
                    leq_input_valid = (ready_to_cal & !passthru_dataIn_empty);
                end
                else begin
                    // Turn off segmenbt selection
                    leq_input_data = 0;
                    leq_input_valid = 1'b0;
                end
            end

            // input segment comparison
            // segment comparison result
            logic [MAX_SEGMENTS-1:0] is_in_segment;
            logic [DATA_WIDTH-1:0] data_in_comp;
            
            // new version signal
            logic [MAX_SEGMENTS:0] is_less_than_equal;
            
            // Comparator valid signal
            logic [MAX_SEGMENTS:0] leq_result_valid;
            logic check_segment_valid;

            for (genvar i = 0; i < MAX_SEGMENTS+1; i++) begin : leq_loop
                logic leq_result;
                logic [DATA_WIDTH-1:0] boundary_point;

                if (i == 0) begin
                    assign boundary_point = x_start[0];
                end
                else begin
                    assign boundary_point = x_end[i-1];
                end

                leqfp32_act linecmp (
                    .s_axis_a_tdata        (leq_input_data),
                    .s_axis_a_tvalid       (leq_input_valid),
                    .s_axis_a_tready       (linecmp_ready[i]),
                    .s_axis_b_tdata        (boundary_point),
                    .s_axis_b_tvalid       (ready_to_cal & !passthru_dataIn_empty),
                    .s_axis_b_tready       (),
                    .m_axis_result_tvalid  (leq_result_valid[i]),
                    .m_axis_result_tready  (leq_ready),
                    .m_axis_result_tdata   (leq_result),
                    .aclk                  (clk)
                );

                assign is_less_than_equal[i] = leq_result;
            end

            assign check_segment_valid = leq_result_valid[0]; // assign one of leq_result_valid

            // determine the segment input belongs to
            // Identify the index of the last valid segment
            logic [$clog2(MAX_SEGMENTS)-1:0] last_valid_idx;
            assign last_valid_idx = segment_count_n - 1; 
            
            // Check if input is above the upper limit of the *current* N
            logic input_is_above_max;
            assign input_is_above_max = !is_less_than_equal[segment_count_n];

            // Comparison
            for (genvar i = 0; i < MAX_SEGMENTS; i++) begin : match_loop
                // A. The standard range check: start < x <= end
                logic match_normal;
                assign match_normal = !is_less_than_equal[i] && is_less_than_equal[i+1];
                    
                // B. Check if input is below the lower limit
                if (i == 0) begin
                    assign is_in_segment[i] = match_normal || is_less_than_equal[0];
                end
                else begin
                    // Logic for all other segments:
                    // 1. Is this index 'i' the last valid one?
                    logic is_last;
                    assign is_last = (i == last_valid_idx);
    
                    // 2. Is this index valid at all?
                    logic is_valid;
                    assign is_valid = (i < segment_count_n);
                        
                    // 3. Final Assignment
                    //   - It is a valid index and (normally match or greater than the upper limit)
                    assign is_in_segment[i] = is_valid && (match_normal || (is_last && input_is_above_max));
                end
            end

            // Pipeline after comparator
            logic [MAX_SEGMENTS-1:0] is_in_segment_reg;
            logic check_segment_valid_reg;

            always_ff @( posedge clk ) begin
                if (reset == 1) begin
                    is_in_segment_reg <= 0;
                    check_segment_valid_reg <= 1'b0;
                end
                else if (leq_ready) begin
                    is_in_segment_reg <= is_in_segment;
                    check_segment_valid_reg <= check_segment_valid;
                end
            end

            // Stage # 3 Parameters selection
            logic [DATA_WIDTH-1:0] selected_weight;
            logic [DATA_WIDTH-1:0] selected_bias;
            
            always_comb begin
                // set default value to 0
                selected_weight = 0;
                selected_bias = 0;
                
                for (int i = 0; i < MAX_SEGMENTS; i++) begin
                    if (is_in_segment_reg[i]) begin
                        selected_weight = weight[i];
                        selected_bias = bias[i];
                    end
                end
            end

            // Stage # 4 Calculation y = ax +b
            logic [DATA_WIDTH-1:0] mul_out; // ax
            
            // FIFO#2: Buffer for Multiplication 
            logic [DATA_WIDTH-1:0] dataIn_mul_fifo;
            
            dataFifo_32bit_256deep passthru_mulIn(
                .din(lane_dataInA),
                .wr_en(dataIn_valid & lane_dataIn_ready & is_mode_pla),
                .full(passthru_mulIn_full),
                .dout(dataIn_mul_fifo),
                .empty(),
                .rd_en(leq_ready & check_segment_valid_reg),
                .clk(clk)
            );

            // FIFO#3: Buffer Selected Bias 
            logic [DATA_WIDTH-1:0] bias_from_fifo;
            logic mul_out_valid;
            logic mul_out_ready;

            assign mul_out_ready = add_in_ready_a;
            
            logic [DATA_WIDTH-1:0] addin_latency_passthru;
            logic addin_passthru_en;
            dataFifo_32bit_256deep passthru_addIn(
                .din(selected_bias),
                .wr_en(check_segment_valid_reg && leq_ready),
                .full(),
                .dout(bias_from_fifo),
                .empty(),
                .rd_en(mul_out_valid && mul_out_ready),
                .clk(clk)
            );

            // MUX to select mul/add input for each mode
            logic [DATA_WIDTH-1:0] mult_input_a;
            logic [DATA_WIDTH-1:0] mult_input_b;
            logic [DATA_WIDTH-1:0] add_input_a;
            logic [DATA_WIDTH-1:0] add_input_b;

            // Multiplier input
            always_comb begin
                if (operation_mode == MODE_PLA) begin
                    mult_input_a = dataIn_mul_fifo;
                    mult_input_b = selected_weight;
                end
                else if (operation_mode == MODE_MULT) begin
                    mult_input_a = lane_dataInA;
                    mult_input_b = lane_dataInB;
                end
                else if (operation_mode == MODE_ADD) begin
                    mult_input_a = 0;
                    mult_input_b = 0;
                end
                // MODE NOP
                else begin
                    mult_input_a = 0;
                    mult_input_b = 0;
                end
            end
            
            // Adder input
            always_comb begin
                if (operation_mode == MODE_PLA) begin
                    add_input_a = mul_out;
                    add_input_b = bias_from_fifo;
                end
                else if (operation_mode == MODE_ADD) begin
                    add_input_a = lane_dataInA;
                    add_input_b = lane_dataInB;
                end
                else if (operation_mode == MODE_MULT) begin
                    add_input_a = mul_out;
                    add_input_b = 0;
                end
                // MODE NOP
                else begin
                    add_input_a = 0;
                    add_input_b = 0;
                end
            end

            // MUX for valid signal
            logic mul_in_valid_a;
            logic mul_in_valid_b;
            logic add_in_valid_a;
            logic add_in_valid_b;

            always_comb begin
                if (operation_mode == MODE_PLA) begin
                    mul_in_valid_a = check_segment_valid_reg;
                    mul_in_valid_b = check_segment_valid_reg;
                    add_in_valid_a = mul_out_valid;
                    add_in_valid_b = mul_out_valid;
                end
                else if (operation_mode == MODE_MULT) begin
                    mul_in_valid_a = dataIn_valid;
                    mul_in_valid_b = params_valid;
                    add_in_valid_a = mul_out_valid;
                    add_in_valid_b = mul_out_valid;
                end
                else if (operation_mode == MODE_ADD) begin
                    mul_in_valid_a = 1'b0; // don't need multiplier for addition
                    mul_in_valid_b = 1'b0;
                    add_in_valid_a = dataIn_valid;
                    add_in_valid_b = params_valid;
                end
                // MODE NOP
                else begin
                    mul_in_valid_a = 1'b0; 
                    mul_in_valid_b = 1'b0;
                    add_in_valid_a = 1'b0;
                    add_in_valid_b = 1'b0;
                end
            end

            mfu_mult mul(
                .s_axis_a_tdata        (mult_input_a),
                .s_axis_a_tvalid       (mul_in_valid_a),
                .s_axis_a_tready       (mul_in_ready_a),
                .s_axis_b_tdata        (mult_input_b),
                .s_axis_b_tvalid       (mul_in_valid_b),
                .s_axis_b_tready       (mul_in_ready_b),
                .m_axis_result_tdata   (mul_out),
                .m_axis_result_tvalid  (mul_out_valid),
                .m_axis_result_tready  (mul_out_ready),
                .aclk                  (clk), 
                .aresetn               (!reset)
            );

            logic lane_dataOut_valid;
            
            mfu_add add(
                .s_axis_a_tdata        (add_input_a),
                .s_axis_a_tvalid       (add_in_valid_a),
                .s_axis_a_tready       (add_in_ready_a),
                .s_axis_b_tdata        (add_input_b),
                .s_axis_b_tvalid       (add_in_valid_b),
                .s_axis_b_tready       (add_in_ready_b),
                .m_axis_result_tdata   (dataOut[DATA_WIDTH*(n+1)-1 -: DATA_WIDTH]),
                .m_axis_result_tvalid  (lane_dataOut_valid),
                .m_axis_result_tready  (dataOut_ready),
                .aclk                  (clk), 
                .aresetn               (!reset)
            );

            if (n == 0) begin
                assign dataOut_valid = lane_dataOut_valid;
            end

        end
    endgenerate
    
endmodule