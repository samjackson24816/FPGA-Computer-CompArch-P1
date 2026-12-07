// Program counter
// pc_select (from the control unit): hold, pc + 4, or jump/branch target from the ALU

`include "control_selects.sv"

module program_counter #(
    parameter [31:0] RESET_PC = 32'h00001000     // start of instruction memory
)(
    input  logic        clk,
    input  logic        reset,                   // synchronous, active high
    input  logic [1:0]  pc_select,
    input  logic [31:0] alu_result,
    output logic [31:0] pc,
    output logic [31:0] pc_plus_4
);

    import control_selects::*;

    logic [31:0] pc_reg = RESET_PC;

    assign pc        = pc_reg;
    assign pc_plus_4 = pc_reg + 32'd4;

    always_ff @(posedge clk) begin
        if (reset)
            pc_reg <= RESET_PC;
        else begin
            case (pc_select)
                PC_PLUS_4:     pc_reg <= pc_plus_4;
                PC_ALU_RESULT: pc_reg <= {alu_result[31:1], 1'b0};   // jalr clears bit 0
                default:       ;                                     // PC_HOLD
            endcase
        end
    end

endmodule