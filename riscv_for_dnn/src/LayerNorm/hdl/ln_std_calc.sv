
//Layer Norm Variance

import main_pkg::*;

module ln_std_calc #(
    parameter ROW_COUNT = 20)
   (

    input                                    clk,
    input                                    rstn,
    
    //Input FIFO read interface
    input                                    ivar_valid,
    output                                   ivar_rdy,
    input  [N*DATA_WIDTH - 1 : 0]            ififo_data,   
    
   //MAX FIFO read interface
    input logic                             imean_valid,
    input logic [DATA_WIDTH - 1 : 0]        imean_value,
    output                                  imean_ready,
    
    input  [$clog2(MAX_V_SIZE)-1:0]          v_size, 
    output logic [$clog2(MAX_V_SIZE)-1:0]    v_size_out, 
    output logic                             input_v_size_rd, 

    //Output FIFO read interface
    output logic                             omean_valid,
    output logic [DATA_WIDTH - 1 : 0]        omean_value,
    input                                    omean_ready,
    
    output logic                             var_valid,
    output logic [DATA_WIDTH - 1 : 0]        out_var,
    input                                    var_ready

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
    
    logic [ROW_COUNT-1:0][DATA_WIDTH-1:0]      mean;
    logic [DATA_WIDTH-1:0]                 mean_live, vector_size;
    logic [N-1:0][DATA_WIDTH-1:0]      difference, square;
    logic [N-1:0]                    difference_valid, square_valid;
    
    logic [DATA_WIDTH-1:0]         new_sum, curr_sum, standard_dev, varience;
    logic [ROW_COUNT-1:0][DATA_WIDTH-1:0]    sum_reg;
    logic [N/2-1:0][DATA_WIDTH-1:0]    stage1_sum;
    logic [N/4-1:0][DATA_WIDTH-1:0]    stage2_sum;
    logic [N/8-1:0][DATA_WIDTH-1:0]    stage3_sum;
    logic [N/2-1:0]                    stage1_valid;
    logic [N/4-1:0]                    stage2_valid;
    logic [N/8-1:0]                    stage3_valid;
    logic                          acc_valid, mean_fresh, varience_valid, std_valid;
    logic                           v_size_valid;
    logic clear_acc, v_size_wr, v_size_rd;
    
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //VSIZE FIFO
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    assign input_v_size_rd = v_size_wr;
    
    generate
        if(FPGA_TYPE == XIL) begin : XIL_LN_STD_VSIZE_FIFO
            axis_32bit_fifo ln_var_vsize_fifo (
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
        end
    endgenerate
    
    generate
        if (DATA_WIDTH == 32) begin : XIL_LN_STD_COMP_FIFO
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //Difference
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    assign mean_live = (outer_ip_count == v_size_latch_in) ? imean_value : mean[inner_ip_count]; //on the first loop, take the live values
    for(genvar j = 0; j < N; j++) begin : DIFF_var
        FP32_ADD_WRAP difference_calc(
            .aclk(clk),
            .aresetn(rstn), 
            .s_axis_a_tdata(ififo_data[(N-j)*DATA_WIDTH-1:(N-j-1)*DATA_WIDTH]),
            .s_axis_a_tvalid(ivar_valid && ivar_rdy),
            .s_axis_a_tready(),
            .s_axis_b_tdata(mean_live^32'h80000000),
            .s_axis_b_tvalid(ivar_valid && ivar_rdy),
            .s_axis_b_tready(),
            .m_axis_result_tdata(difference[N-j-1]),
            .m_axis_result_tvalid(difference_valid[N-j-1]),
            .m_axis_result_tready(1'd1)
    );
    end
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //Square
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    for(genvar j = 0; j < N; j++) begin : SQUARE_var
        FP32_MULT_WRAP square_calc(
            .aclk(clk),
            .aresetn(rstn), 
            .s_axis_a_tdata(difference[N-j-1]),
            .s_axis_a_tvalid(difference_valid[0]),
            .s_axis_a_tready(),
			.s_axis_b_tdata(difference[N-j-1]),
			.s_axis_b_tvalid(difference_valid[0]),
			.s_axis_b_tready(),
            .m_axis_result_tdata(square[N-j-1]),
            .m_axis_result_tvalid(square_valid[N-j-1]),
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
            .s_axis_a_tdata(square[N-2*j-1]),
            .s_axis_a_tvalid(square_valid[0]),
            .s_axis_a_tready(),
            .s_axis_b_tdata(square[N-2*j-2]),
            .s_axis_b_tvalid(square_valid[0]),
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
    else begin  //16-bit
    end
    endgenerate
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //SM DENOM input control "FSM"
    // -- tracks number of incoming native vectors, 
    // -- fetches next max and then next data
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    assign imean_ready = (outer_ip_count ==  v_size_latch_in) ? 1'd1 : 1'd0;
    assign ivar_rdy = (mean_fresh || imean_ready && imean_valid);
    always_ff @(posedge clk) begin
         if(!rstn) begin
              inner_ip_count <= 'd0;
              outer_ip_count <= 'd0;
              v_size_latch_in <= 'd0;
              mean <= 'd0;
              v_size_wr <= 1'd0;
              mean_fresh <= 1'd0;
         end
         else begin
            v_size_wr <= 1'd0;
            if(outer_ip_count == 'd0) begin //If you have finished one packet, keep loading v_size until a new one starts
                outer_ip_count <= v_size;
                v_size_latch_in <= v_size;
                v_size_wr <= 1'd1;
                mean_fresh <= 1'd0;
                if(v_size == 'd0) begin
                    v_size_wr <= 1'd0;
                end
            end
            else begin
                if(imean_ready && imean_valid) begin
                    mean[inner_ip_count] <= imean_value;
                    mean_fresh <= 1'd1;
                end
                if((mean_fresh || imean_ready && imean_valid) && ivar_valid) begin //we are always reading in multiples of ROW_COUNT
                    if(inner_ip_count < ROW_COUNT-1)
                        inner_ip_count <= inner_ip_count +1;
                    else begin
                        inner_ip_count <= 'd0;
                        outer_ip_count <= outer_ip_count -1;
                        if(outer_ip_count == 'd1)
                            mean_fresh <= 1'd0;
                    end
                end
            end
         end
    end
    
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //SM DENOM processing control "FSM"
    // -- tracks number of incoming native vectors, 
    // -- clears mean_acc when neccessary
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    assign clear_acc = (outer_proc_count == outer_proc_count_latch) ? 1'b1 : 1'b0; //if the outer count is less than 1, then we are either at the end or before the start of the next mean calc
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
        if(FPGA_TYPE == XIL) begin   : XIL_LN_STD_DIV_FIFO
		
	//++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
	//Divide by v_size
	//++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
			fixed2float convert_vector (
			    .aclk(clk),
				.aresetn(rstn), 
				.s_axis_a_tdata({v_size_latch_in,3'h0}),
				.s_axis_a_tvalid(1'd1), //Latch the input and always convert
				.s_axis_a_tready(),
				.m_axis_result_tdata(vector_size),
				.m_axis_result_tvalid(),
				.m_axis_result_tready(1'd1)
                );
		
		
		    FP32_DIV_WRAP div_const_calc(
				.aclk(clk),
				.aresetn(rstn), 
				.s_axis_a_tdata(new_sum),
				.s_axis_a_tvalid(output_valid),
				.s_axis_a_tready(),
				.s_axis_b_tdata(vector_size), //new_sum is always slower (more operations)
				.s_axis_b_tvalid(output_valid),
				.s_axis_b_tready(),
				.m_axis_result_tdata(standard_dev),
				.m_axis_result_tvalid(std_valid),
				.m_axis_result_tready(1'd1)	
			);
			
			
			
	//++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
	//Square Root
	//++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
        
		    FP32_SQRT_WRAP square_calc(
				.aclk(clk),
				.aresetn(rstn), 
				.s_axis_a_tdata(standard_dev),
				.s_axis_a_tvalid(std_valid),
				.s_axis_a_tready(),
				.m_axis_result_tdata(varience),
				.m_axis_result_tvalid(varience_valid),
				.m_axis_result_tready(1'd1)	
			);
		
		
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //Output FIFO
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
        
            axis_32bit_fifo ln_var_mean_ofifo (
                .s_axis_aclk          (clk),      
                .s_axis_aresetn       (rstn),  
                .s_axis_tvalid   (imean_valid & imean_ready),  
                .s_axis_tready   (),  
                .s_axis_tdata    (imean_value),    
                .m_axis_tvalid   (omean_valid),  
                .m_axis_tready   (omean_ready),  
                .m_axis_tdata    (omean_value)    
            );
                
            axis_32bit_fifo ln_var_ofifo (
                .s_axis_aclk          (clk),      
                .s_axis_aresetn       (rstn),  
                .s_axis_tvalid   (varience_valid),  
                .s_axis_tready   (),  
                .s_axis_tdata    (varience),    
                .m_axis_tvalid   (var_valid),  
                .m_axis_tready   (var_ready),  
                .m_axis_tdata    (out_var)    
            );
    
        end
        else begin
    end
    endgenerate
    
endmodule
