module regfile
#(
    DATA_WIDTH = 64,
    ADDR_WIDTH = 64,
    REG_ADDR_WIDTH = 5
) (
    input clk,
    input reset,

    input logic [ADDR_WIDTH-1:0] stackptr,

    //read ports
    input [REG_ADDR_WIDTH-1:0] r_addr1,
    output [DATA_WIDTH-1:0] r_data1,

    input [REG_ADDR_WIDTH-1:0] r_addr2,
    output [DATA_WIDTH-1:0] r_data2,

    //write port
    input wr_en,
    input [REG_ADDR_WIDTH-1:0] w_addr,
    input [DATA_WIDTH-1:0] w_data,

    // ecall
    output  logic [DATA_WIDTH-1:0] ecall_a7,
    output  logic [DATA_WIDTH-1:0] ecall_a0,
    output  logic [DATA_WIDTH-1:0] ecall_a1,
    output  logic [DATA_WIDTH-1:0] ecall_a2,
    output  logic [DATA_WIDTH-1:0] ecall_a3,
    output  logic [DATA_WIDTH-1:0] ecall_a4,
    output  logic [DATA_WIDTH-1:0] ecall_a5,
    output  logic [DATA_WIDTH-1:0] ecall_a6,

    input wb_end_sim
);
    localparam REG_SIZE = 2**REG_ADDR_WIDTH;
    
    logic [DATA_WIDTH-1:0] reg_mem [REG_SIZE-1:0];

    integer i;

    // read operation
    assign r_data1 = reg_mem[r_addr1];
    assign r_data2 = reg_mem[r_addr2];

    always_ff @(posedge clk) begin
        if (reset) begin
            for(int i = 0; i < REG_SIZE; i++)
                reg_mem[i] <= 0;
            reg_mem[sp] <= stackptr;
        end
        else begin
            if(wr_en) begin
                reg_mem[w_addr] <= w_data;
            end
            if (wb_end_sim) begin
                for (i = 0; i < REG_SIZE; ++i) begin
                    $display("REG %2d: %08x", i, reg_mem[i]);
                end
                $finish;
            end
        end
    end

    always_comb begin
        ecall_a0 = reg_mem[a0];
        ecall_a1 = reg_mem[a1];
        ecall_a2 = reg_mem[a2];
        ecall_a3 = reg_mem[a3];
        ecall_a4 = reg_mem[a4];
        ecall_a5 = reg_mem[a5];
        ecall_a6 = reg_mem[a6];
        ecall_a7 = reg_mem[a7];
    end
endmodule

