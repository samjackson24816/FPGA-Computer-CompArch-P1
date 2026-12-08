// Top level module to connect all processor modules together.

`include "control_selects.sv"
`include "memory.sv"
`include "alu.sv"
`include "register_file.sv"
`include "imm_gen.sv"
`include "program_counter.sv"
`include "control_unit.sv"

import control_selects::*; 


module top #(
    parameter IMEM_PREFIX = "rv32i_test"      // instruction memory image: <prefix>0.txt ... <prefix>3.txt
    )(
    input logic clk,
    output logic led,
    output logic red,
    output logic green,
    output logic blue
);


    // Signal declarations
    logic [31:0] pc, pc_plus_4;
    logic [31:0] instruction;
    logic [31:0] imm;
    logic [31:0] rs1_data, rs2_data, rd_data;
    logic [31:0] alu_a, alu_b, alu_result;
    logic [31:0] dmem_data_out;

    // Control signals
    logic [3:0]  alu_op;
    logic [1:0]  alu_a_select, writeback_select, pc_select;
    logic        alu_b_select, register_write, memory_write, alu_zero;
    logic [2:0]  memory_funct3;

    // reset signals
    logic mem_reset; // memory module output, hard-wired to 1
    logic reset; // Reset signal used by our CPU modules

    assign reset = ~mem_reset; // active-high reset for the CPU is inverted to not hold CPU in reset

    // compare the ALU result against 0. IF result is 0 , alu_zero becomes 1, otherwise it's 0
    // Control unit cna use t his signal for branch decisions. 
    // Ex.) subtracting two equal numbers -> 0, which can be used to detect whether two registers are equal.
    assign alu_zero = (alu_result == 32'd0);

    // Module to store current PC and calculates PC+4
    program_counter u_pc (
        .clk        (clk),
        .reset      (reset),
        .pc_select  (pc_select),
        .alu_result (alu_result),
        .pc         (pc),
        .pc_plus_4  (pc_plus_4)
    );

    // Examine current instr and controls other parts of processor
    control_unit u_ctrl (
        .clk              (clk),
        .reset            (reset),
        .instruction      (instruction),
        .alu_zero         (alu_zero),
        .alu_op           (alu_op),
        .alu_a_select     (alu_a_select),
        .alu_b_select     (alu_b_select),
        .register_write   (register_write),
        .writeback_select (writeback_select),
        .memory_write     (memory_write),
        .memory_funct3    (memory_funct3),
        .pc_select        (pc_select)
    );

    // Look at instruction opcode and extract the immediate using correct RISCV instr format
    imm_gen u_imm (
        .instruction (instruction),
        .imm_out     (imm)
    );

    // contains 32 registers, read two at once and write to one
    regfile u_rf (
        .clk      (clk),
        .we       (register_write),
        .rs1_addr (instruction[19:15]),
        .rs2_addr (instruction[24:20]),
        .rd_addr  (instruction[11:7]),
        .rd_data  (rd_data),
        .rs1_data (rs1_data),
        .rs2_data (rs2_data)
    );

    // ALU input muxes
    always_comb begin
        case (alu_a_select) // check which source the control unit selected
            ALU_A_PC:   alu_a = pc;
            ALU_A_ZERO: alu_a = 32'd0;
            default:    alu_a = rs1_data;
        endcase
    end

    // Select ALu's second input. if alu_b_select says to use imm, send imm to ALU
    // Otherwise, send the value read from the second source register
    assign alu_b = (alu_b_select == ALU_B_IMMEDIATE) ? imm : rs2_data;

    // perform the arithmetic or logical operation selected
    alu u_alu (
        .in_alu1 (alu_a),
        .in_alu2 (alu_b),
        .op_alu  (alu_op),
        .out_alu (alu_result)
    );

    // Register write-back mux
    // This MUX chooses what value should be written into the destination register rd
    always_comb begin
        case (writeback_select)
            WRITEBACK_MEMORY_DATA: rd_data = dmem_data_out;
            WRITEBACK_PC_PLUS_4:   rd_data = pc_plus_4;
            default:               rd_data = alu_result;
        endcase
    end

    // Contains separate instruction and data memory interfaces
    memory #(
        .IMEM_INIT_FILE_PREFIX (IMEM_PREFIX) // choosing which initialization files to load
    ) u_mem (
        .clk           (clk),
        .funct3        (memory_funct3),
        .dmem_wren     (memory_write),
        .dmem_address  (alu_result),
        .dmem_data_in  (rs2_data),
        .imem_address  (pc),
        .imem_data_out (instruction),
        .dmem_data_out (dmem_data_out),
        .reset         (mem_reset),
        .led           (led),
        .red           (red),
        .green         (green),
        .blue          (blue)
    );

endmodule