
//Softmax Unit

import main_pkg::*;

module softmax #(
    parameter ROW_COUNT = 20,
    parameter READ_LATENCY = VRF_RD_LATENCY)
   (

    input                                    clk,
    input                                    rstn,
    
    //Scalar Fetch stage -> SM interface, configuration packet
    input sf_softmax_config                  sm_config_packet,
    input                                    sf_sm_inst_valid,
    
    //SM -> Decoder structural halt feedback
    output                                   sm_dec_inst_ready,

    //VRF interface
    input  ramWr_intf                        softmax_vrf_ramWr,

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
    
    logic [N*DATA_WIDTH-1:0]  max_ififo_data;
    
    logic                     max_valid;
    logic [DATA_WIDTH-1:0]    max_value;
    logic                     max_ready;
    
    logic                     d_max_valid;
    logic [DATA_WIDTH-1:0]    d_max_value;
    logic                     d_max_ready;
    
    logic                     den_valid;
    logic [DATA_WIDTH-1:0]    den_value;
    logic                     den_ready;
    
    logic                     numer_fifo_valid;
    logic [N*DATA_WIDTH-1:0]  numer_fifo_data;
    logic                     numer_fifo_ready;
    
    logic                     numer_ofifo_valid;
    logic [N*DATA_WIDTH-1:0]  numer_ofifo_data;
    logic                     numer_ofifo_ready;
    
    logic                     denom_fifo_valid;
    logic [N*DATA_WIDTH-1:0]  denom_fifo_data;
    logic                     denom_fifo_ready;
    
    logic                     max_fifo_valid;
    logic [N*DATA_WIDTH-1:0]  max_fifo_data;
    logic                     max_fifo_ready;
    
    logic [READ_LATENCY-1:0]  fifo_valid, op_fifo_valid;

    logic [$bits(sf_softmax_config)-1:0] sm_inst_data;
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
    logic                       sm_done, sm_done_dly;

    logic [$clog2(MAX_V_SIZE)-1:0]         v_size_imax;
    logic                                  v_size_iden_rd;
    logic [$clog2(MAX_V_SIZE)-1:0]         v_size_iden;
    logic [$clog2(MAX_V_SIZE)-1:0]         v_size_inum;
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
        if(FPGA_TYPE == XIL) begin : XIL_SM_IP_MEM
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
            .ena(softmax_vrf_ramWr.ena),  
            .wea(softmax_vrf_ramWr.wea),        
            .addra(softmax_vrf_ramWr.waddr[$clog2(SM_VRF_DEPTH)-1:0]), 
            .dina(softmax_vrf_ramWr.wdata), 
        
            //PORT B connected with SM CTRL interface       
            .clkb(clk),              
            .addrb(vrf_addr[$clog2(SM_VRF_DEPTH)-1:0]), 
            .doutb(max_ififo_data),            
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
            .ena(numer_ofifo_valid & numer_ofifo_ready),  
            .wea(numer_ofifo_valid & numer_ofifo_ready),        
            .addra(rewrite_vrf_addr), 
            .dina(numer_ofifo_data), 
        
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
            SOFTMAX_DPRAM_ALT sm_input_vrf (
            .clock           (clk),      
            .wren            (softmax_vrf_ramWr.wea),  
            .wraddress       (softmax_vrf_ramWr.waddr[$clog2(SM_VRF_DEPTH)-1:0]),  
            .data            (softmax_vrf_ramWr.wdata),    
            .rdaddress       (vrf_addr[$clog2(SM_VRF_DEPTH)-1:0]),   
            .q               (max_ififo_data)    
            );
            
            SOFTMAX_DPRAM_ALT sm_output_vrf ( //this only needs to be large enough to store 1 value
            .clock           (clk),      
            .wren            (numer_ofifo_valid & numer_ofifo_ready),  
            .wraddress       (rewrite_vrf_addr),  
            .data            (numer_ofifo_data),    
            .rdaddress       (op_vrf_addr),   
            .q               (wr_ofifo_data)    
            );
        end
    endgenerate
    
assign numer_ofifo_ready = 1'b1; 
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
        if(numer_ofifo_valid & numer_ofifo_ready) begin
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
        if(FPGA_TYPE == XIL) begin : XIL_SM_NUM_FIFO
        
            datapath_fifo_deep sm_max_data_fifo (
                .s_aclk          (clk),      
                .s_aresetn       (rstn),  
                .s_axis_tvalid   (fifo_valid[READ_LATENCY-1]),  
                .s_axis_tready   (),  
                .s_axis_tdata    (max_ififo_data),    
                .m_axis_tvalid   (max_fifo_valid),  
                .m_axis_tready   (max_fifo_ready),  
                .m_axis_tdata    (max_fifo_data)    
                );
                
            datapath_fifo_deep sm_denom_data_fifo (
                .s_aclk          (clk),      
                .s_aresetn       (rstn),  
                .s_axis_tvalid   (fifo_valid[READ_LATENCY-1]),  
                .s_axis_tready   (),  
                .s_axis_tdata    (max_ififo_data),    
                .m_axis_tvalid   (denom_fifo_valid),  
                .m_axis_tready   (denom_fifo_ready),  
                .m_axis_tdata    (denom_fifo_data)    
                );
                
            datapath_fifo_deep sm_numer_data_fifo (
                .s_aclk          (clk),      
                .s_aresetn       (rstn),  
                .s_axis_tvalid   (fifo_valid[READ_LATENCY-1]),  
                .s_axis_tready   (bottleneck_clr),  
                .s_axis_tdata    (max_ififo_data),    
                .m_axis_tvalid   (numer_fifo_valid),  
                .m_axis_tready   (numer_fifo_ready),  
                .m_axis_tdata    (numer_fifo_data)    
                );
    
    
        end
        else begin
        logic max_fifo_empty, denom_fifo_empty, numer_fifo_empty;
        logic [12:0]              FIFO_FULL;
        assign max_fifo_valid = !max_fifo_empty;
        assign bottleneck_clr = !FIFO_FULL[12];
        VECTOR_FIFO_ALT sm_max_data_fifo (
            .clock           (clk),      
            .wrreq           (fifo_valid[READ_LATENCY-1]),  
            .usedw           (),  
            .data            (max_ififo_data),    
            .empty           (max_fifo_empty),  
            .rdreq           (max_fifo_ready && max_fifo_valid),  
            .q               (max_fifo_data)    
            );
        assign denom_fifo_valid = !denom_fifo_empty;
        VECTOR_FIFO_ALT sm_denom_data_fifo (
            .clock           (clk),      
            .wrreq           (fifo_valid[READ_LATENCY-1]),  
            .usedw           (),  
            .data            (max_ififo_data),    
            .empty           (denom_fifo_empty),  
            .rdreq           (denom_fifo_ready && denom_fifo_valid),  
            .q               (denom_fifo_data)    
            );
        assign numer_fifo_valid = !numer_fifo_empty;
        VECTOR_FIFO_ALT sm_numer_data_fifo (
            .clock           (clk),      
            .wrreq           (fifo_valid[READ_LATENCY-1]),  
            .usedw           (FIFO_FULL),  
            .data            (max_ififo_data),    
            .empty           (numer_fifo_empty),  
            .rdreq           (numer_fifo_ready && numer_fifo_valid),  
            .q               (numer_fifo_data)    
            );
        end
    endgenerate
    

    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //MAX unit
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    sm_max_calc sm_max_inst
    (
        .clk(clk),
        .rstn(rstn),
        
        .max_valid          (max_fifo_valid),
        .max_rdy            (max_fifo_ready),
        .ififo_data         (max_fifo_data),             
        
        .v_size             (v_size_imax),
        .v_size_out         (v_size_iden),
        .v_size_rd          (v_size_iden_rd),
        
        .out_valid          (max_valid),
        .out_max            (max_value),
        .out_ready          (max_ready)
    );
    
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //Denominator unit
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    sm_den_calc sm_denom_inst
    (         
      .clk(clk),
      .rstn(rstn),
      
      .iden_valid            (denom_fifo_valid),
      .iden_rdy              (denom_fifo_ready),
      .ififo_data           (denom_fifo_data),
      
      .imax_valid           (max_valid),
      .imax_value           (max_value),
      .imax_ready           (max_ready),
      
      .v_size               (v_size_iden),
      .v_size_out           (v_size_inum),
      .input_v_size_rd            (v_size_iden_rd),
      
      .omax_valid           (d_max_valid),
      .omax_value           (d_max_value),
      .omax_ready           (d_max_ready),
      
      .den_valid            (den_valid),
      .out_den              (den_value),
      .den_ready            (den_ready)
    );
    
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //Numerator unit
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
  
    sm_numer_calc sm_numer_inst
    (
     .clk(clk),
     .rstn(rstn),
     
     .num_valid             (numer_fifo_valid),
     .num_rdy               (numer_fifo_ready),
     .ififo_data            (numer_fifo_data),
     
     .imax_valid            (d_max_valid),
     .imax_value            (d_max_value),
     .imax_ready            (d_max_ready),
     
     .iden_valid            (den_valid),
     .iden_value            (den_value),
     .iden_ready            (den_ready),
     
     .v_size                (v_size_inum),
     
     .rd_ofifo_valid   (numer_ofifo_valid),
     .rd_ofifo_data    (numer_ofifo_data),
     .rd_ofifo_ready   (numer_ofifo_ready)
    );
    
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //instruction FIFO
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    assign sm_inst_data = sm_config_packet;   //flatten struct
    generate
        if(FPGA_TYPE == XIL) begin   : XIL_SM_inst_FIFO
        
            inst_fifo sm_inst_fifo (
                .s_aclk            (clk),      
                .s_aresetn         (rstn),  
                .s_axis_tvalid     (sf_sm_inst_valid),  
                .s_axis_tready     (sm_dec_inst_ready),  
                .s_axis_tdata      ({{(64-$bits(sm_config_packet)){1'b0}},sm_inst_data}),    
                .m_axis_tvalid     (new_inst_valid),  
                .m_axis_tready     (new_inst_fetch),  
                .m_axis_tdata      (new_inst_data)    
                );
            assign rewrite_v_size = rewrite_v_size_raw;
            inst_fifo sm_output_inst_fifo (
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
            logic new_inst_empty, rewrite_empty;
            logic [3:0]               INST_FIFO_FULL;
            assign sm_dec_inst_ready = !(INST_FIFO_FULL[3]);
            assign new_inst_valid = !new_inst_empty;
            assign rewrite_v_size = (rewrite_empty == 1) ? 'd0 : rewrite_v_size_raw;
            INST_FIFO_ALT sm_inst_fifo (
                .clock             (clk),      
                .wrreq             (sf_sm_inst_valid),   
                .usedw             (INST_FIFO_FULL),  
                .data              ({{(64-$bits(sm_config_packet)){1'b0}},sm_inst_data}),    
                .empty             (new_inst_empty),  
                .rdreq             (new_inst_fetch && new_inst_valid),  
                .q                 (new_inst_data)    
                );
            
            INST_FIFO_ALT sm_output_inst_fifo (
                .clock             (clk),      
                .wrreq             (en_op_inst),  
                .usedw             (),  
                .data              ({38'b0,vrf_offset,v_size}),    
                .empty             (rewrite_empty),  
                .rdreq             (rewrite_read),  
                .q                 ({rewrite_v_size_raw})    
                );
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
                   if(sm_done && new_inst_valid && bottleneck_clr) //was checking FIFO full here " && FIFO_FULL[12]==0"
                        next_state <= IDLE;
                   else if (sm_done && ~new_inst_valid)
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
              sm_done       <= 1'b0;
              sm_done_dly   <= 1'b0;
              curr_inst      <= 'd0;
              fifo_valid     <= 'd0;
              en_op_inst <= 1'd0;
         end
         else begin
         
              sm_done <= 1'b0;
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
                sm_done <= 1'b1;
              end

              //Next Instruction fetch
              en_inst_read_del <= en_inst_read;
              en_inst_read_del2 <= en_inst_read_del;
              
              //buffer to store current instruction
              if (new_inst_fetch)
                   curr_inst <= new_inst_data;

              //delay mfu_done to create a singe cycle pulse
              sm_done_dly <= sm_done;

         end
    end

    assign new_inst_fetch = en_inst_read && ~en_inst_read_del;
    
    always_comb begin
         en_inst_read = 1'b0;
         vrf_enb = 1'b0;
         v_size_imax = 'd0;
         case(next_state)
              IDLE : begin
              end

              FETCH_INST : begin
                   en_inst_read = 1'b1;
              end

              ENABLE : begin
                   vrf_enb = 1'b1;
                   v_size_imax = v_size;
              end

              WAIT : begin
              end
            endcase
    end


    
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //Current Instruction decoding
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    assign curr_inst_packet = curr_inst;  //repack data packing into struct

    assign sm_start         = curr_inst_packet.start_softmax;
    assign v_size           = curr_inst_packet.v_size;
    assign vrf_offset       = curr_inst_packet.base_addr;


    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //Exec Status from Current Instruction
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    assign exec_status_packet.tid3         = 0;
    assign exec_status_packet.tid2         = 0;
    assign exec_status_packet.tid1         = curr_inst_packet.chk_tid1;
    assign exec_status_packet.clr_sb_tid3  = 0;
    assign exec_status_packet.clr_sb_tid2  = 0;
    assign exec_status_packet.clr_sb_tid1  = curr_inst_packet.clr_sb_chk_tid1;
    assign exec_status_packet.done         = sm_done && ~sm_done_dly;
    
    
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    //Output FIFO
    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    generate
        if(FPGA_TYPE == XIL) begin   : XIL_SM_OP_FIFO
        
            datapath_fifo_deep sm_ofifo (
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
            logic                     rd_ofifo_empty;
            logic [12:0]              OP_FIFO_FULL;
            assign wr_ofifo_ready = !(OP_FIFO_FULL[12]);
            assign rd_ofifo_valid = !rd_ofifo_empty;
            VECTOR_FIFO_ALT sm_ofifo (
                .clock           (clk),      
                .wrreq           (wr_ofifo_valid),  
                .usedw           (OP_FIFO_FULL),  
                .data            (wr_ofifo_data),    
                .empty           (rd_ofifo_empty),  
                .rdreq           (rd_ofifo_ready && rd_ofifo_valid),  
                .q               (rd_ofifo_data)    
                );
        end
    endgenerate
endmodule
