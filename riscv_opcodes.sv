// RISC-V standard opcodes

`ifndef RISCV_OPCODES_SV
`define RISCV_OPCODES_SV

package riscv_opcodes;
    localparam [6:0] OPCODE_LUI             = 7'b0110111;
    localparam [6:0] OPCODE_AUIPC           = 7'b0010111;
    localparam [6:0] OPCODE_JAL             = 7'b1101111;
    localparam [6:0] OPCODE_JALR            = 7'b1100111;
    localparam [6:0] OPCODE_BRANCH          = 7'b1100011;
    localparam [6:0] OPCODE_LOAD            = 7'b0000011;
    localparam [6:0] OPCODE_STORE           = 7'b0100011;
    localparam [6:0] OPCODE_ALU_IMMEDIATE   = 7'b0010011;
    localparam [6:0] OPCODE_ALU_REGISTER    = 7'b0110011;
endpackage

`endif
