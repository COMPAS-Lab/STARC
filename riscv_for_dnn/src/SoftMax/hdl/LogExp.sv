import main_pkg::*;

//--------------------------------------------------------------------------------------------------------
// Main Module
//--------------------------------------------------------------------------------------------------------

module FP32_EXP_CALC
  (
  input  aclk,
  input  aresetn,
  
  input  [DATA_WIDTH-1:0] s_axis_a_tdata,
  input  s_axis_a_tvalid,
  output logic s_axis_a_tready,

  output logic [DATA_WIDTH-1:0] m_axis_result_tdata,
  output logic m_axis_result_tvalid,
  input  m_axis_result_tready
);


//required to match delay in FLoating Point LEQ IPs
logic [DATA_WIDTH-1:0] dataIn_latency_passthru;
logic [14:0] leq_valid;

logic leq_ready;

 dataFifo_32bit_256deep passthru_dataIn(
	.din(s_axis_a_tdata),
	.wr_en(s_axis_a_tvalid & s_axis_a_tready), //check both are ready
	.full(),               //can be left open as leq modules interface with input FIFO and all tready signals would be aligned due to latency balancing
	.dout(dataIn_latency_passthru),
	.empty(),    //can be left open as leq modules interface with next AXIS in mfu_mult and all tvalid signals would be aligned due to latency balancing
	.rd_en(leq_ready & leq_valid[0]),
	.clk(aclk)
);   

logic [DATA_WIDTH-1:0] leq_in;
always_comb begin
	if (s_axis_a_tdata[DATA_WIDTH-1]) begin
		leq_in = s_axis_a_tdata;
	end else begin
		leq_in = s_axis_a_tdata ^ 'h80000000;
	end
end

//Compare with thresholds
logic [DATA_WIDTH-1:0] leqfp_th_data [14:0] ;
logic [14:0] linecmp_test;
logic [14:0] dataIn_ready_int;

assign leqfp_th_data[0]  = 'hc1160000; //Threshold = -9.375000
assign leqfp_th_data[1]  = 'hc10c0000; //Threshold = -8.750000
assign leqfp_th_data[2]  = 'hc1020000; //Threshold = -8.125000
assign leqfp_th_data[3]  = 'hc0f00000; //Threshold = -7.500000
assign leqfp_th_data[4]  = 'hc0dc0000; //Threshold = -6.875000
assign leqfp_th_data[5]  = 'hc0c80000; //Threshold = -6.250000
assign leqfp_th_data[6]  = 'hc0b40000; //Threshold = -5.625000
assign leqfp_th_data[7]  = 'hc0a00000; //Threshold = -5.000000
assign leqfp_th_data[8]  = 'hc08c0000; //Threshold = -4.375000
assign leqfp_th_data[9]  = 'hc0700000; //Threshold = -3.750000
assign leqfp_th_data[10]  = 'hc0480000; //Threshold = -3.125000
assign leqfp_th_data[11]  = 'hc0200000; //Threshold = -2.500000
assign leqfp_th_data[12]  = 'hbff00000; //Threshold = -1.875000
assign leqfp_th_data[13]  = 'hbfa00000; //Threshold = -1.250000
assign leqfp_th_data[14]  = 'hbf200000; //Threshold = -0.625000

generate
 for(genvar j = 0; j < 15; j++) begin : linecmp
     FP32_LEQ_WRAP linecmp(
         .s_axis_a_tdata        (leq_in),
         .s_axis_a_tvalid       (s_axis_a_tvalid),
         .s_axis_a_tready       (dataIn_ready_int[j]),
         .s_axis_b_tdata        (leqfp_th_data[j]),
         .s_axis_b_tvalid       (s_axis_a_tvalid),
         .s_axis_b_tready       (),
         .m_axis_result_tvalid  (leq_valid[j]),
         .m_axis_result_tready  (leq_ready),
         .m_axis_result_tdata   (linecmp_test[j]),
         .aclk                  (aclk), 
         .aresetn               (aresetn)
     );
 end
endgenerate

assign s_axis_a_tready = dataIn_ready_int[0];

