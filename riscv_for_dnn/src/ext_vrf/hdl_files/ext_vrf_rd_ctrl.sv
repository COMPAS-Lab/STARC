//This module is used for reading operands from ext VRF file based on V_RD instruction

import main_pkg::*;

module ext_vrf_rd_ctrl 
(
     input                      clk,
     input                      rstn,

     //V_RD configuration packet from schecduler/decoder
     input sf_extVrf_config     sf_extVrf_config_packet,
     input                      sf_extVrf_inst_valid,
     output logic               extVrf_dec_inst_ready,

     //VRF write interface
     input ramWr_intf           extVrf_wr_intf,

     //FIFO read interface from external switch
     output logic               data_fifo_rd_valid,          
     input                      data_fifo_rd_ready,          
     output [N*DATA_WIDTH-1:0]  data_fifo_rd_data,

     //Exec Status to SB
     output exec_status         extVrf_exec_status     
);

//------------------------------------------------------------------
//Signals and Declarations
//------------------------------------------------------------------
logic [$bits(sf_extVrf_config_packet)-1:0] v_rd_inst_data,new_inst_data,curr_inst;
logic                                      fetch, fetch_del;
logic                                      new_inst_valid, new_inst_fetch;
sf_extVrf_config                           curr_inst_packet;
logic                                      data_fifo_wr_valid;
logic                                      data_fifo_wr_ready;
logic [N*DATA_WIDTH-1:0]                   data_fifo_wr_data;
logic                                      reload_rd_dly_cntr;
logic [$clog2(VRF_RD_LATENCY):0]           rd_dly_cntr;
logic [MAX_VRF_DEPTH_SIZE-1:0]             addr_incr;
logic                                      vrf_rd_en;
logic [MAX_VRF_DEPTH_SIZE-1:0]             vrf_rd_addr;
logic [N*DATA_WIDTH-1:0]                   vrf_rd_dout;
logic                                      extVrf_rd_done;

