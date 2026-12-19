
//Layer Norm Unit

import main_pkg::*;

module layernorm #(
    parameter ROW_COUNT = 20,
    parameter READ_LATENCY = VRF_RD_LATENCY)
   (

    input                                    clk,
    input                                    rstn,
    
    //Scalar Fetch stage -> LN interface, configuration packet
    input sf_softmax_config                  ln_config_packet,
    input                                    sf_ln_inst_valid,
    
    //SM -> Decoder structural halt feedback
    output                                   ln_dec_inst_ready,

    //VRF interface
    input  ramWr_intf                        layernorm_vrf_ramWr,

    //Output FIFO read interface
    output logic                             rd_ofifo_valid,
    output logic [N*DATA_WIDTH - 1 : 0]      rd_ofifo_data,
    input                                    rd_ofifo_ready,

    //Exec status to scoreboard
    output exec_status                       exec_status_packet

    );

    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //Signals and Declarations
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++  
    
    
    logic                     wr_ofifo_valid;
    logic [N*DATA_WIDTH-1:0]  wr_ofifo_data;
    logic                     wr_ofifo_ready;
    
    logic [N*DATA_WIDTH-1:0]  mean_ififo_data;
    
    logic                     mean_valid;
    logic [DATA_WIDTH-1:0]    mean_value;
    logic                     mean_ready;
    
    logic                     var_mean_valid;
    logic [DATA_WIDTH-1:0]    var_mean_value;
    logic                     var_mean_ready;
    
    logic                     var_valid;
    logic [DATA_WIDTH-1:0]    var_value;
    logic                     var_ready;
    
    logic                     final_fifo_valid;
    logic [N*DATA_WIDTH-1:0]  final_fifo_data;
    logic                     final_fifo_ready;
    
    logic                     final_ofifo_valid;
    logic [N*DATA_WIDTH-1:0]  final_ofifo_data;
    logic                     final_ofifo_ready;
    
    logic                     var_fifo_valid;
    logic [N*DATA_WIDTH-1:0]  var_fifo_data;
    logic                     var_fifo_ready;
    
    logic                     mean_fifo_valid;
    logic [N*DATA_WIDTH-1:0]  mean_fifo_data;
    logic                     mean_fifo_ready;
    
    logic [READ_LATENCY-1:0]  fifo_valid, op_fifo_valid;

    logic [$bits(sf_softmax_config)-1:0] ln_inst_data;
    logic [$bits(sf_softmax_config)-1:0] curr_inst;
    
    logic                                new_inst_valid;
    logic                                new_inst_fetch;
    logic [$bits(sf_softmax_config)-1:0] new_inst_data;
    
    sf_softmax_config                   curr_inst_packet;
    
    logic bottleneck_clr;

    logic [$clog2(MAX_V_SIZE)-1:0]  inp_vsize_cntr;
    logic [$clog2(ROW_COUNT):0]           row_counter;
    logic                       en_inst_read, en_inst_read_del, en_inst_read_del2;
    logic                       vrf_enb, en_op_inst;
    logic                       ln_done, ln_done_dly;

    logic [$clog2(MAX_V_SIZE)-1:0]         v_size_imean;
    logic                                  v_size_ivar_rd;
    logic [$clog2(MAX_V_SIZE)-1:0]         v_size_ivar;
    logic [$clog2(MAX_V_SIZE)-1:0]         v_size_ifinal;
    logic [$clog2(MAX_V_SIZE)-1:0]         v_size;
    logic [MAX_VRF_DEPTH_SIZE-1:0]         vrf_offset;
    logic [MAX_VRF_DEPTH_SIZE-1:0]         vrf_addr;
    
    logic [$clog2(MAX_V_SIZE)-1:0]         output_v_size;
    logic [$clog2(MAX_V_SIZE)-1:0]         op_vsize_cntr;
    logic [$clog2(ROW_COUNT):0]            op_row_counter;
    logic [MAX_VRF_DEPTH_SIZE-1:0]         op_vrf_addr;
    logic                                  op_vrf_enb, rewrite_read;
    
    logic [$clog2(MAX_V_SIZE)-1:0]         rewrite_v_size, rewrite_v_size_raw;
    logic [$clog2(MAX_V_SIZE)-1:0]         rewrite_vsize_cntr;
    logic [$clog2(ROW_COUNT):0]            rewrite_row_counter;
    logic [MAX_VRF_DEPTH_SIZE-1:0]         rewrite_vrf_addr;
    
    generate
        if(FPGA_TYPE == XIL) begin : XIL_LN_IP_MEM
            //VRF file Xilinx 
            
            xpm_memory_sdpram #(
            .ADDR_WIDTH_A($clog2(SM_VRF_DEPTH)),  
            .ADDR_WIDTH_B($clog2(SM_VRF_DEPTH)),  
            .BYTE_WRITE_WIDTH_A(N*DATA_WIDTH),  
            .MEMORY_PRIMITIVE("auto"),      
            .MEMORY_SIZE(SM_VRF_DEPTH*N*DATA_WIDTH),    
            .READ_DATA_WIDTH_B(N*DATA_WIDTH),   
            .READ_LATENCY_B(VRF_RD_LATENCY),      
            .WRITE_DATA_WIDTH_A(N*DATA_WIDTH)
            )
            sm_input_vrf (
            .dbiterrb(),  
            .sbiterrb(),        
                            
            //PORT A connected with Tensor Manager interface       
            .clka(clk),    
            .ena(layernorm_vrf_ramWr.ena),  
            .wea(layernorm_vrf_ramWr.wea),        
            .addra(layernorm_vrf_ramWr.waddr[$clog2(SM_VRF_DEPTH)-1:0]), 
            .dina(layernorm_vrf_ramWr.wdata), 
        
            //PORT B connected with SM CTRL interface       
            .clkb(clk),              
            .addrb(vrf_addr[$clog2(SM_VRF_DEPTH)-1:0]), 
            .doutb(mean_ififo_data),            
            .enb(vrf_enb),     
                                    
            .injectdbiterra(1'b0), 
            .injectsbiterra(1'b0),
            .regceb(1'b0),
            .rstb(~rstn),         
            .sleep(1'b0)  
            );
            
            xpm_memory_sdpram #(
            .ADDR_WIDTH_A($clog2(SM_VRF_DEPTH)),  
            .ADDR_WIDTH_B($clog2(SM_VRF_DEPTH)),  
            .BYTE_WRITE_WIDTH_A(N*DATA_WIDTH),  
            .MEMORY_PRIMITIVE("auto"),      
            .MEMORY_SIZE(SM_VRF_DEPTH*N*DATA_WIDTH),    
            .READ_DATA_WIDTH_B(N*DATA_WIDTH),   
            .READ_LATENCY_B(VRF_RD_LATENCY),      
            .WRITE_DATA_WIDTH_A(N*DATA_WIDTH)
            )
            sm_output_vrf (
            .dbiterrb(),  
            .sbiterrb(),        
                            
            //PORT A connected with Tensor Manager interface       
            .clka(clk),    
            .ena(final_ofifo_valid & final_ofifo_ready),  
            .wea(final_ofifo_valid & final_ofifo_ready),        
            .addra(rewrite_vrf_addr), 
            .dina(final_ofifo_data), 
        
            //PORT B connected with SM CTRL interface       
            .clkb(clk),              
            .addrb(op_vrf_addr), 
            .doutb(wr_ofifo_data),            
            .enb(op_vrf_enb),     
                                    
            .injectdbiterra(1'b0), 
            .injectsbiterra(1'b0),
            .regceb(1'b0),
            .rstb(~rstn),         
            .sleep(1'b0)  
            );
            
        end
        else begin
        end
    endgenerate
    
assign final_ofifo_ready = 1'b1; 
assign wr_ofifo_valid = op_fifo_valid[READ_LATENCY-1];
always_ff @(posedge clk) begin
    if(!rstn) begin
        op_row_counter <= 'd0;
        output_v_size <= 'd0;
        op_vsize_cntr  <= 'd0;
        op_vrf_addr   <= 'd0;
        op_fifo_valid  <= 'd0;
        rewrite_vrf_addr  <= 'd0;
        rewrite_row_counter <= 'd0;
        rewrite_vsize_cntr <= 'd0;
        rewrite_read <= 1'b0;
        op_vrf_enb <= 1'b0;
     end
     else begin
          
        rewrite_read <= 1'b0;  
        op_fifo_valid <= {op_vrf_enb}; //Account for read latency
        
        //BRAM to FIFO CNTLR    
        if(op_vrf_enb) begin
            if(op_row_counter == ROW_COUNT-1) begin //only move forward on reads that are acknowledged as ready
                op_row_counter <= 'd0;
                if(op_vsize_cntr == output_v_size -1) begin
                    op_vsize_cntr <= 'd0;
                    op_vrf_addr <= 'd0;
                    op_vrf_enb <= 1'b0;
                end else begin
                op_vrf_addr <= op_vrf_addr + 1;
                op_vsize_cntr <= op_vsize_cntr + 1;
                end
            end
            else begin
                op_row_counter <= op_row_counter + 1;
                op_vrf_addr <= op_vrf_addr + 1;
            end
        end
          
        //Rewrite CNTLR  
        if(final_ofifo_valid & final_ofifo_ready) begin
            if(rewrite_row_counter == ROW_COUNT-1) begin //only move forward on reads that are acknowledged as ready
                rewrite_row_counter <= 'd0;
                output_v_size <= rewrite_v_size;
                if(rewrite_vsize_cntr == rewrite_v_size -1) begin
                    rewrite_vsize_cntr <= 'd0;
                    rewrite_vrf_addr <= 'd0;
                    rewrite_read <= 1'b1;
                    op_vrf_enb <= 1'b1;
                end else begin
                    rewrite_vsize_cntr <= rewrite_vsize_cntr + 1;
                    rewrite_vrf_addr <= rewrite_vsize_cntr + 1;
                end
            end
            else begin
                rewrite_row_counter <= rewrite_row_counter + 1;
                rewrite_vrf_addr <= rewrite_vrf_addr + rewrite_v_size;
            end
        end
    end
end
    
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //Input FIFOs
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    generate
        if(FPGA_TYPE == XIL) begin : XIL_LN_TOP_FIFO
        
            datapath_fifo_deep ln_mean_data_fifo (
                .s_aclk          (clk),      
                .s_aresetn       (rstn),  
                .s_axis_tvalid   (fifo_valid[READ_LATENCY-1]),  
                .s_axis_tready   (),  
                .s_axis_tdata    (mean_ififo_data),    
                .m_axis_tvalid   (mean_fifo_valid),  
                .m_axis_tready   (mean_fifo_ready),  
                .m_axis_tdata    (mean_fifo_data)    
                );
                
            datapath_fifo_deep ln_var_data_fifo (
                .s_aclk          (clk),      
                .s_aresetn       (rstn),  
                .s_axis_tvalid   (fifo_valid[READ_LATENCY-1]),  
                .s_axis_tready   (),  
                .s_axis_tdata    (mean_ififo_data),    
                .m_axis_tvalid   (var_fifo_valid),  
                .m_axis_tready   (var_fifo_ready),  
                .m_axis_tdata    (var_fifo_data)    
                );
                
            datapath_fifo_deep ln_final_data_fifo (
                .s_aclk          (clk),      
                .s_aresetn       (rstn),  
                .s_axis_tvalid   (fifo_valid[READ_LATENCY-1]),  
                .s_axis_tready   (bottleneck_clr),  
                .s_axis_tdata    (mean_ififo_data),    
                .m_axis_tvalid   (final_fifo_valid),  
                .m_axis_tready   (final_fifo_ready),  
                .m_axis_tdata    (final_fifo_data)    
                );
    
    
        end
        else begin
        end
    endgenerate
    

    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //Mean unit
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    ln_mean_calc ln_mean_inst
    (
        .clk(clk),
        .rstn(rstn),
        
        .mean_valid          (mean_fifo_valid),
        .mean_rdy            (mean_fifo_ready),
        .ififo_data         (mean_fifo_data),             
        
        .v_size             (v_size_imean),
        .v_size_out         (v_size_ivar),
        .v_size_rd          (v_size_ivar_rd),
        
        .out_valid          (mean_valid),
        .out_mean           (mean_value),
        .out_ready          (mean_ready)
    );
    
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //Varience unit
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    ln_std_calc ln_std_inst
    (         
      .clk(clk),
      .rstn(rstn),
      
      .ivar_valid            (var_fifo_valid),
      .ivar_rdy              (var_fifo_ready),
      .ififo_data            (var_fifo_data),
      
      .imean_valid           (mean_valid),
      .imean_value           (mean_value),
      .imean_ready           (mean_ready),
      
      .v_size               (v_size_ivar),
      .v_size_out           (v_size_ifinal),
      .input_v_size_rd      (v_size_ivar_rd),
      
      .omean_valid           (var_mean_valid),
      .omean_value           (var_mean_value),
      .omean_ready           (var_mean_ready),
      
      .var_valid            (var_valid),
      .out_var              (var_value),
      .var_ready            (var_ready)
    );
    
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //Final unit
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
  
    ln_final_calc ln_final_inst
    (
     .clk(clk),
     .rstn(rstn),
     
     .final_valid             (final_fifo_valid),
     .final_rdy               (final_fifo_ready),
     .ififo_data            (final_fifo_data),
     
     .imean_valid            (var_mean_valid),
     .imean_value            (var_mean_value),
     .imean_ready            (var_mean_ready),
     
     .ivar_valid            (var_valid),
     .ivar_value            (var_value),
     .ivar_ready            (var_ready),
     
     .v_size                (v_size_ifinal),
     
     .rd_ofifo_valid   (final_ofifo_valid),
     .rd_ofifo_data    (final_ofifo_data),
     .rd_ofifo_ready   (final_ofifo_ready)
    );
    
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //instruction FIFO
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    assign ln_inst_data = ln_config_packet;   //flatten struct
    generate
        if(FPGA_TYPE == XIL) begin  : XIL_LN_INST_FIFO
        
            inst_fifo ln_inst_fifo (
                .s_aclk            (clk),      
                .s_aresetn         (rstn),  
                .s_axis_tvalid     (sf_ln_inst_valid),  
                .s_axis_tready     (ln_dec_inst_ready),  
                .s_axis_tdata      ({{(64-$bits(ln_config_packet)){1'b0}},ln_inst_data}),    
                .m_axis_tvalid     (new_inst_valid),  
                .m_axis_tready     (new_inst_fetch),  
                .m_axis_tdata      (new_inst_data)    
                );
            assign rewrite_v_size = rewrite_v_size_raw;
            inst_fifo ln_output_inst_fifo (
                .s_aclk            (clk),      
                .s_aresetn         (rstn),  
                .s_axis_tvalid     (en_op_inst),  
                .s_axis_tready     (),  
                .s_axis_tdata      ({38'b0,vrf_offset,v_size}),    
                .m_axis_tvalid     (),  
                .m_axis_tready     (rewrite_read),  
                .m_axis_tdata      ({rewrite_v_size_raw})    
                );
        end 
        else begin 
        end
    endgenerate
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //Main SM control FSM
    // -- tracks number of incoming native vectors, 
    // -- enables SM1 operation, 
    // -- fetches next instruction
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    typedef  enum logic [2:0] {IDLE,  FETCH_INST, ENABLE, WAIT} state;
    state curr_state, next_state;

    always_comb begin
         case(curr_state)
              IDLE : begin
                   if(new_inst_valid && bottleneck_clr)  //fetch new instruction when available and not bottlenecked (&& FIFO_FULL[12]==0)
                        next_state = FETCH_INST;
                   else
                        next_state = IDLE;
              end

              FETCH_INST : begin
                   if(en_inst_read_del2)  
                        next_state = ENABLE;
                   else
                        next_state = FETCH_INST;
              end

              ENABLE : begin
                   if((inp_vsize_cntr == v_size))
                        next_state = WAIT;
                   else
                        next_state = ENABLE;
              end

              WAIT : begin
                   if(ln_done && new_inst_valid && bottleneck_clr) //was checking FIFO full here " && FIFO_FULL[12]==0"
                        next_state <= IDLE;
                   else if (ln_done && ~new_inst_valid)
                        next_state <= IDLE;
                   else
                        next_state <= WAIT;
                    
              end
          endcase
    end

    always_ff @(posedge clk) begin
         if(!rstn) begin
              curr_state       <= IDLE;
              en_inst_read_del <= 1'b0;
              en_inst_read_del2 <= 1'b0;
              inp_vsize_cntr <= 'd0;
              row_counter      <= 'd0;
              vrf_addr       <= 'd0;
              ln_done       <= 1'b0;
              ln_done_dly   <= 1'b0;
              curr_inst      <= 'd0;
              fifo_valid     <= 'd0;
              en_op_inst <= 1'd0;
         end
         else begin
         
              ln_done <= 1'b0;
              //FSM transition
              curr_state       <= next_state; //move FSM
              vrf_addr <= vrf_offset;
              
              fifo_valid <= {vrf_enb}; //Account for read latency
              
              if(next_state == ENABLE) begin //during the FIFO read states queue up the FIFO reads
                en_op_inst <= 1'd0;
              
                if(row_counter == 0 && inp_vsize_cntr == 0) begin
                    vrf_addr <= vrf_offset;
                    en_op_inst <= 1'd1;
                end
                
                if(row_counter == ROW_COUNT-1) begin //only move forward on reads that are acknowledged as ready
                    inp_vsize_cntr <= inp_vsize_cntr + 1;
                    row_counter <= 'd0;
                    vrf_addr <= vrf_offset + inp_vsize_cntr + 1;
                end
                else begin
                    row_counter <= row_counter + 1;
                    vrf_addr <= vrf_addr + v_size;
                end
              end
              
              if(next_state == WAIT) begin //clear the count
                inp_vsize_cntr <= 'd0;
                row_counter <= 'd0;
                ln_done <= 1'b1;
              end

              //Next Instruction fetch
              en_inst_read_del <= en_inst_read;
              en_inst_read_del2 <= en_inst_read_del;
              
              //buffer to store current instruction
              if (new_inst_fetch)
                   curr_inst <= new_inst_data;

              //delay mfu_done to create a singe cycle pulse
              ln_done_dly <= ln_done;

         end
    end

    assign new_inst_fetch = en_inst_read && ~en_inst_read_del;
    
    always_comb begin
         en_inst_read = 1'b0;
         vrf_enb = 1'b0;
         v_size_imean = 'd0;
         case(next_state)
              IDLE : begin
              end

              FETCH_INST : begin
                   en_inst_read = 1'b1;
              end

              ENABLE : begin
                   vrf_enb = 1'b1;
                   v_size_imean = v_size;
              end

              WAIT : begin
              end
            endcase
    end


    
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //Current Instruction decoding
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    assign curr_inst_packet = curr_inst;  //repack data packing into struct

    assign ln_start         = curr_inst_packet.start_softmax;
    assign v_size           = curr_inst_packet.v_size;
    assign vrf_offset       = curr_inst_packet.base_addr;


    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //Exec Status from Current Instruction
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    assign exec_status_packet.tid2         = 0;
    assign exec_status_packet.tid1         = curr_inst_packet.chk_tid1;
    assign exec_status_packet.clr_sb_tid2  = 0;
    assign exec_status_packet.clr_sb_tid1  = curr_inst_packet.clr_sb_chk_tid1;
    assign exec_status_packet.done         = ln_done && ~ln_done_dly;
    
    
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //Output FIFO
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    generate
        if(FPGA_TYPE == XIL) begin  : XIL_LN_OP_FIFO
        
            datapath_fifo_deep ln_ofifo (
                .s_aclk          (clk),      
                .s_aresetn       (rstn),  
                .s_axis_tvalid   (wr_ofifo_valid),  
                .s_axis_tready   (wr_ofifo_ready),  
                .s_axis_tdata    (wr_ofifo_data),    
                .m_axis_tvalid   (rd_ofifo_valid),  
                .m_axis_tready   (rd_ofifo_ready),  
                .m_axis_tdata    (rd_ofifo_data)    
                );
    
        end
        else begin
        end
    endgenerate
endmodule
