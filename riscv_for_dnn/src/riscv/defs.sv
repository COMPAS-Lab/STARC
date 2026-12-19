`ifndef PACKAGE_DEFS_READ 
 `define PACKAGE_DEFS_READ
    package defs;
        // Opcode
        typedef enum logic [6:0] {
            NOP_INT =   'b0000000,
            OP_IMM =    'b0010011,  OP =    'b0110011,
            OP_IMM_32 = 'b0011011,  OP_32 = 'b0111011,
            LUI =       'b0110111,  AUIPC = 'b0010111,
            JAL =       'b1101111,  JALR =  'b1100111,
            BRANCH =    'b1100011,  
            MISC_MEM=   'b0001111,  SYSTEM = 'b1110011,
            LOAD =      'b0000011,  STORE = 'b0100011,
			MLISA_INST = 'b0001011, //This is a R type instruction of the form: func7[6:0], rs2, rs1, funct3[2:0], rd, opcode
            NPU_REG_IMM = 'b0101011, //This is a S type instruction of the form: imm[11:5], rs2, rs1, funct3[2:0], imm[4:0], opcode
			TRAP = 'b1111011, RET = 'b1011011 //we need to fold RET into the TRAP opcode, and define which type(s) of opcode MLISA uses
            //NPU =       'b0111111,  //This is a 64 bit (deprecated) load NPU immediate instruction
            //NPU_REG = 'b0111110  //This is the old NPU register opcode (deprecated)
        } opcode_t;
        
        // arithmatic function 
        typedef enum logic [2:0] {
            ADD = 3'b000, SLL = 3'b001, SLT = 3'b010,
            SLTU = 3'b011, XOR = 3'b100, SRL = 3'b101,
            OR = 3'b110, AND = 3'b111
        } func3_arith_t;
        
        // arithmatic function 
        typedef enum logic [2:0] {
            CSRRW = 3'b001, CSRRS = 3'b010, CSRRC = 3'b011,
            CSRRWI = 3'b101, CSRRSI = 3'b110, CSRRCI = 3'b111
        } func3_system_t;
        
        // custom function 
        typedef enum logic [2:0] {
            NPU_OP = 3'b001, DM_OP = 3'b010
        } func3_custom_t;
        
        // register names
        typedef enum {
            zero, ra, sp, gp, tp, t0, t1, t2,
            s0, s1, a0, a1, a2, a3, a4, a5,
            a6, a7, s2, s3, s4, s5, s6, s7,
            s8, s9, s10, s11, t3, t4, t5, t6
        } regname_t;   
        
        // ALU functionality
        typedef enum logic [4:0]{
            ALU_ADD =    5'b00000, ALU_SUB =   5'b01000, 
            ALU_SLL =    5'b00001, ALU_SLT =   5'b00010,
            ALU_SLTU =   5'b00011, ALU_XOR =   5'b00100,
            ALU_SRL =    5'b00101, ALU_SRA =   5'b01101,
            ALU_OR =     5'b00110, ALU_AND =   5'b00111,
            ALU_MUL =    5'b10000, ALU_MULH =  5'b10001,
            ALU_MULHSU = 5'b10010, ALU_MULHU = 5'b10011,
            ALU_DIV =    5'b10100, ALU_DIVU =  5'b10101, 
            ALU_REM =    5'b10110, ALU_REMU =  5'b10111
        } alu_t;
    
    endpackage
`endif