// Threshold: -0.624999
logic linecmp15_test, leq15_valid, leq15_ready;
FP32_LEQ_WRAP line15cmp(
    .s_axis_a_tdata        ('hbf1fffef),
    .s_axis_a_tvalid       (s_axis_a_tvalid),
    .s_axis_a_tready       (),
    .s_axis_b_tdata        (leq_in),
    .s_axis_b_tvalid       (s_axis_a_tvalid),
    .s_axis_b_tready       (),
    .m_axis_result_tdata   (linecmp15_test),
    .m_axis_result_tready  (leq15_ready),
    .m_axis_result_tvalid  (leq15_valid),
    .aclk                  (aclk), 
    .aresetn               (aresetn)
);


logic [DATA_WIDTH-1:0] mulin;
logic [DATA_WIDTH-1:0] mulout;
logic [DATA_WIDTH-1:0] addin;
logic mulout_ready, mulout_valid;

always_comb begin
	mulin = 0;
	addin = 0;
	if (linecmp_test[0]) begin
		mulin = 'h00000000; // 0
		addin = 'h00000000; // 0.0006760928175062337
	end else
	if (linecmp_test[1]) begin
		mulin = 'h38f71aef; // 0.00011782894379085136
		addin = 'h3a9be7cf; // 0.0011894645832857007
	end else
	if (linecmp_test[2]) begin
		mulin = 'h3966d39f; // 0.0002201334479057666
		addin = 'h3b089e45; // 0.002084628994291209
	end else
	if (linecmp_test[3]) begin
		mulin = 'h39d79ed8; // 0.00041126342414556517
		addin = 'h3b6e6421; // 0.0036375600512395722
	end else
	if (linecmp_test[4]) begin
		mulin = 'h3a496a82; // 0.0007683412295996855
		addin = 'h3bcef375; // 0.006315643592145475
	end else
	if (linecmp_test[5]) begin
		mulin = 'h3abc25b9; // 0.0014354503961281156
		addin = 'h3c329e62; // 0.010902019112028432
	end else
	if (linecmp_test[6]) begin
		mulin = 'h3b2fc0b5; // 0.002681774399660834
		addin = 'h3c991f02; // 0.018691544134107924
	end else
	if (linecmp_test[7]) begin
		mulin = 'h3ba42cb9; // 0.005010214180911578
		addin = 'h3d023534; // 0.03178901790364336
	end else
	if (linecmp_test[8]) begin
		mulin = 'h3c195bff; // 0.00936031238935765
		addin = 'h3d5b4c3e; // 0.05353950894587372
	end else
	if (linecmp_test[9]) begin
		mulin = 'h3c8f41aa; // 0.017487365781720172
		addin = 'h3db677a2; // 0.08909536753745975
	end else
	if (linecmp_test[10]) begin
		mulin = 'h3d05d1b6; // 0.032670700427837304
		addin = 'h3e1589a4; // 0.14603287246039898
	end else
	if (linecmp_test[11]) begin
		mulin = 'h3d7a01d5; // 0.06103690400078621
		addin = 'h3e704f3c; // 0.2346772586258643
	end else
	if (linecmp_test[12]) begin
		mulin = 'h3de98995; // 0.11403194915364748
		addin = 'h3ebbfd09; // 0.36716487150801747
	end else
	if (linecmp_test[13]) begin
		mulin = 'h3e5a2716; // 0.2130397280244186
		addin = 'h3f0d8498; // 0.5528044568907133
	end else
	if (linecmp_test[14]) begin
		mulin = 'h3ecbc80c; // 0.3980106106540803
		addin = 'h3f48b568; // 0.7840180601777904
	end else
	if (linecmp15_test) begin
		mulin = 'h3f3e5b5f; // 0.7435817143696155
		addin = 'h3f800000; // 1.0
	end
end

//Required to match delay in FLoating Point Mult IP
logic [DATA_WIDTH-1:0] addin_latency_passthru;
logic addin_passthru_en;

dataFifo_32bit_256deep passthru_addIn(
	.din(addin),
	.wr_en(leq_valid[0] & leq_ready), //check both are ready
	.full(),               //can be left open as leq modules interface with input FIFO and all tready signals would be aligned due to latency balancing
	.dout(addin_latency_passthru),
	.empty(),    //can be left open as leq modules interface with next AXIS in mfu_mult and all tvalid signals would be aligned due to latency balancing
	.rd_en(mulout_ready & mulout_valid),
	.clk(aclk)
);

//Saturated Values
logic [DATA_WIDTH-1:0] in_capped;
assign in_capped = dataIn_latency_passthru; //No need for saturation in this architecture

FP32_MULT_WRAP mul(
    .s_axis_a_tdata        (in_capped),
    .s_axis_a_tvalid       (leq15_valid),
    .s_axis_a_tready       (leq15_ready),
    .s_axis_b_tdata        (mulin),
    .s_axis_b_tvalid       (leq_valid[0]),
    .s_axis_b_tready       (leq_ready),
    .m_axis_result_tdata   (mulout),
    .m_axis_result_tvalid  (mulout_valid),
    .m_axis_result_tready  (mulout_ready),
    .aclk                  (aclk), 
    .aresetn               (aresetn)
);

FP32_ADD_WRAP add(
    .s_axis_a_tdata        (mulout),
    .s_axis_a_tvalid       (mulout_valid),
    .s_axis_a_tready       (mulout_ready),
    .s_axis_b_tdata        (addin_latency_passthru),
    .s_axis_b_tvalid       (mulout_valid),
    .s_axis_b_tready       (),
    .m_axis_result_tdata   (m_axis_result_tdata),
    .m_axis_result_tvalid  (m_axis_result_tvalid),
    .m_axis_result_tready  (m_axis_result_tready),
    .aclk                  (aclk), 
    .aresetn               (aresetn)
); 

endmodule




module FP16_EXP_CALC
  (
  input  aclk,
  input  aresetn,
  
  input  [DATA_WIDTH-1:0] s_axis_a_tdata,
  input  s_axis_a_tvalid,
  output logic s_axis_a_tready,

  output logic [DATA_WIDTH-1:0] m_axis_result_tdata,
  output logic m_axis_result_tvalid,
  input  m_axis_result_tready
);


//required to match delay in FLoating Point LEQ IPs
logic [DATA_WIDTH-1:0] dataIn_latency_passthru;
logic [14:0] leq_valid;

logic leq_ready;
SCALAR_FIFO_ALT passthru_dataIn(
	.data(s_axis_a_tdata),
	.wrreq(s_axis_a_tvalid & s_axis_a_tready), //check both are ready
	.usedw(),               //can be left open as leq modules interface with input FIFO and all tready signals would be aligned due to latency balancing
	.q(dataIn_latency_passthru),
	.empty(),    //can be left open as leq modules interface with next AXIS in mfu_mult and all tvalid signals would be aligned due to latency balancing
	.rdreq(leq_ready & leq_valid[0]),
	.clock(aclk)
);

logic [DATA_WIDTH-1:0] leq_in;
always_comb begin
	if (s_axis_a_tdata[DATA_WIDTH-1]) begin
		leq_in = s_axis_a_tdata;
	end else begin
		leq_in = s_axis_a_tdata ^ 'h8000;
	end
end

//Compare with thresholds
logic [DATA_WIDTH-1:0] leqfp_th_data [14:0] ;
logic [14:0] linecmp_test;
logic [14:0] dataIn_ready_int;

assign leqfp_th_data[0]  = 'hC8B0; //Threshold = -9.375000
assign leqfp_th_data[1]  = 'hC860; //Threshold = -8.750000
assign leqfp_th_data[2]  = 'hC810; //Threshold = -8.125000
assign leqfp_th_data[3]  = 'hC780; //Threshold = -7.500000
assign leqfp_th_data[4]  = 'hC6E0; //Threshold = -6.875000
assign leqfp_th_data[5]  = 'hC640; //Threshold = -6.250000
assign leqfp_th_data[6]  = 'hC5A0; //Threshold = -5.625000
assign leqfp_th_data[7]  = 'hC500; //Threshold = -5.000000
assign leqfp_th_data[8]  = 'hC460; //Threshold = -4.375000
assign leqfp_th_data[9]  = 'hC380; //Threshold = -3.750000
assign leqfp_th_data[10]  = 'hC240; //Threshold = -3.125000
assign leqfp_th_data[11]  = 'hC100; //Threshold = -2.500000
assign leqfp_th_data[12]  = 'hBF80; //Threshold = -1.875000
assign leqfp_th_data[13]  = 'hBD00; //Threshold = -1.250000
assign leqfp_th_data[14]  = 'hB900; //Threshold = -0.625000

generate
 for(genvar j = 0; j < 15; j++) begin : linecmp
     FP16_LEQ_WRAP linecmp(
         .s_axis_a_tdata        (leq_in),
         .s_axis_a_tvalid       (s_axis_a_tvalid),
         .s_axis_a_tready       (dataIn_ready_int[j]),
         .s_axis_b_tdata        (leqfp_th_data[j]),
         .s_axis_b_tvalid       (s_axis_a_tvalid),
         .s_axis_b_tready       (),
         .m_axis_result_tvalid  (leq_valid[j]),
         .m_axis_result_tready  (leq_ready),
         .m_axis_result_tdata   (linecmp_test[j]),
         .aclk                  (aclk), 
         .aresetn               (aresetn)
     );
 end
endgenerate

assign s_axis_a_tready = dataIn_ready_int[0];

// Threshold: -0.624500
logic linecmp15_test, leq15_valid, leq15_ready;
FP16_LEQ_WRAP line15cmp(
    .s_axis_a_tdata        ('hB8FF),
    .s_axis_a_tvalid       (s_axis_a_tvalid),
    .s_axis_a_tready       (),
    .s_axis_b_tdata        (leq_in),
    .s_axis_b_tvalid       (s_axis_a_tvalid),
    .s_axis_b_tready       (),
    .m_axis_result_tdata   (linecmp15_test),
    .m_axis_result_tready  (leq15_ready),
    .m_axis_result_tvalid  (leq15_valid),
    .aclk                  (aclk), 
    .aresetn               (aresetn)
);


logic [DATA_WIDTH-1:0] mulin;
logic [DATA_WIDTH-1:0] mulout;
logic [DATA_WIDTH-1:0] addin;
logic mulout_ready, mulout_valid;

always_comb begin
	mulin = 0;
	addin = 0;
	if (linecmp_test[0]) begin
		mulin = 'h422; //0.000063
		addin = 'h118A; //0.000676
	end else
	if (linecmp_test[1]) begin
		mulin = 'h7B9; //0.000118
		addin = 'h14DF; //0.001189
	end else
	if (linecmp_test[2]) begin
		mulin = 'hB37; //0.000220
		addin = 'h1845; //0.002085
	end else
	if (linecmp_test[3]) begin
		mulin = 'hEBD; //0.000411
		addin = 'h1B73; //0.003638
	end else
	if (linecmp_test[4]) begin
		mulin = 'h124B; //0.000768
		addin = 'h1E78; //0.006316
	end else
	if (linecmp_test[5]) begin
		mulin = 'h15E1; //0.001435
		addin = 'h2195; //0.010902
	end else
	if (linecmp_test[6]) begin
		mulin = 'h197E; //0.002682
		addin = 'h24C9; //0.018692
	end else
	if (linecmp_test[7]) begin
		mulin = 'h1D21; //0.005010
		addin = 'h2812; //0.031789
	end else
	if (linecmp_test[8]) begin
		mulin = 'h20CB; //0.009360
		addin = 'h2ADA; //0.053540
	end else
	if (linecmp_test[9]) begin
		mulin = 'h247A; //0.017487
		addin = 'h2DB4; //0.089095
	end else
	if (linecmp_test[10]) begin
		mulin = 'h282F; //0.032671
		addin = 'h30AC; //0.146033
	end else
	if (linecmp_test[11]) begin
		mulin = 'h2BD0; //0.061037
		addin = 'h3382; //0.234677
	end else
	if (linecmp_test[12]) begin
		mulin = 'h2F4C; //0.114032
		addin = 'h35E0; //0.367165
	end else
	if (linecmp_test[13]) begin
		mulin = 'h32D1; //0.213040
		addin = 'h386C; //0.552804
	end else
	if (linecmp_test[14]) begin
		mulin = 'h365E; //0.398011
		addin = 'h3A46; //0.784018
	end else
	if (linecmp15_test) begin
		mulin = 'h39F3; //0.743582
		addin = 'h3C00; //1.000000
	end
end

//Required to match delay in FLoating Point Mult IP
logic [DATA_WIDTH-1:0] addin_latency_passthru;
logic addin_passthru_en;

SCALAR_FIFO_ALT passthru_addIn(
	.data(addin),
	.wrreq(leq_valid[0] & leq_ready), //check both are ready
	.usedw(),               //can be left open as leq modules interface with input FIFO and all tready signals would be aligned due to latency balancing
	.q(addin_latency_passthru),
	.empty(),    //can be left open as leq modules interface with next AXIS in mfu_mult and all tvalid signals would be aligned due to latency balancing
	.rdreq(mulout_ready & mulout_valid),
	.clock(aclk)
);

//Saturated Values
logic [DATA_WIDTH-1:0] in_capped;
assign in_capped = dataIn_latency_passthru; //No need for saturation in this architecture

FP16_MULT_WRAP mul(
    .s_axis_a_tdata        (in_capped),
    .s_axis_a_tvalid       (leq15_valid),
    .s_axis_a_tready       (leq15_ready),
    .s_axis_b_tdata        (mulin),
    .s_axis_b_tvalid       (leq_valid[0]),
    .s_axis_b_tready       (leq_ready),
    .m_axis_result_tdata   (mulout),
    .m_axis_result_tvalid  (mulout_valid),
    .m_axis_result_tready  (mulout_ready),
    .aclk                  (aclk), 
    .aresetn               (aresetn)
);

FP16_ADD_WRAP add(
    .s_axis_a_tdata        (mulout),
    .s_axis_a_tvalid       (mulout_valid),
    .s_axis_a_tready       (mulout_ready),
    .s_axis_b_tdata        (addin_latency_passthru),
    .s_axis_b_tvalid       (mulout_valid),
    .s_axis_b_tready       (),
    .m_axis_result_tdata   (m_axis_result_tdata),
    .m_axis_result_tvalid  (m_axis_result_tvalid),
    .m_axis_result_tready  (m_axis_result_tready),
    .aclk                  (aclk), 
    .aresetn               (aresetn)
); 

endmodule

module FP16_LOG_CALC#(
    parameter LOG_LATENCY = 17)
    (
    input                  aclk,
    input                  aresetn, 
    input [DATA_WIDTH-1:0] s_axis_a_tdata,
    input                  s_axis_a_tvalid,
    output logic           s_axis_a_tready,
    output logic [DATA_WIDTH-1:0]          m_axis_result_tdata,
    output logic           m_axis_result_tvalid,
    input                  m_axis_result_tready //we ignore this signal
  );
  
  logic                  LUT_valid;
  logic [DATA_WIDTH-1:0] exponential_half, fractional_half;
  assign s_axis_a_tready = 1'b1;
  exp_log_ROM exp_LUTs(
	.addr(s_axis_a_tdata[14:10]),
	.clk(aclk),
	.data(exponential_half)
);
  mant_log_ROM mat_LUTs(
	.addr(s_axis_a_tdata[9:4]),
	.clk(aclk),
	.data(fractional_half)
);
  
  FP16_ADD_WRAP log_add_block(
    .s_axis_a_tdata        (exponential_half),
    .s_axis_a_tvalid       (LUT_valid),
    .s_axis_a_tready       (),
    .s_axis_b_tdata        (fractional_half),
    .s_axis_b_tvalid       (LUT_valid),
    .s_axis_b_tready       (),
    .m_axis_result_tdata   (m_axis_result_tdata),
    .m_axis_result_tvalid  (m_axis_result_tvalid),
    .m_axis_result_tready  (m_axis_result_tready),
    .aclk                  (aclk), 
    .aresetn               (aresetn)
); 
  always_ff @(posedge aclk) begin
    if(!aresetn)
      LUT_valid <= 'd0;
    else
      LUT_valid <= s_axis_a_tvalid;
  end
endmodule

module FP32_LOG_CALC#(
    parameter LOG_LATENCY = 17)
    (
    input                  aclk,
    input                  aresetn, 
    input [DATA_WIDTH-1:0] s_axis_a_tdata,
    input                  s_axis_a_tvalid,
    output logic           s_axis_a_tready,
    output logic [DATA_WIDTH-1:0]          m_axis_result_tdata,
    output logic           m_axis_result_tvalid,
    input                  m_axis_result_tready //we ignore this signal
  );
  
  logic                  LUT_valid;
  logic [DATA_WIDTH-1:0] exponential_half, fractional_half;
  assign s_axis_a_tready = 1'b1;
  exp32_log_ROM exp_LUTs(
	.addr(s_axis_a_tdata[30:23]),
	.clk(aclk),
	.data(exponential_half)
);
  mant32_log_ROM mat_LUTs(
	.addr(s_axis_a_tdata[22:17]),
	.clk(aclk),
	.data(fractional_half)
);
  
  FP32_ADD_WRAP log_add_block(
    .s_axis_a_tdata        (exponential_half),
    .s_axis_a_tvalid       (LUT_valid),
    .s_axis_a_tready       (),
    .s_axis_b_tdata        (fractional_half),
    .s_axis_b_tvalid       (LUT_valid),
    .s_axis_b_tready       (),
    .m_axis_result_tdata   (m_axis_result_tdata),
    .m_axis_result_tvalid  (m_axis_result_tvalid),
    .m_axis_result_tready  (m_axis_result_tready),
    .aclk                  (aclk), 
    .aresetn               (aresetn)
); 
  always_ff @(posedge aclk) begin
    if(!aresetn)
      LUT_valid <= 'd0;
    else
      LUT_valid <= s_axis_a_tvalid;
  end
endmodule

