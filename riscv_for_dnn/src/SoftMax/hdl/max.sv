import main_pkg::*;


module FP32_MAX_WRAP(
    input                  aclk,
    input                  aresetn, 
    input [DATA_WIDTH-1:0] s_axis_a_tdata,
    input                  s_axis_a_tvalid,
    output logic           s_axis_a_tready,
    input [DATA_WIDTH-1:0] s_axis_b_tdata,
    input                  s_axis_b_tvalid,
    output logic           s_axis_b_tready,
    output logic [DATA_WIDTH-1:0]          m_axis_result_tdata,
    output logic           m_axis_result_tvalid,
    input                  m_axis_result_tready
  );

  logic [DATA_WIDTH-1:0] doutA, doutB;
  logic LEQ;
  
  axis_32bit_fifo passthru_dataInA(
	.s_axis_tdata(s_axis_a_tdata),
	.s_axis_tvalid(s_axis_a_tvalid & s_axis_a_tready),
	.s_axis_tready(),    //can be left open as leq modules interface with input FIFO and all tready signals would be aligned due to latency balancing
	.m_axis_tdata(doutA),
	.m_axis_tvalid(),    //can be left open as leq modules interface with next AXIS in mfu_mult and all tvalid signals would be aligned due to latency balancing
	.m_axis_tready(m_axis_result_tready & m_axis_result_tvalid),
	.s_axis_aclk(aclk), 
	.s_axis_aresetn(aresetn)
);

axis_32bit_fifo passthru_dataInB(
	.s_axis_tdata(s_axis_b_tdata),
	.s_axis_tvalid(s_axis_a_tvalid & s_axis_a_tready), 
	.s_axis_tready(),    //can be left open as leq modules interface with input FIFO and all tready signals would be aligned due to latency balancing
	.m_axis_tdata(doutB),
	.m_axis_tvalid(),    //can be left open as leq modules interface with next AXIS in mfu_mult and all tvalid signals would be aligned due to latency balancing
	.m_axis_tready(m_axis_result_tready & m_axis_result_tvalid),
	.s_axis_aclk(aclk), 
	.s_axis_aresetn(aresetn)
);
  
  leqfp32_act Max_COMP(
    .s_axis_a_tdata        (s_axis_a_tdata),
    .s_axis_a_tvalid       (s_axis_a_tvalid),
    .s_axis_a_tready       (s_axis_a_tready),
    .s_axis_b_tdata        (s_axis_b_tdata),
    .s_axis_b_tvalid       (s_axis_a_tvalid),
    .s_axis_b_tready       (s_axis_b_tready),
    .m_axis_result_tdata   (LEQ),
    .m_axis_result_tready  (m_axis_result_tready),
    .m_axis_result_tvalid  (m_axis_result_tvalid),
    .aclk                  (aclk)
);

  always_comb begin //This might need to be clocked for timing
    if (LEQ == 0) begin
      m_axis_result_tdata = doutA;
    end else begin
      m_axis_result_tdata = doutB;
    end
  end

endmodule