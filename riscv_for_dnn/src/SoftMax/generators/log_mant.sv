module mant_log_ROM (
 input clk,
 input [5:0] addr,
 output logic [15:0] data);
always_ff @(posedge clk) begin
	case(addr)
		6'd0: data = 16'h0;
		6'd1: data = 16'h23F0;
		6'd2: data = 16'h27E1;
		6'd3: data = 16'h29DD;
		6'd4: data = 16'h2BC3;
		6'd5: data = 16'h2CD0;
		6'd6: data = 16'h2DBC;
		6'd7: data = 16'h2EA5;
		6'd8: data = 16'h2F8A;
		6'd9: data = 16'h3036;
		6'd10: data = 16'h30A5;
		6'd11: data = 16'h3113;
		6'd12: data = 16'h3180;
		6'd13: data = 16'h31EB;
		6'd14: data = 16'h3255;
		6'd15: data = 16'h32BD;
		6'd16: data = 16'h3324;
		6'd17: data = 16'h338A;
		6'd18: data = 16'h33EE;
		6'd19: data = 16'h3429;
		6'd20: data = 16'h345A;
		6'd21: data = 16'h348A;
		6'd22: data = 16'h34BA;
		6'd23: data = 16'h34EA;
		6'd24: data = 16'h3518;
		6'd25: data = 16'h3547;
		6'd26: data = 16'h3574;
		6'd27: data = 16'h35A2;
		6'd28: data = 16'h35CE;
		6'd29: data = 16'h35FB;
		6'd30: data = 16'h3627;
		6'd31: data = 16'h3652;
		6'd32: data = 16'h367D;
		6'd33: data = 16'h36A7;
		6'd34: data = 16'h36D1;
		6'd35: data = 16'h36FB;
		6'd36: data = 16'h3724;
		6'd37: data = 16'h374D;
		6'd38: data = 16'h3775;
		6'd39: data = 16'h379D;
		6'd40: data = 16'h37C5;
		6'd41: data = 16'h37EC;
		6'd42: data = 16'h3809;
		6'd43: data = 16'h381D;
		6'd44: data = 16'h3830;
		6'd45: data = 16'h3842;
		6'd46: data = 16'h3855;
		6'd47: data = 16'h3868;
		6'd48: data = 16'h387A;
		6'd49: data = 16'h388C;
		6'd50: data = 16'h389E;
		6'd51: data = 16'h38B0;
		6'd52: data = 16'h38C2;
		6'd53: data = 16'h38D4;
		6'd54: data = 16'h38E5;
		6'd55: data = 16'h38F6;
		6'd56: data = 16'h3907;
		6'd57: data = 16'h3918;
		6'd58: data = 16'h3929;
		6'd59: data = 16'h393A;
		6'd60: data = 16'h394B;
		6'd61: data = 16'h395B;
		6'd62: data = 16'h396B;
		6'd63: data = 16'h397C;
	endcase
end
endmodule
module mant32_log_ROM (
 input clk,
 input [5:0] addr,
 output logic [31:0] data);
always_ff @(posedge clk) begin
	case(addr)
		6'd0: data = 32'h0;
		6'd1: data = 32'h3C7E0546;
		6'd2: data = 32'h3CFC14D8;
		6'd3: data = 32'h3D3BA2C8;
		6'd4: data = 32'h3D785186;
		6'd5: data = 32'h3D9A0EBD;
		6'd6: data = 32'h3DB78694;
		6'd7: data = 32'h3DD4936A;
		6'd8: data = 32'h3DF1383B;
		6'd9: data = 32'h3E06BBF4;
		6'd10: data = 32'h3E14AA98;
		6'd11: data = 32'h3E22695B;
		6'd12: data = 32'h3E2FF984;
		6'd13: data = 32'h3E3D5C48;
		6'd14: data = 32'h3E4A92D5;
		6'd15: data = 32'h3E579E4A;
		6'd16: data = 32'h3E647FBE;
		6'd17: data = 32'h3E71383B;
		6'd18: data = 32'h3E7DC8C3;
		6'd19: data = 32'h3E851927;
		6'd20: data = 32'h3E8B3AE5;
		6'd21: data = 32'h3E914A10;
		6'd22: data = 32'h3E974716;
		6'd23: data = 32'h3E9D3263;
		6'd24: data = 32'h3EA30C5E;
		6'd25: data = 32'h3EA8D56C;
		6'd26: data = 32'h3EAE8DEE;
		6'd27: data = 32'h3EB43641;
		6'd28: data = 32'h3EB9CEC0;
		6'd29: data = 32'h3EBF57C2;
		6'd30: data = 32'h3EC4D19C;
		6'd31: data = 32'h3ECA3CA1;
		6'd32: data = 32'h3ECF991F;
		6'd33: data = 32'h3ED4E765;
		6'd34: data = 32'h3EDA27BC;
		6'd35: data = 32'h3EDF5A6D;
		6'd36: data = 32'h3EE47FBE;
		6'd37: data = 32'h3EE997F4;
		6'd38: data = 32'h3EEEA350;
		6'd39: data = 32'h3EF3A213;
		6'd40: data = 32'h3EF8947B;
		6'd41: data = 32'h3EFD7AC4;
		6'd42: data = 32'h3F012A95;
		6'd43: data = 32'h3F0391F3;
		6'd44: data = 32'h3F05F397;
		6'd45: data = 32'h3F084F9D;
		6'd46: data = 32'h3F0AA61F;
		6'd47: data = 32'h3F0CF736;
		6'd48: data = 32'h3F0F42FB;
		6'd49: data = 32'h3F118987;
		6'd50: data = 32'h3F13CAF1;
		6'd51: data = 32'h3F16074F;
		6'd52: data = 32'h3F183EBA;
		6'd53: data = 32'h3F1A7145;
		6'd54: data = 32'h3F1C9F07;
		6'd55: data = 32'h3F1EC813;
		6'd56: data = 32'h3F20EC7F;
		6'd57: data = 32'h3F230C5E;
		6'd58: data = 32'h3F2527C3;
		6'd59: data = 32'h3F273EC1;
		6'd60: data = 32'h3F295169;
		6'd61: data = 32'h3F2B5FCF;
		6'd62: data = 32'h3F2D6A02;
		6'd63: data = 32'h3F2F7015;
	endcase
end
endmodule
