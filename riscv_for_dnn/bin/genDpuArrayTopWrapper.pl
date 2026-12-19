#!/usr/bin/perl
# Generates src/mvm/DpuArrayTopWrapper.sv, which wraps the flat ports of the
# generated DpuArrayTop module in packed arrays. Run through "make mvm_rtl".
#
# Usage: perl bin/genDpuArrayTopWrapper.pl <num_mults> <num_dpu>
#            <max_num_wei_per_dpu> <max_num_grps> <num_rows>

use strict;
use warnings;

my $num_mults_per_dpu = $ARGV[0]; # number of input elements being consumed each cycle
my $num_dpu = $ARGV[1]; # number of output elements computed parallely
my $max_num_wei_per_dpu = $ARGV[2]; # Max number of weights per DPU
my $max_num_grps = $ARGV[3]; # Max number of groups per DPU
my $num_rows = $ARGV[4]; # Number of rows

my $max_num_wei_per_dpu_width = log($max_num_wei_per_dpu)/log(2);
my $max_num_grps_width = log($max_num_grps)/log(2);
my $max_num_weixgrps_width = $max_num_wei_per_dpu_width + $max_num_grps_width;

my $wrapper_file = "src/mvm/DpuArrayTopWrapper.sv";

open(my $out_file, '>', $wrapper_file) or die "Could not create/open $wrapper_file";


print $out_file "
module DpuArrayTopWrapper (
  input               io_softrstn,
  input      [2:0]    io_dataLable,
  input      [0:0]    io_doubleBuffLoad,
  input      [0:0]    io_doubleBuffOp,
  input      [$max_num_wei_per_dpu_width-1:0]    io_dimConfig_numWeiPerDpu,
  input      [$max_num_grps_width-1:0]       io_dimConfig_numGrpsVec,
  input      [$max_num_weixgrps_width-1:0]   io_dimConfig_numWeixnumGrps,
  
  input	     [$num_mults_per_dpu-1:0]	     io_WdataIn_valid,
  input	     [$num_mults_per_dpu-1:0][31:0]  io_WdataIn_payload,
  input	     [$num_rows-1:0][$num_mults_per_dpu-1:0]	     io_IdataIn_valid,
  input	     [$num_rows-1:0][$num_mults_per_dpu-1:0][31:0]  io_IdataIn_payload,

  output     [$num_dpu-1:0]                  io_dataOut_valid,
  output     [$num_dpu-1:0][31:0]            io_dataOut_payload,

  input               clk
);

DpuArrayTop iDpuArrayTop (
	.io_softrstn	(io_softrstn),
";

unRollArrays($num_mults_per_dpu, $num_dpu);

print $out_file "
	.io_dataLable (io_dataLable),
    .io_doubleBuffLoad (io_doubleBuffLoad),
    .io_doubleBuffOp (io_doubleBuffOp),
	.io_dimConfig_numWeiPerDpu (io_dimConfig_numWeiPerDpu),
	.io_dimConfig_numGrpsVec  (io_dimConfig_numGrpsVec),
	.io_dimConfig_numWeixnumGrps  (io_dimConfig_numWeixnumGrps),
	.clk  (clk)
	);

";


print $out_file "

endmodule
";

close $out_file;
#io_WdataIn_0_valid
#io_IdataIn_0_valid
#all i's first, then next j
sub unRollArrays {
	for (my $i = 0; $i < $num_mults_per_dpu; $i++) {
		print $out_file "
	.io_WdataIn_${i}_valid (io_WdataIn_valid[$i]),
	.io_WdataIn_${i}_payload (io_WdataIn_payload[$i]),
		";
    }
    for (my $j = 0; $j < $num_rows; $j++) {
        for (my $i = 0; $i < $num_mults_per_dpu; $i++) {
            my $temp = $i + $j * $num_mults_per_dpu;
            print $out_file "
    .io_IdataIn_${temp}_valid (io_IdataIn_valid[$j][$i]), 
    .io_IdataIn_${temp}_payload (io_IdataIn_payload[$j][$i]),
		";
        }
	}

	for (my $i = 0; $i < $num_dpu; $i++) {
		my $temp;
		$temp = $num_dpu-1-$i;
		print $out_file "
	.io_dataOut_${i}_valid (io_dataOut_valid[$temp]),
	.io_dataOut_${i}_payload (io_dataOut_payload[$temp]),
		";
	}
}
