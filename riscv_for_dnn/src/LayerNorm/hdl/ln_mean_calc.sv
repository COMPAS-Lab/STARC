
//Layernorm Mean Unity

import main_pkg::*;

module ln_mean_calc #(
    parameter ROW_COUNT = 20)
   (

    input                                    clk,
    input                                    rstn,
    
    //Input FIFO read interface
    input                                    mean_valid,
    output  logic                            mean_rdy,
    input  [N*DATA_WIDTH - 1 : 0]            ififo_data,   
    
    input  [$clog2(MAX_V_SIZE)-1:0]          v_size, 
    output logic [$clog2(MAX_V_SIZE)-1:0]    v_size_out, 
    input                                    v_size_rd,

    //Output FIFO read interface
    output logic                             out_valid,
    output logic [DATA_WIDTH - 1 : 0]        out_mean,
    input                                    out_ready

    );

    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //Signals and Declarations
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++   

    logic [$clog2(MAX_V_SIZE)-1:0]          v_size_latch, v_size_latch_delay; 

    logic [$clog2(MAX_V_SIZE)-1:0]          outer_ip_count;
    logic [$clog2(ROW_COUNT)-1:0]           inner_ip_count;
    
    logic [$clog2(MAX_V_SIZE)-1:0]          outer_proc_count;
    logic [$clog2(ROW_COUNT)-1:0]           inner_proc_count;
    
    logic [$clog2(ROW_COUNT)-1:0]           inner_op_count;
    logic [$clog2(MAX_V_SIZE)-1:0]          outer_op_count;
    
    logic [DATA_WIDTH-1:0]         new_mean_candidate, curr_mean_candidate, mean_out_data, vector_size;
    logic [ROW_COUNT-1:0][DATA_WIDTH-1:0]    mean_candidate_reg;
    logic [N/2-1:0][DATA_WIDTH-1:0]    stage1_values;
    logic [N/4-1:0][DATA_WIDTH-1:0]    stage2_values;
    logic [N/8-1:0][DATA_WIDTH-1:0]    stage3_values;
    logic [N/2-1:0]                    stage1_valid;
    logic [N/4-1:0]                    stage2_valid;
    logic [N/8-1:0]                    stage3_valid;
    logic                              mean_acc_valid, mean_out_valid;
    logic                              v_size_wr, v_size_wr_dly;
    logic clear_acc;
    
    assign mean_rdy = 1'd1;
    assign curr_mean_candidate = clear_acc ? 'd0 : mean_candidate_reg[inner_proc_count];

    generate
    if (DATA_WIDTH == 32) begin : XIL_LN_MEAN_FIFO
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //Mean add1
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    for(genvar j = 0; j < N/2; j++) begin : mean_add1
        FP32_ADD_WRAP first_sum(
            .aclk(clk),
            .aresetn(rstn), 
            .s_axis_a_tdata(ififo_data[(N-2*j)*DATA_WIDTH-1:(N-2*j-1)*DATA_WIDTH]),
            .s_axis_a_tvalid(mean_valid),
            .s_axis_a_tready(),
            .s_axis_b_tdata(ififo_data[(N-2*j-1)*DATA_WIDTH-1:(N-2*j-2)*DATA_WIDTH]),
            .s_axis_b_tvalid(mean_valid),
            .s_axis_b_tready(),
            .m_axis_result_tdata(stage1_values[j]),
            .m_axis_result_tvalid(stage1_valid[j]),
            .m_axis_result_tready(1'd1)
    );
    end
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //Mean add2
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    for(genvar j = 0; j < N/4; j++) begin : mean_add2
        FP32_ADD_WRAP second_sum(
            .aclk(clk),
            .aresetn(rstn), 
            .s_axis_a_tdata(stage1_values[2*j]),
            .s_axis_a_tvalid(stage1_valid[0]),
            .s_axis_a_tready(),
            .s_axis_b_tdata(stage1_values[2*j+1]),
            .s_axis_b_tvalid(stage1_valid[0]),
            .s_axis_b_tready(),
            .m_axis_result_tdata(stage2_values[j]),
            .m_axis_result_tvalid(stage2_valid[j]),
            .m_axis_result_tready(1'd1)
    );
    end
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //Mean add3
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    for(genvar j = 0; j < N/8; j++) begin : mean_add3
        FP32_ADD_WRAP third_sum(
            .aclk(clk),
            .aresetn(rstn), 
            .s_axis_a_tdata(stage2_values[2*j]),
            .s_axis_a_tvalid(stage2_valid[0]),
            .s_axis_a_tready(),
            .s_axis_b_tdata(stage2_values[2*j+1]),
            .s_axis_b_tvalid(stage2_valid[0]),
            .s_axis_b_tready(),
            .m_axis_result_tdata(stage3_values),
            .m_axis_result_tvalid(stage3_valid),
            .m_axis_result_tready(1'd1)
    );
    end
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //Mean acc
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
        FP32_ADD_WRAP acc_sum(
            .aclk(clk),
            .aresetn(rstn), 
            .s_axis_a_tdata(stage3_values),
            .s_axis_a_tvalid(stage3_valid),
            .s_axis_a_tready(),
            .s_axis_b_tdata(curr_mean_candidate),
            .s_axis_b_tvalid(stage3_valid),
            .s_axis_b_tready(),
            .m_axis_result_tdata(new_mean_candidate),
            .m_axis_result_tvalid(mean_acc_valid),
            .m_axis_result_tready(1'd1)
    );
    end
    else begin //16 bit
    end
    endgenerate
    
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //LN Mean input control "FSM"
    // -- tracks number of incoming native vectors, 
    // -- fetches next data
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++

    always_ff @(posedge clk) begin
         if(!rstn) begin
              inner_ip_count <= 'd0;
              outer_ip_count <= 'd0;
              v_size_latch <= 'd0;
              v_size_latch_delay <= 'd0;
         end
         else begin
            if(!v_size_wr && v_size_wr_dly) begin
                v_size_latch_delay <= v_size_latch;
            end
                
            if(outer_ip_count == 'd0) begin //If you have finished one packet, keep loading v_size until a new one starts
                outer_ip_count <= v_size;
                v_size_latch <= v_size;
            end
            else begin    
                if(mean_valid) begin //we are always reading in multiples of ROW_COUNT
                    if(inner_ip_count < ROW_COUNT-1)
                        inner_ip_count <= inner_ip_count +1;
                    else begin
                        inner_ip_count <= 'd0;
                        outer_ip_count <= outer_ip_count -1;
                    end
                end
            end
         end
    end
    
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //LN Mean processing control "FSM"
    // -- tracks number of incoming native vectors, 
    // -- clears mean_acc when neccessary
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    assign clear_acc = (outer_proc_count == v_size_latch) ? 1'b1 : 1'b0; //clear the count at the start of each instruction
    always_ff @(posedge clk) begin
         if(!rstn) begin
              inner_proc_count <= 'd0;
              outer_proc_count <= 'd0;
         end
         else begin
            if(outer_proc_count == 'd0) begin //think about this: If you have finished one packet, keep loading v_size until a new one starts
                outer_proc_count <= v_size_latch;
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
    //LN Mean output control "FSM"
    // -- tracks number of incoming native vectors, 
    // -- sets output valid
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    assign output_valid = (outer_op_count == 1) ? 1'b1 : 1'b0; //if the outer count is 1, then we are comparing the last values
    always_ff @(posedge clk) begin
         if(!rstn) begin
              inner_op_count <= 'd0;
              outer_op_count <= 'd0;
              mean_candidate_reg <= 'd0;
              v_size_wr <= 1'd0;
              v_size_wr_dly <= 1'd0;
         end
         else begin
            v_size_wr_dly <= v_size_wr;
            if(outer_op_count == 'd0) begin
                outer_op_count <= v_size_latch;
                v_size_wr <= 1'd1;
            end
            else begin  
                v_size_wr <= 1'd0;
                if(mean_acc_valid) begin //we are always reading in multiples of ROW_COUNT
                    
                    mean_candidate_reg[inner_op_count] <= new_mean_candidate;
                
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
        if(FPGA_TYPE == XIL) begin  : XIL_LN_DIV_FIFO
		
	//++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //Convert Sum to Mean
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
	
			fixed2float convert_vector (
			    .aclk(clk),
				.aresetn(rstn), 
				.s_axis_a_tdata({v_size_latch_delay,3'h0}),
				.s_axis_a_tvalid(1'd1), //Latch the input and always convert
				.s_axis_a_tready(),
				.m_axis_result_tdata(vector_size),
				.m_axis_result_tvalid(),
				.m_axis_result_tready(1'd1)
                );	
        
            FP32_DIV_WRAP ln_mean_div (
			     .aclk(clk),
				.aresetn(rstn), 
				.s_axis_a_tdata(new_mean_candidate), //Always slowest (3 adds, vs 1 fix2float)
				.s_axis_a_tvalid(output_valid),
				.s_axis_a_tready(),
				.s_axis_b_tdata(vector_size),
				.s_axis_b_tvalid(output_valid),
				.s_axis_b_tready(),
				.m_axis_result_tdata(mean_out_data),
				.m_axis_result_tvalid(mean_out_valid),
				.m_axis_result_tready(1'd1)
                );	
        
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //Output FIFO
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
        
            axis_32bit_fifo ln_mean_ofifo (
                .s_axis_aclk          (clk),      
                .s_axis_aresetn       (rstn),  
                .s_axis_tvalid   (mean_out_valid),  
                .s_axis_tready   (),  
                .s_axis_tdata    (mean_out_data),    
                .m_axis_tvalid   (out_valid),  
                .m_axis_tready   (out_ready),  
                .m_axis_tdata    (out_mean)    
                );
                
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //VSIZE FIFO
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
                
            axis_32bit_fifo ln_mean_vsize_fifo (
                .s_axis_aclk          (clk),      
                .s_axis_aresetn       (rstn),  
                .s_axis_tvalid   (!v_size_wr && v_size_wr_dly),  
                .s_axis_tready   (),  
                .s_axis_tdata    (v_size_latch),    
                .m_axis_tvalid   (),  
                .m_axis_tready   (v_size_rd),  
                .m_axis_tdata    (v_size_out)    
                );
    
        end
        else begin
    end
    endgenerate
    
endmodule
