
//Softmax Unit

import main_pkg::*;

module sm_den_calc #(
    parameter ROW_COUNT = 20)
   (

    input                                    clk,
    input                                    rstn,
    
    //Input FIFO read interface
    input                                    iden_valid,
    output                                   iden_rdy,
    input  [N*DATA_WIDTH - 1 : 0]            ififo_data,   
    
   //MAX FIFO read interface
    input logic                             imax_valid,
    input logic [DATA_WIDTH - 1 : 0]        imax_value,
    output                                  imax_ready,
    
    input  [$clog2(MAX_V_SIZE)-1:0]          v_size, 
    output logic [$clog2(MAX_V_SIZE)-1:0]    v_size_out, 
    output logic                             input_v_size_rd, 

    //Output FIFO read interface
    output logic                             omax_valid,
    output logic [DATA_WIDTH - 1 : 0]        omax_value,
    input                                    omax_ready,
    
    output logic                             den_valid,
    output logic [DATA_WIDTH - 1 : 0]        out_den,
    input                                    den_ready

    );

    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //Signals and Declarations
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++   

    logic [$clog2(MAX_V_SIZE)-1:0]          v_size_latch_in, v_size_latch_proc, v_size_latch_proc_fifo; 

    logic [$clog2(MAX_V_SIZE)-1:0]          outer_ip_count;
    logic [$clog2(ROW_COUNT)-1:0]           inner_ip_count;
    
    logic [$clog2(MAX_V_SIZE)-1:0]          outer_proc_count, outer_proc_count_latch;
    logic [$clog2(ROW_COUNT)-1:0]           inner_proc_count;
    
    logic [$clog2(ROW_COUNT)-1:0]           inner_op_count;
    logic [$clog2(MAX_V_SIZE)-1:0]          outer_op_count;
    
    logic [ROW_COUNT-1:0][DATA_WIDTH-1:0]      maximum;
    logic [DATA_WIDTH-1:0]                 max_live;
    logic [N-1:0][DATA_WIDTH-1:0]      difference, exponential;
    logic [N-1:0]                    difference_valid, exponential_valid;
    
    logic [DATA_WIDTH-1:0]         new_sum, curr_sum;
    logic [ROW_COUNT-1:0][DATA_WIDTH-1:0]    sum_reg;
    logic [N/2-1:0][DATA_WIDTH-1:0]    stage1_sum;
    logic [N/4-1:0][DATA_WIDTH-1:0]    stage2_sum;
    logic [N/8-1:0][DATA_WIDTH-1:0]    stage3_sum;
    logic [N/2-1:0]                    stage1_valid;
    logic [N/4-1:0]                    stage2_valid;
    logic [N/8-1:0]                    stage3_valid;
    logic                          acc_valid, max_fresh;
    logic                           v_size_valid;
    logic clear_acc, v_size_wr, v_size_rd;
    
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //VSIZE FIFO
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    assign input_v_size_rd = v_size_wr;
    
    generate
        if(FPGA_TYPE == XIL) begin : XIL_DENOM_SIZE_FIFO
            axis_32bit_fifo sm_denom_vsize_fifo (
                .s_axis_aclk          (clk),      
                .s_axis_aresetn       (rstn),  
                .s_axis_tvalid   (v_size_wr),  
                .s_axis_tready   (),  
                .s_axis_tdata    (v_size),    
                .m_axis_tvalid   (v_size_valid),  
                .m_axis_tready   (v_size_rd),  
                .m_axis_tdata    (v_size_latch_proc)    
                );
        end
        else begin
            logic vsize_empty;
            assign v_size_valid = !vsize_empty;
            assign v_size_latch_proc = (vsize_empty == 1) ? 'd0 : v_size_latch_proc_fifo;
            SCALAR_FIFO_ALT sm_denom_vsize_fifo (
            .clock           (clk),      
            .wrreq           (v_size_wr),  
            .usedw           (),  
            .data            (v_size),   
            .empty           (vsize_empty),
            .rdreq           (v_size_rd),  
            .q               (v_size_latch_proc_fifo)    
            );
        end
    endgenerate
    
    generate
        if (DATA_WIDTH == 32) begin : XIL_DENOM_DIFF_FIFO
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //Difference
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    assign max_live = (outer_ip_count == v_size_latch_in) ? imax_value : maximum[inner_ip_count]; //on the first loop, take the live values
    for(genvar j = 0; j < N; j++) begin : DIFF_denom
        FP32_ADD_WRAP difference_calc(
            .aclk(clk),
            .aresetn(rstn), 
            .s_axis_a_tdata(ififo_data[(N-j)*DATA_WIDTH-1:(N-j-1)*DATA_WIDTH]),
            .s_axis_a_tvalid(iden_valid && iden_rdy),
            .s_axis_a_tready(),
            .s_axis_b_tdata(max_live^32'h80000000),
            .s_axis_b_tvalid(iden_valid && iden_rdy),
            .s_axis_b_tready(),
            .m_axis_result_tdata(difference[N-j-1]),
            .m_axis_result_tvalid(difference_valid[N-j-1]),
            .m_axis_result_tready(1'd1)
    );
    end
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //Exponential
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    for(genvar j = 0; j < N; j++) begin : EXP_denom
        FP32_EXP_CALC exponential_calc(
            .aclk(clk),
            .aresetn(rstn), 
            .s_axis_a_tdata(difference[N-j-1]),
            .s_axis_a_tvalid(difference_valid[0]),
            .s_axis_a_tready(),
            .m_axis_result_tdata(exponential[N-j-1]),
            .m_axis_result_tvalid(exponential_valid[N-j-1]),
            .m_axis_result_tready(1'd1)
    );
    end
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //SUM comp1
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    for(genvar j = 0; j < N/2; j++) begin : SUM_cmp1
        FP32_ADD_WRAP first_sum(
            .aclk(clk),
            .aresetn(rstn), 
            .s_axis_a_tdata(exponential[N-2*j-1]),
            .s_axis_a_tvalid(exponential_valid[0]),
            .s_axis_a_tready(),
            .s_axis_b_tdata(exponential[N-2*j-2]),
            .s_axis_b_tvalid(exponential_valid[0]),
            .s_axis_b_tready(),
            .m_axis_result_tdata(stage1_sum[j]),
            .m_axis_result_tvalid(stage1_valid[j]),
            .m_axis_result_tready(1'd1)
    );
    end
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //SUM comp2
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    for(genvar j = 0; j < N/4; j++) begin : SUM_cmp2
        FP32_ADD_WRAP second_sum(
            .aclk(clk),
            .aresetn(rstn), 
            .s_axis_a_tdata(stage1_sum[2*j]),
            .s_axis_a_tvalid(stage1_valid[0]),
            .s_axis_a_tready(),
            .s_axis_b_tdata(stage1_sum[2*j+1]),
            .s_axis_b_tvalid(stage1_valid[0]),
            .s_axis_b_tready(),
            .m_axis_result_tdata(stage2_sum[j]),
            .m_axis_result_tvalid(stage2_valid[j]),
            .m_axis_result_tready(1'd1)
    );
    end
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //SUM comp3
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    for(genvar j = 0; j < N/8; j++) begin : SUM_cmp3
        FP32_ADD_WRAP third_sum(
            .aclk(clk),
            .aresetn(rstn), 
            .s_axis_a_tdata(stage2_sum[2*j]),
            .s_axis_a_tvalid(stage2_valid[0]),
            .s_axis_a_tready(),
            .s_axis_b_tdata(stage2_sum[2*j+1]),
            .s_axis_b_tvalid(stage2_valid[0]),
            .s_axis_b_tready(),
            .m_axis_result_tdata(stage3_sum),
            .m_axis_result_tvalid(stage3_valid),
            .m_axis_result_tready(1'd1)
    );
    end
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //SUM acc
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    assign curr_sum = clear_acc ? 'd0 : sum_reg[inner_proc_count];
        FP32_ADD_WRAP acc_sum(
            .aclk(clk),
            .aresetn(rstn), 
            .s_axis_a_tdata(stage3_sum),
            .s_axis_a_tvalid(stage3_valid),
            .s_axis_a_tready(),
            .s_axis_b_tdata(curr_sum),
            .s_axis_b_tvalid(stage3_valid),
            .s_axis_b_tready(),
            .m_axis_result_tdata(new_sum),
            .m_axis_result_tvalid(acc_valid),
            .m_axis_result_tready(1'd1)
    );
    end
    else begin  
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //Difference
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    assign max_live = (outer_ip_count == v_size_latch_in) ? imax_value : maximum[inner_ip_count]; //on the first loop, take the live values
    for(genvar j = 0; j < N; j++) begin : DIFF_denom
        FP16_ADD_WRAP difference_calc(
            .aclk(clk),
            .aresetn(rstn), 
            .s_axis_a_tdata(ififo_data[(N-j)*DATA_WIDTH-1:(N-j-1)*DATA_WIDTH]),
            .s_axis_a_tvalid(iden_valid && iden_rdy),
            .s_axis_a_tready(),
            .s_axis_b_tdata(max_live^16'h8000),
            .s_axis_b_tvalid(iden_valid && iden_rdy),
            .s_axis_b_tready(),
            .m_axis_result_tdata(difference[N-j-1]),
            .m_axis_result_tvalid(difference_valid[N-j-1]),
            .m_axis_result_tready(1'd1)
    );
    end
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //Exponential
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    for(genvar j = 0; j < N; j++) begin : EXP_denom
        FP16_EXP_CALC exponential_calc(
            .aclk(clk),
            .aresetn(rstn), 
            .s_axis_a_tdata(difference[N-j-1]),
            .s_axis_a_tvalid(difference_valid[0]),
            .s_axis_a_tready(),
            .m_axis_result_tdata(exponential[N-j-1]),
            .m_axis_result_tvalid(exponential_valid[N-j-1]),
            .m_axis_result_tready(1'd1)
    );
    end
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //SUM comp1
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    for(genvar j = 0; j < N/2; j++) begin : SUM_cmp1
        FP16_ADD_WRAP first_sum(
            .aclk(clk),
            .aresetn(rstn), 
            .s_axis_a_tdata(exponential[N-2*j-1]),
            .s_axis_a_tvalid(exponential_valid[0]),
            .s_axis_a_tready(),
            .s_axis_b_tdata(exponential[N-2*j-2]),
            .s_axis_b_tvalid(exponential_valid[0]),
            .s_axis_b_tready(),
            .m_axis_result_tdata(stage1_sum[j]),
            .m_axis_result_tvalid(stage1_valid[j]),
            .m_axis_result_tready(1'd1)
    );
    end
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //SUM comp2
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    for(genvar j = 0; j < N/4; j++) begin : SUM_cmp2
        FP16_ADD_WRAP second_sum(
            .aclk(clk),
            .aresetn(rstn), 
            .s_axis_a_tdata(stage1_sum[2*j]),
            .s_axis_a_tvalid(stage1_valid[0]),
            .s_axis_a_tready(),
            .s_axis_b_tdata(stage1_sum[2*j+1]),
            .s_axis_b_tvalid(stage1_valid[0]),
            .s_axis_b_tready(),
            .m_axis_result_tdata(stage2_sum[j]),
            .m_axis_result_tvalid(stage2_valid[j]),
            .m_axis_result_tready(1'd1)
    );
    end
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //SUM comp3
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    for(genvar j = 0; j < N/8; j++) begin : SUM_cmp3
        FP16_ADD_WRAP third_sum(
            .aclk(clk),
            .aresetn(rstn), 
            .s_axis_a_tdata(stage2_sum[2*j]),
            .s_axis_a_tvalid(stage2_valid[0]),
            .s_axis_a_tready(),
            .s_axis_b_tdata(stage2_sum[2*j+1]),
            .s_axis_b_tvalid(stage2_valid[0]),
            .s_axis_b_tready(),
            .m_axis_result_tdata(stage3_sum),
            .m_axis_result_tvalid(stage3_valid),
            .m_axis_result_tready(1'd1)
    );
    end
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //SUM acc
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    assign curr_sum = clear_acc ? 'd0 : sum_reg[inner_proc_count];
        FP16_ADD_WRAP acc_sum(
            .aclk(clk),
            .aresetn(rstn), 
            .s_axis_a_tdata(stage3_sum),
            .s_axis_a_tvalid(stage3_valid),
            .s_axis_a_tready(),
            .s_axis_b_tdata(curr_sum),
            .s_axis_b_tvalid(stage3_valid),
            .s_axis_b_tready(),
            .m_axis_result_tdata(new_sum),
            .m_axis_result_tvalid(acc_valid),
            .m_axis_result_tready(1'd1)
    );
    end
    endgenerate
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //SM DENOM input control "FSM"
    // -- tracks number of incoming native vectors, 
    // -- fetches next max and then next data
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    assign imax_ready = (outer_ip_count ==  v_size_latch_in) ? 1'd1 : 1'd0;
    assign iden_rdy = (max_fresh || imax_ready && imax_valid);
    always_ff @(posedge clk) begin
         if(!rstn) begin
              inner_ip_count <= 'd0;
              outer_ip_count <= 'd0;
              v_size_latch_in <= 'd0;
              maximum <= 'd0;
              v_size_wr <= 1'd0;
              max_fresh <= 1'd0;
         end
         else begin
            v_size_wr <= 1'd0;
            if(outer_ip_count == 'd0) begin //If you have finished one packet, keep loading v_size until a new one starts
                outer_ip_count <= v_size;
                v_size_latch_in <= v_size;
                v_size_wr <= 1'd1;
                max_fresh <= 1'd0;
                if(v_size == 'd0) begin
                    v_size_wr <= 1'd0;
                end
            end
            else begin
                if(imax_ready && imax_valid) begin
                    maximum[inner_ip_count] <= imax_value;
                    max_fresh <= 1'd1;
                end
                if((max_fresh || imax_ready && imax_valid) && iden_valid) begin //we are always reading in multiples of ROW_COUNT
                    if(inner_ip_count < ROW_COUNT-1)
                        inner_ip_count <= inner_ip_count +1;
                    else begin
                        inner_ip_count <= 'd0;
                        outer_ip_count <= outer_ip_count -1;
                        if(outer_ip_count == 'd1)
                            max_fresh <= 1'd0;
                    end
                end
            end
         end
    end
    
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //SM DENOM processing control "FSM"
    // -- tracks number of incoming native vectors, 
    // -- clears max_acc when neccessary
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    assign clear_acc = (outer_proc_count == outer_proc_count_latch) ? 1'b1 : 1'b0; //if the outer count is less than 1, then we are either at the end or before the start of the next max calc
    always_ff @(posedge clk) begin
         if(!rstn) begin
              inner_proc_count <= 'd0;
              outer_proc_count <= 'd0;
              outer_proc_count_latch <= 'd0;
              v_size_rd <= 1'd0;
         end
         else begin
            v_size_rd <= 1'd0;
            if(outer_proc_count == 'd0) begin //think about this: If you have finished one packet, keep loading v_size until a new one starts
                if(!v_size_valid) begin
                    outer_proc_count <= 'd0;
                    outer_proc_count_latch <= 'd0;
                    v_size_rd <= 1'd0;
                end
                else begin
                    outer_proc_count <= v_size_latch_proc;
                    outer_proc_count_latch <= v_size_latch_proc;
                    v_size_rd <= 1'd1;
                end
            end
            else begin    
                if(stage3_valid) begin //we are always reading in multiples of ROW_COUNT
                    if(inner_proc_count < ROW_COUNT-1)
                        inner_proc_count <= inner_proc_count +1;
                    else begin
                        inner_proc_count <= 'd0;
                        outer_proc_count <= outer_proc_count -1;
                    end
                end
            end
         end
    end
    
    
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //SM DENOM output control "FSM"
    // -- tracks number of incoming native vectors, 
    // -- sets output valid
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    assign output_valid = (outer_op_count == 1) ? 1'b1 : 1'b0;
    always_ff @(posedge clk) begin
         if(!rstn) begin
              inner_op_count <= 'd0;
              outer_op_count <= 'd0;
              sum_reg <= 'd0;
              v_size_out <= 'd0;
         end
         else begin
            if(outer_op_count == 'd0) begin //think about this: If you have finished one packet, keep loading v_size until a new one starts
                outer_op_count <= outer_proc_count_latch;
                v_size_out <= outer_proc_count_latch;
            end
            else begin    
                if(acc_valid) begin //we are always reading in multiples of ROW_COUNT
                    sum_reg[inner_op_count] <= new_sum;
                    if(inner_op_count < ROW_COUNT-1)
                        inner_op_count <= inner_op_count +1;
                    else begin
                        inner_op_count <= 'd0;
                        outer_op_count <= outer_op_count -1;
                    end
                end
            end
         end
    end
    
    generate
        if(FPGA_TYPE == XIL) begin : XIL_DENOM_OP_FIFO
        
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //Output FIFO
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
        
            axis_32bit_fifo sm_denom_max_ofifo (
                .s_axis_aclk          (clk),      
                .s_axis_aresetn       (rstn),  
                .s_axis_tvalid   (imax_valid & imax_ready),  
                .s_axis_tready   (),  
                .s_axis_tdata    (imax_value),    
                .m_axis_tvalid   (omax_valid),  
                .m_axis_tready   (omax_ready),  
                .m_axis_tdata    (omax_value)    
                );
                
            axis_32bit_fifo sm_denom_ofifo (
                .s_axis_aclk          (clk),      
                .s_axis_aresetn       (rstn),  
                .s_axis_tvalid   (output_valid),  
                .s_axis_tready   (),  
                .s_axis_tdata    (new_sum),    
                .m_axis_tvalid   (den_valid),  
                .m_axis_tready   (den_ready),  
                .m_axis_tdata    (out_den)    
                );
    
        end
        else begin
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //Output FIFO
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    logic omax_empty, den_empty;
    assign omax_valid = !omax_empty;
    SCALAR_FIFO_ALT sm_denom_max_ofifo (
       .clock           (clk),      
       .wrreq           (imax_ready && imax_valid),  
       .usedw           (),  
       .data            (imax_value),   
       .empty           (omax_empty),
       .rdreq           (omax_ready && omax_valid),  
       .q               (omax_value)    
    );
    
    assign den_valid = !den_empty;
    SCALAR_FIFO_ALT sm_denom_ofifo (
       .clock           (clk),      
       .wrreq           (output_valid),  
       .usedw           (),  
       .data            (new_sum),   
       .empty           (den_empty),
       .rdreq           (den_ready && den_valid),  
       .q               (out_den)    
    );
    end
    endgenerate
    
endmodule
