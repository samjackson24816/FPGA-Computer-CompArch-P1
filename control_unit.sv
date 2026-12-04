// Control unit: Finite State Machine, controlling the logic


`include "alu_operations.sv"
`include "riscv_opcodes.sv"
`include "control_selects.sv"

module control_unit (
    input  logic        clk,
    input  logic        reset,              // synchronous, active high
    input  logic [31:0] instruction,
    input  logic        alu_zero,

    output logic [3:0]  alu_op,
    output logic [1:0]  alu_a_select,       // ALU input a: either rs1, the PC, or 0
    output logic        alu_b_select,       // ALU input b: either rs2 or the immediate
    output logic        register_write,     // whether you want to write a register
    output logic [1:0]  writeback_select,   // data to write, either ALU result, memory data, or pc+4
    output logic        memory_write,       // enable storing
    output logic [2:0]  memory_funct3,
    output logic [1:0]  pc_select           // what the pc becomes: stays, pc + 4, or the ALU result
);

    import alu_operations::*;
    import riscv_opcodes::*;
    import control_selects::*;

    // FSM states
    //              Get data            Process data          Return Data           Move if needed
    localparam [1:0] STATE_FETCH = 0, STATE_EXECUTE = 1, STATE_MEMORY_WRITEBACK = 2, STATE_BRANCH_TAKEN = 3;

    logic [6:0] opcode;
    logic [2:0] funct3;
    logic       funct7_bit5;
    logic       branch_condition_met;


    // Slicing out parts of the instruction for later use
    assign opcode   = instruction[6:0];
    assign funct3   = instruction[14:12]; // This could mean various things, depending on the instruction type


    // Bit 5 of funct7 (instruction bit 30) selects the alternate version of an operation:
    // sub instead of add, and arithmetic shift (sra/srai) instead of logical shift (srl/srli)
    assign funct7_bit5 = instruction[30];


    // State
    logic [1:0] state = STATE_FETCH;
    logic [1:0] next_state;


    // Update state every cycle
    always_ff @(posedge clk) begin
        if (reset) state <= STATE_FETCH;
        else       state <= next_state;
    end


    always_comb begin
        alu_op                = ALU_ADD;
        alu_a_select          = ALU_A_RS1;
        alu_b_select          = ALU_B_RS2;
        register_write        = 1'b0; // off by default
        writeback_select      = WRITEBACK_ALU_RESULT;
        memory_write          = 1'b0; // off by default
        memory_funct3         = funct3;
        pc_select             = PC_HOLD;
        branch_condition_met  = 1'b0; // off by default
        next_state            = STATE_FETCH;

        case (state)
            STATE_FETCH:
                // Waiting for the memory module to load up the data, we can't do anything
                next_state = STATE_EXECUTE;


            STATE_EXECUTE: begin
                case (opcode)

                    // Arithmetic and logic on two registers, with the result going into rd
                    OPCODE_ALU_REGISTER: begin
                        register_write = 1'b1;
                        pc_select      = PC_PLUS_4;

                        // funct7_bit5 picks the alternate operation: sub instead of add, sra instead of srl
                        case (funct3)
                            3'b000: alu_op = funct7_bit5 ? ALU_SUBTRACT : ALU_ADD;                             // add, sub
                            3'b001: alu_op = ALU_SHIFT_LEFT;                                                   // sll
                            3'b010: alu_op = ALU_SET_LESS_THAN;                                                // slt
                            3'b011: alu_op = ALU_SET_LESS_THAN_UNSIGNED;                                       // sltu
                            3'b100: alu_op = ALU_XOR;                                                          // xor
                            3'b101: alu_op = funct7_bit5 ? ALU_SHIFT_RIGHT_ARITHMETIC : ALU_SHIFT_RIGHT_LOGICAL;  // srl, sra
                            3'b110: alu_op = ALU_OR;                                                           // or
                            3'b111: alu_op = ALU_AND;                                                          // and
                        endcase
                    end


                    // Arithmetic and logic on a register and a constant, with the result going into rd
                    OPCODE_ALU_IMMEDIATE: begin
                        alu_b_select   = ALU_B_IMMEDIATE;
                        register_write = 1'b1;
                        pc_select      = PC_PLUS_4;

                        case (funct3)
                            3'b000: alu_op = ALU_ADD;                                                          // addi
                            3'b001: alu_op = ALU_SHIFT_LEFT;                                                   // slli
                            3'b010: alu_op = ALU_SET_LESS_THAN;                                                // slti
                            3'b011: alu_op = ALU_SET_LESS_THAN_UNSIGNED;                                       // sltiu
                            3'b100: alu_op = ALU_XOR;                                                          // xori
                            3'b101: alu_op = funct7_bit5 ? ALU_SHIFT_RIGHT_ARITHMETIC : ALU_SHIFT_RIGHT_LOGICAL;  // srli, srai
                            3'b110: alu_op = ALU_OR;                                                           // ori
                            3'b111: alu_op = ALU_AND;                                                          // andi
                        endcase
                    end


                    // Loads a constant (max 20 bits after the 12-bit instruction) into the top 20 bits of rd
                    OPCODE_LUI: begin
                        alu_a_select   = ALU_A_ZERO;
                        alu_b_select   = ALU_B_IMMEDIATE;
                        register_write = 1'b1;
                        pc_select      = PC_PLUS_4;
                    end


                    // Adds a constant (max 20 bits after the 12-bit instruction) to the pc and puts the result in rd
                    OPCODE_AUIPC: begin
                        alu_a_select   = ALU_A_PC;
                        alu_b_select   = ALU_B_IMMEDIATE;
                        register_write = 1'b1;
                        pc_select      = PC_PLUS_4;
                    end


                    // Reads memory at rs1 + constant into rd, which takes an extra cycle
                    OPCODE_LOAD: begin
                        alu_b_select = ALU_B_IMMEDIATE;
                        next_state   = STATE_MEMORY_WRITEBACK; // wait an extra cycle for memory, see the state_memory_writeback part
                    end


                    // Writes rs2 into memory at the address rs1 + constant.
                    OPCODE_STORE: begin
                        alu_b_select = ALU_B_IMMEDIATE;
                        memory_write = 1'b1;
                        pc_select    = PC_PLUS_4;
                    end


                    // Compares two registers and jumps to pc + constant only if the condition holds.
                    OPCODE_BRANCH: begin
                        case (funct3)
                            3'b000: begin alu_op = ALU_SUBTRACT;               branch_condition_met = alu_zero;  end // beq
                            3'b001: begin alu_op = ALU_SUBTRACT;               branch_condition_met = !alu_zero; end // bne
                            3'b100: begin alu_op = ALU_SET_LESS_THAN;          branch_condition_met = !alu_zero; end // blt
                            3'b101: begin alu_op = ALU_SET_LESS_THAN;          branch_condition_met = alu_zero;  end // bge
                            3'b110: begin alu_op = ALU_SET_LESS_THAN_UNSIGNED; branch_condition_met = !alu_zero; end // bltu
                            3'b111: begin alu_op = ALU_SET_LESS_THAN_UNSIGNED; branch_condition_met = alu_zero;  end // bgeu
                            default: ;
                        endcase
                        if (branch_condition_met) next_state = STATE_BRANCH_TAKEN;
                        else                      pc_select  = PC_PLUS_4;
                    end

                    // Jumps to pc + constant and saves the return address (pc + 4) in rd.
                    OPCODE_JAL: begin
                        alu_a_select     = ALU_A_PC;
                        alu_b_select     = ALU_B_IMMEDIATE;
                        register_write   = 1'b1;
                        writeback_select = WRITEBACK_PC_PLUS_4;
                        pc_select        = PC_ALU_RESULT;
                    end

                    // Jumps to rs1 + constant and saves the return address (pc + 4) in rd.
                    OPCODE_JALR: begin
                        alu_b_select     = ALU_B_IMMEDIATE;
                        register_write   = 1'b1;
                        writeback_select = WRITEBACK_PC_PLUS_4;
                        pc_select        = PC_ALU_RESULT;
                    end

                    default: pc_select = PC_PLUS_4; // if nothing, increment
                endcase
            end

            // Write to memory
            STATE_MEMORY_WRITEBACK: begin
                alu_b_select     = ALU_B_IMMEDIATE;
                register_write   = 1'b1;
                writeback_select = WRITEBACK_MEMORY_DATA;
                pc_select        = PC_PLUS_4;
            end

            // Go to new location
            STATE_BRANCH_TAKEN: begin
                alu_a_select = ALU_A_PC;
                alu_b_select = ALU_B_IMMEDIATE;
                pc_select    = PC_ALU_RESULT;
            end

            default: ;
        endcase
    end

endmodule
