
//Layer Norm Final unit

import main_pkg::*;

module ln_final_calc #(
    parameter ROW_COUNT = 20)
   (

    input                                    clk,
    input                                    rstn,
    
    //Input FIFO read interface
    input                                    final_valid,
    output                                   final_rdy,
    input  [N*DATA_WIDTH - 1 : 0]            ififo_data,   
    
   //MAX FIFO read interface
    input logic                             imean_valid,
    input logic [DATA_WIDTH - 1 : 0]        imean_value,
    output                                  imean_ready,
    
    //DENOM FIFO read interface
    input logic                             ivar_valid,
    input logic [DATA_WIDTH - 1 : 0]        ivar_value,
    output                                  ivar_ready,
    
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
	logic [$clog2(MAX_V_SIZE)-1:0]          outer_proc_count;
    logic [$clog2(ROW_COUNT)-1:0]           inner_proc_count;
    logic [$clog2(MAX_V_SIZE)-1:0]          v_size_latched;
    
    logic [ROW_COUNT-1:0][DATA_WIDTH-1:0]      mean, varience;
    logic [DATA_WIDTH-1:0]                 mean_live, var_live;
    logic [N-1:0][DATA_WIDTH-1:0]      difference_mean;
    logic [N-1:0]                    difference_mean_valid, difference_valid;
    
    logic                          var_fresh;

    generate
        if(DATA_WIDTH == 32) begin : XIL_LN_OP_COMP_FIFO
        
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //Difference (Mean)
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    assign mean_live = (outer_ip_count == v_size_latched) ? imean_value : mean[inner_ip_count]; //on the first loop, take the live values
    for(genvar j = 0; j < N; j++) begin : DIFF_Mean_Final
        FP32_ADD_WRAP difference_mean_calc(
            .aclk(clk),
            .aresetn(rstn), 
            .s_axis_a_tdata(ififo_data[(N-j)*DATA_WIDTH-1:(N-j-1)*DATA_WIDTH]),
            .s_axis_a_tvalid(final_valid && final_rdy),
            .s_axis_a_tready(),
            .s_axis_b_tdata(mean_live^32'h80000000),
            .s_axis_b_tvalid(final_valid && final_rdy),
            .s_axis_b_tready(),
            .m_axis_result_tdata(difference_mean[N-j-1]),
            .m_axis_result_tvalid(difference_mean_valid[j]),
            .m_axis_result_tready(1'd1)
    );
    end
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //Division
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    assign rd_ofifo_valid = difference_valid[0];
	assign var_live = varience[inner_proc_count]; //we will have always already stored the relevant variance (due to adder delay)
    for(genvar j = 0; j < N; j++) begin : EXP_final
        FP32_DIV_WRAP exponential_calc(
            .aclk(clk),
            .aresetn(rstn), 
			.s_axis_a_tdata(difference_mean[N-j-1]),
            .s_axis_a_tvalid(difference_mean_valid[j]),
            .s_axis_a_tready(),
            .s_axis_b_tdata(var_live),
            .s_axis_b_tvalid(difference_mean_valid[j]),
            .s_axis_b_tready(),
            .m_axis_result_tdata(rd_ofifo_data[(N-j)*DATA_WIDTH-1:(N-j-1)*DATA_WIDTH]),
            .m_axis_result_tvalid(difference_valid[N-j-1]),
            .m_axis_result_tready(1'd1)
    );
    end
    end
    else begin
    end
    endgenerate

    
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //LN FINAL input control "FSM"
    // -- tracks number of incoming native vectors, 
    // -- fetches next var and next data/mean
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    assign imean_ready = ivar_ready && ivar_valid;
    assign ivar_ready = (outer_ip_count ==  v_size_latched) ? 1'd1 : 1'd0;
    assign final_rdy = (var_fresh || ivar_ready && ivar_valid);
    always_ff @(posedge clk) begin
         if(!rstn) begin
              inner_ip_count <= 'd0;
              outer_ip_count <= 'd0;
			  inner_proc_count <= 'd0;
              outer_proc_count <= 'd0;
              mean <= 'd0;
              varience <= 'd0;
              var_fresh <= 1'd0;
              v_size_latched <= 'd0;
         end
         else begin
            
            if(outer_proc_count == 'd0) //If you have finished one packet, keep loading v_size until a new one starts
                outer_proc_count <= v_size_latched;
            else begin                   
                if(difference_mean_valid[0]) begin //when the input is valid, move the count
                    if(inner_proc_count < ROW_COUNT-1)
                        inner_proc_count <= inner_proc_count +1;
                    else begin
                        inner_proc_count <= 'd0;
                        outer_proc_count <= outer_proc_count -1;
                    end
                end
            end
            

            if(outer_ip_count == 'd0) begin //If you have finished one packet, keep loading v_size until a new one starts
                outer_ip_count <= v_size;
                v_size_latched <= v_size;
                var_fresh <= 1'd0;
            end
            else begin
                if(ivar_ready && ivar_valid) begin
                    mean[inner_ip_count] <= imean_value;
                    varience[inner_ip_count] <= ivar_value;
                    var_fresh <= 1'd1;
                end
                    
                if((var_fresh || ivar_ready && ivar_valid) && final_valid) begin //we are always reading in multiples of ROW_COUNT
                    if(inner_ip_count < ROW_COUNT-1)
                        inner_ip_count <= inner_ip_count +1;
                    else begin
                        inner_ip_count <= 'd0;
                        outer_ip_count <= outer_ip_count -1;
                        if(outer_ip_count == 'd1)
                            var_fresh <= 1'd0;
                    end
                end
            end
         end
    end
    
    
endmodule