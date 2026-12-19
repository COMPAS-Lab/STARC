import main_pkg::*;

module FP32_ADD_WRAP#(
    parameter ADD_LATENCY = 16)
    (
    input                  aclk,
    input                  aresetn, 
    input [DATA_WIDTH-1:0] s_axis_a_tdata,
    input                  s_axis_a_tvalid,
    output logic           s_axis_a_tready,
    input [DATA_WIDTH-1:0] s_axis_b_tdata,
    input                  s_axis_b_tvalid,
    output logic           s_axis_b_tready,
    output logic  [DATA_WIDTH-1:0]         m_axis_result_tdata,
    output logic           m_axis_result_tvalid,
    input                  m_axis_result_tready //we ignore this signal
  );
  
    mfu_add xil_add_block(.*);
endmodule

module FP32_MULT_WRAP#(
    parameter MULT_LATENCY = 8)
    (
    input                  aclk,
    input                  aresetn, 
    input [DATA_WIDTH-1:0] s_axis_a_tdata,
    input                  s_axis_a_tvalid,
    output logic           s_axis_a_tready,
    input [DATA_WIDTH-1:0] s_axis_b_tdata,
    input                  s_axis_b_tvalid,
    output logic           s_axis_b_tready,
    output logic  [DATA_WIDTH-1:0]         m_axis_result_tdata,
    output logic           m_axis_result_tvalid,
    input                  m_axis_result_tready //we ignore this signal
  );
  mfu_mult xil_mult_block(.*);
endmodule

module FP32_DIV_WRAP#(
    parameter DIV_LATENCY = 29)
    (
    input                  aclk,
    input                  aresetn, 
    input [DATA_WIDTH-1:0] s_axis_a_tdata,
    input                  s_axis_a_tvalid,
    output logic           s_axis_a_tready,
    input [DATA_WIDTH-1:0] s_axis_b_tdata,
    input                  s_axis_b_tvalid,
    output logic           s_axis_b_tready,
    output logic  [DATA_WIDTH-1:0]         m_axis_result_tdata,
    output logic           m_axis_result_tvalid,
    input                  m_axis_result_tready //we ignore this signal
  );
  divfp32 xil_div_block(.*);
endmodule

module FP32_SQRT_WRAP#(
    parameter SQRT_LATENCY = 29)
    (
    input                  aclk,
    input                  aresetn, 
    input [DATA_WIDTH-1:0] s_axis_a_tdata,
    input                  s_axis_a_tvalid,
    output logic           s_axis_a_tready,
    output logic  [DATA_WIDTH-1:0]         m_axis_result_tdata,
    output logic           m_axis_result_tvalid,
    input                  m_axis_result_tready //we ignore this signal
  );
  sqrtfp32 xil_sqrt_block(.*);
endmodule


module FP32_LEQ_WRAP#(
    parameter LEQ_LATENCY = 3)
    (
    input                  aclk,
    input                  aresetn, 
    input [DATA_WIDTH-1:0] s_axis_a_tdata,
    input                  s_axis_a_tvalid,
    output logic           s_axis_a_tready,
    input [DATA_WIDTH-1:0] s_axis_b_tdata,
    input                  s_axis_b_tvalid,
    output logic           s_axis_b_tready,
    output logic           m_axis_result_tdata,
    output logic           m_axis_result_tvalid,
    input                  m_axis_result_tready //we ignore this signal
  );
  
  logic [7:0] temp;
  assign m_axis_result_tdata = temp[0];
    leqfp32_act xil_leq_block(.m_axis_result_tdata(temp), .*);
endmodule