//------------------------------------------------------------------
//VRF file
//------------------------------------------------------------------
xpm_memory_sdpram #(
       .ADDR_WIDTH_A($clog2(EXT_VRF_DEPTH)),  
       .ADDR_WIDTH_B($clog2(EXT_VRF_DEPTH)),  
       .BYTE_WRITE_WIDTH_A(N*DATA_WIDTH),  
       .MEMORY_PRIMITIVE("auto"),      
       .MEMORY_SIZE(EXT_VRF_DEPTH*N*DATA_WIDTH),    
       .READ_DATA_WIDTH_B(N*DATA_WIDTH),   
       .READ_LATENCY_B(VRF_RD_LATENCY),  
       .WRITE_DATA_WIDTH_A(N*DATA_WIDTH)
    )
    ext_vrf_file (
       .dbiterrb       (),  
       .sbiterrb       (),        
                     
       //PORT A connected with Tensor Manager interface       
       .clka           (clk),    
       .ena            (extVrf_wr_intf.ena),  
       .wea            (extVrf_wr_intf.wea),        
       .addra          (extVrf_wr_intf.waddr[$clog2(EXT_VRF_DEPTH)-1:0]), 
       .dina           (extVrf_wr_intf.wdata), 

       //PORT B for read controlled by FSM       
       .clkb           (clk),              
       .addrb          (vrf_rd_addr[$clog2(EXT_VRF_DEPTH)-1:0]),  
       .doutb          (vrf_rd_dout),            
       .enb            (vrf_rd_en),     
                               
       .injectdbiterra (1'b0), 
       .injectsbiterra (1'b0),
       .regceb         (1'b0),
       .rstb           (~rstn),         
       .sleep          (1'b0)  
    );

//------------------------------------------------------------------
//Instruction FIFO
//------------------------------------------------------------------
assign v_rd_inst_data = sf_extVrf_config_packet;   //flatten struct
   
extVrf_inst_fifo inst_fifo 
(
       .s_aclk            (clk),      
       .s_aresetn         (rstn),  
       .s_axis_tvalid     (sf_extVrf_inst_valid),  
       .s_axis_tready     (extVrf_dec_inst_ready),  
       .s_axis_tdata      ({{{64-$bits(v_rd_inst_data)}{1'b0}},v_rd_inst_data}),    
       .m_axis_tvalid     (new_inst_valid),  
       .m_axis_tready     (new_inst_fetch),  
       .m_axis_tdata      (new_inst_data)    
);

//------------------------------------------------------------------
//Control FSM
//------------------------------------------------------------------
typedef enum {IDLE, WAIT_RD_DATA, VALID} fsm;
fsm next_state, curr_state;

always_comb begin
     next_state = IDLE;
     case(curr_state)
          IDLE: begin
               if(new_inst_valid)
                    next_state = WAIT_RD_DATA;
               else
                    next_state = IDLE;
          end

          WAIT_RD_DATA: begin
               if(rd_dly_cntr == 'd1)  //move to valid state when data is available 
                    next_state = VALID;
               else
                    next_state = WAIT_RD_DATA;
          end

          VALID: begin
               if(data_fifo_wr_valid && data_fifo_wr_ready && addr_incr == curr_inst_packet.v_size-1)  //all data has been read
                    next_state = IDLE;
               else if(data_fifo_wr_valid && data_fifo_wr_ready) //read next address
                    next_state = WAIT_RD_DATA;
               else
                    next_state = VALID;
          end
     endcase
end

always_ff @(posedge clk) begin
     if(!rstn) begin
          rd_dly_cntr <= VRF_RD_LATENCY;
          curr_state  <= IDLE;
          curr_inst   <= 'd0;
          fetch_del   <= 'd0;
          addr_incr   <= 'd0;
     end
     else begin
          curr_state <= next_state;

          fetch_del <= fetch;

          if(new_inst_fetch)
               curr_inst <= new_inst_data;

          if (reload_rd_dly_cntr)   //Counter to track read latency of VRF
                  rd_dly_cntr <= VRF_RD_LATENCY;
          else if (rd_dly_cntr > 1)
                  rd_dly_cntr <= rd_dly_cntr - 1;

          if(new_inst_fetch)   //To address each location consecutively 
               addr_incr <= 'd0;
          else if (data_fifo_wr_valid && data_fifo_wr_ready)
               addr_incr <= addr_incr + 'd1;

     end
end

always_comb begin
     fetch               = 1'b0;
     reload_rd_dly_cntr  = 1'b0;
     data_fifo_wr_valid  = 1'b0;
     vrf_rd_en           = 1'b0;
     extVrf_rd_done      = 1'b0;
     case(curr_state)
          IDLE: begin
               if(new_inst_valid) begin
                    fetch = 1'b1;
                    reload_rd_dly_cntr  = 1'b1;
               end
          end

          WAIT_RD_DATA: begin
               data_fifo_wr_valid = 1'b0;
               vrf_rd_en          = 1'b1;
          end     

          VALID: begin
               data_fifo_wr_valid = 1'b1;
               reload_rd_dly_cntr = 1'b1;
               if(data_fifo_wr_valid && data_fifo_wr_ready && addr_incr == curr_inst_packet.v_size-1)  //all data has been read
                    extVrf_rd_done = 1'b1;
          end
     endcase
end

assign  curr_inst_packet = curr_inst;  //repack into struct

assign new_inst_fetch = fetch && ~fetch_del;

assign vrf_rd_addr = curr_inst_packet.base_addr + addr_incr;

assign data_fifo_wr_data = vrf_rd_dout;

//------------------------------------------------------------------
//Data FIFO
//------------------------------------------------------------------
datapath_fifo data_fifo 
(
       .s_aclk            (clk),      
       .s_aresetn         (rstn),  
       .s_axis_tvalid     (data_fifo_wr_valid),  
       .s_axis_tready     (data_fifo_wr_ready),  
       .s_axis_tdata      (data_fifo_wr_data),    
       .m_axis_tvalid     (data_fifo_rd_valid),  
       .m_axis_tready     (data_fifo_rd_ready),  
       .m_axis_tdata      (data_fifo_rd_data)    
);


//------------------------------------------------------------------
//Exec Status to Scoreboard
//------------------------------------------------------------------
    assign extVrf_exec_status.tid2         = 0;
    assign extVrf_exec_status.tid1         = curr_inst_packet.chk_tid1;
    assign extVrf_exec_status.clr_sb_tid2  = 0;
    assign extVrf_exec_status.clr_sb_tid1  = curr_inst_packet.clr_sb_chk_tid1;
    assign extVrf_exec_status.done         = extVrf_rd_done;

endmodule
