module fetch
# (
    ADDR_WIDTH = 32,
    INST_WIDTH = 32,
    ID_WIDTH = 13,
    DATA_WIDTH = 64
) (
    input clk,
    input reset,

    // signal from/to MMU
    output  wire [ID_WIDTH-1:0]    icache_m_axi_arid,
    output  wire [ADDR_WIDTH-1:0]  icache_m_axi_araddr,
    output  wire  [7:0]             icache_m_axi_arlen,
    output  wire  [2:0]             icache_m_axi_arsize,
    output  wire  [1:0]             icache_m_axi_arburst,
    output  wire                    icache_m_axi_arlock,
    output  wire  [3:0]             icache_m_axi_arcache,
    output  wire  [2:0]             icache_m_axi_arprot,
    output  wire                   icache_m_axi_arvalid,
    input   wire                   icache_m_axi_arready,
    input   wire [ID_WIDTH-1:0]    icache_m_axi_rid,
    input   wire [DATA_WIDTH-1:0]  icache_m_axi_rdata,
    input   wire [1:0]             icache_m_axi_rresp,
    input   wire                   icache_m_axi_rlast,
    input   wire                   icache_m_axi_rvalid,
    output  wire                   icache_m_axi_rready,
    input   wire                   icache_m_axi_acvalid,
    output  wire                   icache_m_axi_acready,
    input   wire [ADDR_WIDTH-1:0]  icache_m_axi_acaddr,
    input   wire [3:0]             icache_m_axi_acsnoop,

    // PC initialization
    input  logic [ADDR_WIDTH-1:0] inst_entry,

    // IF/ID Reg
    output logic [ADDR_WIDTH-1:0] if_pc,
    output logic [INST_WIDTH-1:0] if_inst,
    output logic                  if_end_sim,

    input  logic                  ex_do_jmp,
    input  logic [ADDR_WIDTH-1:0] ex_next_pc,

    input  logic                  wb_ecall_flush,
    input  logic [ADDR_WIDTH-1:0] wb_ecall_pc,
    
    input  logic                  mem_halt,
    input  logic                  npu_halt,
    input  logic                  hzrd_halt
);
    /* variables */
    logic [ADDR_WIDTH-1:0] pc, bkp_pc;
    logic [INST_WIDTH-1:0] inst;
    logic bkp_do_jmp;
    logic icache_en;
  

   logic icache_valid;
   assign icache_halt = !icache_valid;

   icache i_icache (
	   .clk		(clk),
	   .reset	(reset),

	   .in_fetch_addr		(pc),
	   .icache_enable		(icache_en),
	   .out_inst			(inst),
	   .icache_valid		(icache_valid),
	   
	   .virtual_mode		(1'b0),
	   .translated_addr		('b0),
	   .translated_addr_valid	(1'b0),
	   
	   .*
   );
 
   //Updated for Vivado synthesis
   //--tool gave error not allowing procedural block assignment on icache_en.
   //--added icache_en declaration as logic type. 
    always_comb begin 
        icache_en = 0;
        if (!reset && !mem_halt)
            icache_en = 1;
    end
    
    // PC block
    always @(posedge clk) begin
        if (reset) begin
            pc <= inst_entry;
            bkp_pc <= 0;
            bkp_do_jmp <= 0;
            if_end_sim <= 0;
        end
        else begin
            if (icache_halt || mem_halt) begin
                if (wb_ecall_flush) begin
                    bkp_pc <= wb_ecall_pc;
                    bkp_do_jmp <= wb_ecall_flush;
                end
                else if (ex_do_jmp) begin
                    bkp_pc <= ex_next_pc;
                    bkp_do_jmp <= ex_do_jmp;
                end
            end

            if (!icache_halt && !mem_halt) begin
                if (bkp_do_jmp) begin
                    pc <= bkp_pc;
                    bkp_do_jmp <= 0;
                end
                else if (!hzrd_halt && !ex_do_jmp && !wb_ecall_flush && !npu_halt)
                    pc <= pc + 4;
                else if (wb_ecall_flush)
                    pc <= wb_ecall_pc;
                else if (ex_do_jmp)
                    pc <= ex_next_pc;
                else if (hzrd_halt)
                    pc <= pc;
                else if (npu_halt)
                    pc <= pc;
            end
            
            if (pc == 'h00) begin
                if_end_sim <= 1;
            end
        end
    end

    // IF/ID block
    always @(posedge clk) begin
        if (reset) begin
            if_pc <= 0;
            if_inst <= 0;
        end
        else begin
            if (wb_ecall_flush)
                if_inst <= 0;
            else if (!icache_halt && !mem_halt) begin
                if (!npu_halt && !hzrd_halt && !ex_do_jmp && !bkp_do_jmp) begin
                    if_inst <= inst;
                    if_pc <= pc;
                end
                else if (ex_do_jmp || bkp_do_jmp || wb_ecall_flush) begin
                    if_inst <= 0;
                    if_pc <= pc;
                end

            end
            else if (ex_do_jmp)
                if_inst <= 0;
            else if (npu_halt)
                if_inst <= if_inst;
            else if (hzrd_halt)
                if_inst <= if_inst;
            else if (mem_halt)
                if_inst <= if_inst;
            else if (icache_halt)
                if_inst <= 0;
            else begin
                if_inst <= if_inst;
                if_pc <= if_pc;
            end
        end
    end
endmodule
