// ALU operation codes

`ifndef ALU_OPERATIONS_SV
`define ALU_OPERATIONS_SV

package alu_operations;
    localparam [3:0] ALU_ADD                       = 4'b0000;
    localparam [3:0] ALU_SUBTRACT                  = 4'b1000;
    localparam [3:0] ALU_SHIFT_LEFT                = 4'b0001;
    localparam [3:0] ALU_SET_LESS_THAN             = 4'b0010;
    localparam [3:0] ALU_SET_LESS_THAN_UNSIGNED    = 4'b0011;
    localparam [3:0] ALU_XOR                       = 4'b0100;
    localparam [3:0] ALU_SHIFT_RIGHT_LOGICAL       = 4'b0101;
    localparam [3:0] ALU_SHIFT_RIGHT_ARITHMETIC    = 4'b1101;
    localparam [3:0] ALU_OR                        = 4'b0110;
    localparam [3:0] ALU_AND                       = 4'b0111;
endpackage

`endif
