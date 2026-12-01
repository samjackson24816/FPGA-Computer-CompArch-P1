


`include "alu.sv"

module alu_tb;

    logic [31:0] in_alu1, in_alu2;
    logic [3:0] op_alu;
    logic [31:0] out_alu;


    int tests = 0;
    int failures = 0;

    alu alu (.in_alu1(in_alu1), .in_alu2(in_alu2), .op_alu(op_alu), .out_alu(out_alu));


    task check(input string name, input logic [7:0] in1, input logic [7:0] in2, input logic [7:0] op, input logic [7:0] expected);
        in_alu1 = in1;
        in_alu2 = in2;
        op_alu = op;

        #1;

        tests++;
        if (out_alu !== expected) begin
            failures++;
            $display("Fail %s: in1=%h in2=%h expected=%h got=%h", name, in1, in2, op_alu, expected);
        end

    endtask

    task report_end;
        $display("\n\n");
        if (failures == 0) begin
            $display("All %0d tests passed!", tests);
        end else begin
            $display("Passed tests: %0d Failed tests: %0d", tests-failures, failures);
        end
        $display("\n\n");
    endtask


    initial begin 
        $dumpfile("alu.vcd");
        $dumpvars(0, alu_tb);

        check("add", 1, 1, 4'b0000, 2);

        report_end();
    end



endmodule
    





    
    
