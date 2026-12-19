
//Softmax Unit

import main_pkg::*;

module sm_max_calc #(
    parameter ROW_COUNT = 20)
   (

    input                                    clk,
    input                                    rstn,
    
    //Input FIFO read interface
    input                                    max_valid,
    output  logic                            max_rdy,
    input  [N*DATA_WIDTH - 1 : 0]            ififo_data,   
    
    input  [$clog2(MAX_V_SIZE)-1:0]          v_size, 
    output logic [$clog2(MAX_V_SIZE)-1:0]    v_size_out, 
    input                                    v_size_rd,

    //Output FIFO read interface
    output logic                             out_valid,
    output logic [DATA_WIDTH - 1 : 0]        out_max,
    input                                    out_ready

    );

    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //Signals and Declarations
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++   

    logic [$clog2(MAX_V_SIZE)-1:0]          v_size_latch; 

    logic [$clog2(MAX_V_SIZE)-1:0]          outer_ip_count;
    logic [$clog2(ROW_COUNT)-1:0]           inner_ip_count;
    
    logic [$clog2(MAX_V_SIZE)-1:0]          outer_proc_count;
    logic [$clog2(ROW_COUNT)-1:0]           inner_proc_count;
    
    logic [$clog2(ROW_COUNT)-1:0]           inner_op_count;
    logic [$clog2(MAX_V_SIZE)-1:0]          outer_op_count;
    
    logic [DATA_WIDTH-1:0]         new_max_candidate, curr_max_candidate;
    logic [ROW_COUNT-1:0][DATA_WIDTH-1:0]    max_candidate_reg;
    logic [N/2-1:0][DATA_WIDTH-1:0]    stage1_values;
    logic [N/4-1:0][DATA_WIDTH-1:0]    stage2_values;
    logic [N/8-1:0][DATA_WIDTH-1:0]    stage3_values;
    logic [N/2-1:0]                    stage1_valid;
    logic [N/4-1:0]                    stage2_valid;
    logic [N/8-1:0]                    stage3_valid;
    logic                              max_acc_valid;
    logic                              v_size_wr, v_size_wr_dly;
    logic clear_acc;
    
    assign max_rdy = 1'd1;
    assign curr_max_candidate = clear_acc ? 'h7fc00000 : max_candidate_reg[inner_proc_count];

    generate
    if (DATA_WIDTH == 32) begin : XIL_MAX_FIFO
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //MAX comp1
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    for(genvar j = 0; j < N/2; j++) begin : MAX_cmp1
        FP32_MAX_WRAP first_max(
            .aclk(clk),
            .aresetn(rstn), 
            .s_axis_a_tdata(ififo_data[(N-2*j)*DATA_WIDTH-1:(N-2*j-1)*DATA_WIDTH]),
            .s_axis_a_tvalid(max_valid),
            .s_axis_a_tready(),
            .s_axis_b_tdata(ififo_data[(N-2*j-1)*DATA_WIDTH-1:(N-2*j-2)*DATA_WIDTH]),
            .s_axis_b_tvalid(max_valid),
            .s_axis_b_tready(),
            .m_axis_result_tdata(stage1_values[j]),
            .m_axis_result_tvalid(stage1_valid[j]),
            .m_axis_result_tready(1'd1)
    );
    end
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //MAX comp2
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    for(genvar j = 0; j < N/4; j++) begin : MAX_cmp2
        FP32_MAX_WRAP second_max(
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
    //MAX comp3
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    for(genvar j = 0; j < N/8; j++) begin : MAX_cmp3
        FP32_MAX_WRAP third_max(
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
    //MAX acc
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
        FP32_MAX_WRAP acc_max(
            .aclk(clk),
            .aresetn(rstn), 
            .s_axis_a_tdata(stage3_values),
            .s_axis_a_tvalid(stage3_valid),
            .s_axis_a_tready(),
            .s_axis_b_tdata(curr_max_candidate),
            .s_axis_b_tvalid(stage3_valid),
            .s_axis_b_tready(),
            .m_axis_result_tdata(new_max_candidate),
            .m_axis_result_tvalid(max_acc_valid),
            .m_axis_result_tready(1'd1)
    );
    end
    else begin //16 bit
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //MAX comp1
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    for(genvar j = 0; j < N/2; j++) begin : MAX_cmp1
        FP16_MAX_WRAP first_max(
            .aclk(clk),
            .aresetn(rstn), 
            .s_axis_a_tdata(ififo_data[(N-2*j)*DATA_WIDTH-1:(N-2*j-1)*DATA_WIDTH]),
            .s_axis_a_tvalid(max_valid),
            .s_axis_a_tready(),
            .s_axis_b_tdata(ififo_data[(N-2*j-1)*DATA_WIDTH-1:(N-2*j-2)*DATA_WIDTH]),
            .s_axis_b_tvalid(max_valid),
            .s_axis_b_tready(),
            .m_axis_result_tdata(stage1_values[j]),
            .m_axis_result_tvalid(stage1_valid[j]),
            .m_axis_result_tready(1'd1)
    );
    end
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //MAX comp2
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    for(genvar j = 0; j < N/4; j++) begin : MAX_cmp2
        FP16_MAX_WRAP second_max(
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
    //MAX comp3
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    for(genvar j = 0; j < N/8; j++) begin : MAX_cmp3
        FP16_MAX_WRAP third_max(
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
    //MAX acc
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
        FP16_MAX_WRAP acc_max(
            .aclk(clk),
            .aresetn(rstn), 
            .s_axis_a_tdata(stage3_values),
            .s_axis_a_tvalid(stage3_valid),
            .s_axis_a_tready(),
            .s_axis_b_tdata(curr_max_candidate),
            .s_axis_b_tvalid(stage3_valid),
            .s_axis_b_tready(),
            .m_axis_result_tdata(new_max_candidate),
            .m_axis_result_tvalid(max_acc_valid),
            .m_axis_result_tready(1'd1)
    );
    end
    endgenerate
    
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //SM MAX input control "FSM"
    // -- tracks number of incoming native vectors, 
    // -- fetches next data
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++

    always_ff @(posedge clk) begin
         if(!rstn) begin
              inner_ip_count <= 'd0;
              outer_ip_count <= 'd0;
              v_size_latch <= 'd0;
         end
         else begin
                
            if(outer_ip_count == 'd0) begin //If you have finished one packet, keep loading v_size until a new one starts
                outer_ip_count <= v_size;
                v_size_latch <= v_size;
            end
            else begin    
                if(max_valid) begin //we are always reading in multiples of ROW_COUNT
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
    //SM MAX processing control "FSM"
    // -- tracks number of incoming native vectors, 
    // -- clears max_acc when neccessary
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
    //SM MAX output control "FSM"
    // -- tracks number of incoming native vectors, 
    // -- sets output valid
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    assign output_valid = (outer_op_count == 1) ? 1'b1 : 1'b0; //if the outer count is 1, then we are comparing the last values
    always_ff @(posedge clk) begin
         if(!rstn) begin
              inner_op_count <= 'd0;
              outer_op_count <= 'd0;
              max_candidate_reg <= 'd0;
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
                if(max_acc_valid) begin //we are always reading in multiples of ROW_COUNT
                    
                    max_candidate_reg[inner_op_count] <= new_max_candidate;
                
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
        if(FPGA_TYPE == XIL) begin   : XIL_MAX_OP_FIFO
        
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //Output FIFO
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
        
            axis_32bit_fifo sm_max_ofifo (
                .s_axis_aclk          (clk),      
                .s_axis_aresetn       (rstn),  
                .s_axis_tvalid   (output_valid),  
                .s_axis_tready   (),  
                .s_axis_tdata    (new_max_candidate),    
                .m_axis_tvalid   (out_valid),  
                .m_axis_tready   (out_ready),  
                .m_axis_tdata    (out_max)    
                );
                
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //VSIZE FIFO
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
                
            axis_32bit_fifo sm_max_vsize_fifo (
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

    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //Output FIFO
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    logic out_empty, v_size_empty;
    assign out_valid = !out_empty;
    SCALAR_FIFO_ALT sm_max_ofifo (
       .clock           (clk),      
       .wrreq           (output_valid),  
       .usedw           (),  
       .data            (new_max_candidate),   
       .empty           (out_empty),
       .rdreq           (out_ready && out_valid),  
       .q               (out_max)    
    );
    
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //VSIZE FIFO
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    logic v_size_out_data;
    assign v_size_out = (v_size_empty == 1) ? 'b0 : v_size_out_data;
    SCALAR_FIFO_ALT sm_max_vsize_fifo (
       .clock           (clk),      
       .wrreq           (!v_size_wr && v_size_wr_dly),  
       .usedw           (),  
       .data            (v_size_latch),   
       .empty           (v_size_empty),
       .rdreq           (v_size_rd),  
       .q               (v_size_out_data)    
    );
    end
    endgenerate
    
endmodule
