// Testbench
// Program 1 (pc 0x1000-0x1088) and program 2 (pc 0x108C-0x1184) reuse the same registers, so the
// registers are checked in two phases: when the pc reaches the start of program 2, then when it reaches the final loop
`timescale 10ns/10ns
`include "top.sv"

module top_tb;

    logic clk = 0;
    integer errors = 0;
    logic led;
    logic red;
    logic blue;
    logic green;

    top dut (.clk(clk), .led(led), .red(red), .blue(blue), .green(green));

    always #4 clk = ~clk;

    task check(input integer idx, input [31:0] expected);
        begin
            if (dut.u_rf.regs[idx] === expected)
                $display("PASS  x%0d = 0x%08h", idx, expected);
            else begin
                $display("FAIL  x%0d = 0x%08h, expected 0x%08h", idx, dut.u_rf.regs[idx], expected);
                errors = errors + 1;
            end
        end
    endtask

    // Instruction trace for the report 
    // start_ns is where it begins in GTKWave. Counting starts at 1 because the first fetch ends before the first negedge.
    integer trace, cycles = 1, start_ns = 0;

    initial trace = $fopen("top_tb_trace.txt", "w");

    always @(negedge clk) begin

        cycles = cycles + 1;

        if (dut.pc_select != PC_HOLD) begin

            $fwrite(trace, "%6d ns  pc=%h  instr=%h  %0d cycles", start_ns, dut.pc, dut.instruction, cycles);
            if (dut.memory_write)        $fwrite(trace, "  mem[%h] <= %h", dut.alu_result, dut.rs2_data);

            else if (dut.register_write) $fwrite(trace, "  x%0d <= %h", dut.instruction[11:7], dut.rd_data);

            if (dut.pc_select == PC_ALU_RESULT) $fwrite(trace, "  pc <= %h", {dut.alu_result[31:1], 1'b0});

            $fwrite(trace, "\n");

            cycles = 0;
            start_ns = ($time + 4) * 10;   // next instruction starts at the next rising edge

        end
    end

    initial begin
        $dumpfile("top_tb.vcd");
        $dumpvars(0, top_tb);

        // Phase 1: program 1 (lui/auipc, ALU ops, jal/jalr, beq/blt/bltu, byte/half/word loads+stores)
        wait (dut.pc == 32'h0000108C);
        @(negedge clk);
        $display("Program 1 results");
        check(0, 32'h00000000);
        check(1, 32'hFEDCBA98);
        check(2, 32'h0FEDCBA9);
        check(3, 32'hFFEDCBA9);
        check(4, 32'h00123456);
        check(5, 32'h00000002);
        check(6, 32'h00123458);
        check(7, 32'h00000002);
        check(8, 32'h0048D158);
        check(9, 32'h0048D15F);
        check(10, 32'h12346028);
        check(11, 32'h00000001);
        check(12, 32'h00000000);
        check(13, 32'h00001038);
        check(14, 32'h00001060);
        check(15, 32'h00000000);
        check(16, 32'h00001048);
        check(17, 32'h000000C0);
        check(20, 32'hFFFFC0C0);
        check(21, 32'h0000C0C0);
        check(22, 32'hFFFFFFC0);
        check(23, 32'h000000C0);
        //PHase 2: program 2 (data-memory loads/stores of every size, remaining ALU ops, all six branches taken &
        // not taken, jal/jalr/auipc, x0 write protection, fence)
        wait (dut.pc == 32'h00001184);
        @(negedge clk);
        $display("Program 2 results");
        check(0, 32'h00000000);
        check(1, 32'hFFFFFFFF);
        check(2, 32'h12345678);
        check(3, 32'h12345678);
        check(4, 32'h5678FFFF);
        check(5, 32'h0000FF78);
        check(6, 32'hFFFFFFFF);
        check(7, 32'h000000FF);
        check(8, 32'hFFFFFFFF);
        check(9, 32'h0000FFFF);
        check(10, 32'h00005678);
        check(11, 32'h00000005);
        check(12, 32'hFFFFFFFD);
        check(13, 32'h00000001);
        check(14, 32'h00000000);
        check(15, 32'h00000001);
        check(16, 32'h00000078);
        check(17, 32'h00000050);
        check(18, 32'h12345678);
        check(19, 32'hFFFFFFFD);
        check(20, 32'hFFFFFFF8);
        check(21, 32'h07FFFFFF);
        check(22, 32'hFFFFFFFF);
        check(23, 32'h000000A0);
        check(24, 32'h0000003F);
        check(25, 32'h0000116C);
        check(26, 32'h00000000);
        check(27, 32'h00000000);
        check(28, 32'h00001170);
        check(29, 32'h00001178);
        check(30, 32'h00000000);
        check(31, 32'h00000007);

        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TEST(S) FAILED", errors);
        $finish;
    end

    // watchdog in case the pc never reaches the expected addresses
    initial begin
        #200000;
        $display("TIMEOUT: program did not finish");
        $finish;
    end

endmodule