// Select codes

`ifndef CONTROL_SELECTS_SV
`define CONTROL_SELECTS_SV

package control_selects;
    // Writeback select states (written to rd)
    localparam [1:0] WRITEBACK_ALU_RESULT = 0, WRITEBACK_MEMORY_DATA = 1, WRITEBACK_PC_PLUS_4 = 2;

    // ALU input a source selector states (written to a)
    localparam [1:0] ALU_A_RS1 = 0, ALU_A_PC = 1, ALU_A_ZERO = 2;

    // ALU input b source selector states (written to b)
    localparam ALU_B_RS2 = 1'b0, ALU_B_IMMEDIATE = 1'b1;

    // PC select states
    localparam [1:0] PC_HOLD = 0, PC_PLUS_4 = 1, PC_ALU_RESULT = 2;
endpackage

`endif
