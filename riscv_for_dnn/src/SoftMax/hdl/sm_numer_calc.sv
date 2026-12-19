
//Softmax Unit

import main_pkg::*;

module sm_numer_calc #(
    parameter ROW_COUNT = 20)
   (

    input                                    clk,
    input                                    rstn,
    
    //Input FIFO read interface
    input                                    num_valid,
    output                                   num_rdy,
    input  [N*DATA_WIDTH - 1 : 0]            ififo_data,   
    
   //MAX FIFO read interface
    input logic                             imax_valid,
    input logic [DATA_WIDTH - 1 : 0]        imax_value,
    output                                  imax_ready,
    
    //DENOM FIFO read interface
    input logic                             iden_valid,
    input logic [DATA_WIDTH - 1 : 0]        iden_value,
    output                                  iden_ready,
    
    input  [$clog2(MAX_V_SIZE)-1:0]          v_size, 

    //Output FIFO read interface
    output logic                             rd_ofifo_valid,
    output logic [N*DATA_WIDTH - 1 : 0]      rd_ofifo_data,
    input                                    rd_ofifo_ready

    );

    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //Signals and Declarations
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++   
    logic [$clog2(MAX_V_SIZE)-1:0]          outer_ip_count;
    logic [$clog2(ROW_COUNT)-1:0]           inner_ip_count;
    logic [$clog2(MAX_V_SIZE)-1:0]          v_size_latched;
    
    logic [ROW_COUNT-1:0][DATA_WIDTH-1:0]      maximum, denominator;
    logic [DATA_WIDTH-1:0]                 max_live, denom_live, log_live;
    logic [N-1:0][DATA_WIDTH-1:0]      difference_max, difference_max_dly, difference_log;
    logic [N-1:0]                    difference_max_valid, difference_log_valid, exponential_valid;
    
    logic                          log_valid, den_fresh, difference_max_valid_dly;

    generate
        if(DATA_WIDTH == 32) begin  : XIL_NUMER_MAX_FIFO
        
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //Difference (MAX) //delay this output to account for the extra clock in LOG
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    assign max_live = (outer_ip_count == v_size_latched) ? imax_value : maximum[inner_ip_count]; //on the first loop, take the live values
    for(genvar j = 0; j < N; j++) begin : DIFF_MAX_Num
        FP32_ADD_WRAP difference_max_calc(
            .aclk(clk),
            .aresetn(rstn), 
            .s_axis_a_tdata(ififo_data[(N-j)*DATA_WIDTH-1:(N-j-1)*DATA_WIDTH]),
            .s_axis_a_tvalid(num_valid && num_rdy),
            .s_axis_a_tready(),
            .s_axis_b_tdata(max_live^32'h80000000),
            .s_axis_b_tvalid(num_valid && num_rdy),
            .s_axis_b_tready(),
            .m_axis_result_tdata(difference_max[N-j-1]),
            .m_axis_result_tvalid(difference_max_valid[j]),
            .m_axis_result_tready(1'd1)
    );
    end
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //Logarithm //Make sure this is the same latency as Diff
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    assign denom_live = (outer_ip_count == v_size_latched) ? iden_value : denominator[inner_ip_count]; //on the first loop, take the live values
        FP32_LOG_CALC logarithm_calc(
            .aclk(clk),
            .aresetn(rstn), 
            .s_axis_a_tdata(denom_live),
            .s_axis_a_tvalid(num_valid && num_rdy),
            .s_axis_a_tready(),
            .m_axis_result_tdata(log_live),
            .m_axis_result_tvalid(log_valid),
            .m_axis_result_tready(1'd1)
    );
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //Difference (LOG) //delay the input from diff by 1 clock
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    for(genvar j = 0; j < N; j++) begin : DIFF_LOG_Num
        FP32_ADD_WRAP difference_log_calc(
            .aclk(clk),
            .aresetn(rstn), 
            .s_axis_a_tdata(difference_max_dly[N-j-1]),
            .s_axis_a_tvalid(difference_max_valid_dly),
            .s_axis_a_tready(),
            .s_axis_b_tdata(log_live^32'h80000000),
            .s_axis_b_tvalid(log_valid),
            .s_axis_b_tready(),
            .m_axis_result_tdata(difference_log[N-j-1]),
            .m_axis_result_tvalid(difference_log_valid[N-j-1]),
            .m_axis_result_tready(1'd1)
    );
    end
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //Exponential
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    assign rd_ofifo_valid = exponential_valid[0];
    for(genvar j = 0; j < N; j++) begin : EXP_num
        FP32_EXP_CALC exponential_calc(
            .aclk(clk),
            .aresetn(rstn), 
            .s_axis_a_tdata(difference_log[N-j-1]),
            .s_axis_a_tvalid(difference_log_valid[0]),
            .s_axis_a_tready(),
            .m_axis_result_tdata(rd_ofifo_data[(N-j)*DATA_WIDTH-1:(N-j-1)*DATA_WIDTH]),
            .m_axis_result_tvalid(exponential_valid[N-j-1]),
            .m_axis_result_tready(1'd1)
    );
    end
    end
    else begin

    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //Difference (MAX) //delay this output to account for the extra clock in LOG
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    assign max_live = (outer_ip_count == v_size_latched) ? imax_value : maximum[inner_ip_count]; //on the first loop, take the live values
    for(genvar j = 0; j < N; j++) begin : DIFF_MAX_Num
        FP16_ADD_WRAP difference_max_calc(
            .aclk(clk),
            .aresetn(rstn), 
            .s_axis_a_tdata(ififo_data[(N-j)*DATA_WIDTH-1:(N-j-1)*DATA_WIDTH]),
            .s_axis_a_tvalid(num_valid && num_rdy),
            .s_axis_a_tready(),
            .s_axis_b_tdata(max_live^16'h8000),
            .s_axis_b_tvalid(num_valid),
            .s_axis_b_tready(),
            .m_axis_result_tdata(difference_max[N-j-1]),
            .m_axis_result_tvalid(difference_max_valid[j]),
            .m_axis_result_tready(1'd1)
    );
    end
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //Logarithm //Make sure this is the same latency as Diff
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    assign denom_live = (outer_ip_count == v_size_latched) ? iden_value : denominator[inner_ip_count]; //on the first loop, take the live values
        FP16_LOG_CALC logarithm_calc(
            .aclk(clk),
            .aresetn(rstn), 
            .s_axis_a_tdata(denom_live),
            .s_axis_a_tvalid(num_valid && num_rdy),
            .s_axis_a_tready(),
            .m_axis_result_tdata(log_live),
            .m_axis_result_tvalid(log_valid),
            .m_axis_result_tready(1'd1)
    );
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //Difference (LOG) //delay the input from diff by 1 clock
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    for(genvar j = 0; j < N; j++) begin : DIFF_LOG_Num
        FP16_ADD_WRAP difference_log_calc(
            .aclk(clk),
            .aresetn(rstn), 
            .s_axis_a_tdata(difference_max_dly[N-j-1]),
            .s_axis_a_tvalid(difference_max_valid_dly),
            .s_axis_a_tready(),
            .s_axis_b_tdata(log_live^16'h8000),
            .s_axis_b_tvalid(log_valid),
            .s_axis_b_tready(),
            .m_axis_result_tdata(difference_log[N-j-1]),
            .m_axis_result_tvalid(difference_log_valid[N-j-1]),
            .m_axis_result_tready(1'd1)
    );
    end
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //Exponential
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    assign rd_ofifo_valid = exponential_valid[0];
    for(genvar j = 0; j < N; j++) begin : EXP_num
        FP16_EXP_CALC exponential_calc(
            .aclk(clk),
            .aresetn(rstn), 
            .s_axis_a_tdata(difference_log[N-j-1]),
            .s_axis_a_tvalid(difference_log_valid[0]),
            .s_axis_a_tready(),
            .m_axis_result_tdata(rd_ofifo_data[(N-j)*DATA_WIDTH-1:(N-j-1)*DATA_WIDTH]),
            .m_axis_result_tvalid(exponential_valid[N-j-1]),
            .m_axis_result_tready(1'd1)
    );
    end
    end
    endgenerate

    
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //SM DENOM input control "FSM"
    // -- tracks number of incoming native vectors, 
    // -- fetches next denom and next data/max
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    assign imax_ready = (iden_ready && iden_valid);//iden_ready;
    assign iden_ready = (outer_ip_count ==  v_size_latched) ? 1'd1 : 1'd0;
    assign num_rdy = (den_fresh || iden_ready && iden_valid);
    always_ff @(posedge clk) begin
         if(!rstn) begin
              inner_ip_count <= 'd0;
              outer_ip_count <= 'd0;
              maximum <= 'd0;
              denominator <= 'd0;
              den_fresh <= 1'd0;
              difference_max_dly <= 'd0;
              difference_max_valid_dly <= 1'd0;
              v_size_latched <= 'd0;
         end
         else begin
            difference_max_dly <= difference_max;
            difference_max_valid_dly <= difference_max_valid[0];
            if(outer_ip_count == 'd0) begin //If you have finished one packet, keep loading v_size until a new one starts
                outer_ip_count <= v_size;
                v_size_latched <= v_size;
                den_fresh <= 1'd0;
            end
            else begin
                if(iden_ready && iden_valid) begin
                    maximum[inner_ip_count] <= imax_value;
                    denominator[inner_ip_count] <= iden_value;
                    den_fresh <= 1'd1;
                end
                    
                if((den_fresh || iden_ready && iden_valid) && num_valid) begin //we are always reading in multiples of ROW_COUNT
                    if(inner_ip_count < ROW_COUNT-1)
                        inner_ip_count <= inner_ip_count +1;
                    else begin
                        inner_ip_count <= 'd0;
                        outer_ip_count <= outer_ip_count -1;
                        if(outer_ip_count == 'd1)
                            den_fresh <= 1'd0;
                    end
                end
            end
         end
    end
    
    
endmodule