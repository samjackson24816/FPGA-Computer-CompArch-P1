// Immediate Generator

`include "riscv_opcodes.sv"

import riscv_opcodes::*;

module imm_gen(
    input logic [31:0] instruction, // complete 32-bit RISCV instruction
    output logic [31:0] imm_out // extracted immediate (expand to 32 bits)
);


// Immediate generator logic
always_comb begin 
    case (instruction[6:0]) // opcode for type of instruction we're dealing w/
        OPCODE_STORE: 
            imm_out = {{20{instruction[31]}}, instruction[31:25], instruction[11:7]}; // S-type (store)
        OPCODE_BRANCH: 
            imm_out = {{19{instruction[31]}}, instruction[31], instruction[7], instruction[30:25], instruction[11:8], 1'b0}; // B-type (branches)
        OPCODE_LUI, OPCODE_AUIPC: 
            imm_out = {instruction[31:12], 12'd0}; // U-type (lui, auipc)
        OPCODE_JAL: 
            imm_out = {{11{instruction[31]}}, instruction[31], instruction[19:12], instruction[20], instruction[30:21], 1'b0}; // J-type (jal)
        OPCODE_ALU_IMMEDIATE, OPCODE_LOAD, OPCODE_JALR:
            imm_out = {{20{instruction[31]}}, instruction[31:20]};  // I-type (op-imm, loads jalr)
        default:
            imm_out = 32'b0;
    endcase
end
endmodule