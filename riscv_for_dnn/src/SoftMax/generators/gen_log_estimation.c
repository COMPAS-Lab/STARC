#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <math.h>
#include "half.c"
#define exp 2.71828

void main () {
	FILE *out1;
	out1 = fopen("log_exp.sv","w");
	FILE *out2;
	out2 = fopen("log_mant.sv","w");
    FILE *out3;
	out3 = fopen("exp_values.txt","w");
    
    float working_val;
    uint16_t output_val;
    uint32_t output32_val;
    
	//Store EXP
    fprintf(out1,"module exp_log_ROM (\n input clk,\n input [4:0] addr,\n output logic [15:0] data);\n");
    fprintf(out1,"always_ff @(posedge clk) begin\n");
    fprintf(out1,"\tcase(addr)\n");
	for(int i = 0; i < pow(2,5); i++){
        working_val = log(2)*(i-15);
        output_val = half_from_float(*((uint32_t*)&working_val));
        fprintf(out1,"\t\t5'd%u: data = 16'h%X;\n",i,output_val);
	}
	fprintf(out1,"\tendcase\nend\nendmodule\n");
    
    //Store EXP
    fprintf(out1,"module exp32_log_ROM (\n input clk,\n input [7:0] addr,\n output logic [31:0] data);\n");
    fprintf(out1,"always_ff @(posedge clk) begin\n");
    fprintf(out1,"\tcase(addr)\n");
	for(int i = 0; i < pow(2,8); i++){
        working_val = log(2)*(i-127);
        output32_val = *((uint32_t*)&working_val);
        fprintf(out1,"\t\t8'd%u: data = 32'h%X;\n",i,output32_val);
	}
	fprintf(out1,"\tendcase\nend\nendmodule\n");
    
    
    //Store Mant
    fprintf(out2,"module mant_log_ROM (\n input clk,\n input [5:0] addr,\n output logic [15:0] data);\n");
    fprintf(out2,"always_ff @(posedge clk) begin\n");
    fprintf(out2,"\tcase(addr)\n");
	for(int i = 0; i < pow(2,6); i++){
        working_val = log(1+i*pow(2,-6));
        output_val = half_from_float(*((uint32_t*)&working_val));
        fprintf(out2,"\t\t6'd%u: data = 16'h%X;\n",i,output_val);
	}
	fprintf(out2,"\tendcase\nend\nendmodule\n");
    
        
    //Store Mant
    fprintf(out2,"module mant32_log_ROM (\n input clk,\n input [5:0] addr,\n output logic [31:0] data);\n");
    fprintf(out2,"always_ff @(posedge clk) begin\n");
    fprintf(out2,"\tcase(addr)\n");
	for(int i = 0; i < pow(2,6); i++){
        working_val = log(1+i*pow(2,-6));
        output32_val = *((uint32_t*)&working_val);
        fprintf(out2,"\t\t6'd%u: data = 32'h%X;\n",i,output32_val);
	}
	fprintf(out2,"\tendcase\nend\nendmodule\n");
    
    float Thresholds[16] = {
        -9.375,
        -8.75,
        -8.125,
        -7.5,
        -6.875,
        -6.25,
        -5.625,
        -5.0,
        -4.375,
        -3.75,
        -3.125,
        -2.5,
        -1.875,
        -1.25,
        -0.625,
        -0.6245};
        
    for(int i =0; i<16; i++)
    {
        fprintf(out3,"assign leqfp_th_data[%d]  = 'h%X; //Threshold = %f\n",i,half_from_float(*((uint32_t*)&(Thresholds[i]))),Thresholds[i]);
    }
    fprintf(out3,"\n\n");
 
 float Coeffs[32] = {
 6.306928877437488e-05,
 0.0006760928175062337,
 
 
 0.00011782894379085136,
 0.0011894645832857007,
 
 
 0.0002201334479057666,
 0.002084628994291209,
 
 
 0.00041126342414556517,
 0.0036375600512395722,
 
 
 0.0007683412295996855,
 0.006315643592145475,
 
 
 0.0014354503961281156,
 0.010902019112028432,
 
 
 0.002681774399660834,
 0.018691544134107924,
 
 
 0.005010214180911578,
 0.03178901790364336,
 
 
 0.00936031238935765,
 0.05353950894587372,
 
 
 0.017487365781720172,
 0.08909536753745975,
 
 
 0.032670700427837304,
 0.14603287246039898,
 
 
 0.06103690400078621,
 0.2346772586258643,
 
 
 0.11403194915364748,
 0.36716487150801747,
 
 
 0.2130397280244186,
 0.5528044568907133,
 
 
 0.3980106106540803,
 0.7840180601777904,
 
 
 0.7435817143696155,
 1.0};
 
 
 
     for(int i =0; i<32; i+=2)
    {
        fprintf(out3,"\t\tmulin = 'h%X; //%f\n",half_from_float(*((uint32_t*)&(Coeffs[i]))),Coeffs[i]);
        fprintf(out3,"\t\taddin = 'h%X; //%f\n",half_from_float(*((uint32_t*)&(Coeffs[i+1]))),Coeffs[i+1]);
        fprintf(out3,"\n\n");
    }
    fprintf(out3,"\n\n");
 
 

 
 
	fclose(out1);
	fclose(out2);
    fclose(out3);
	
}
