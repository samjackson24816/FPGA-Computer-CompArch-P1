# make test   runs every testbench (this is what CI runs)
# make alu    runs only the ALU testbench
# make cpu    runs only the full processor testbench (writes top_tb.vcd and top_tb_trace.txt)

test: alu cpu

alu:
	iverilog -g2012 -o alu_tb.vvp alu_tb.sv
	vvp alu_tb.vvp | tee alu_tb.log
	grep -q "tests passed" alu_tb.log

cpu:
	iverilog -g2012 -o top_tb.vvp top_tb.sv
	vvp top_tb.vvp | tee top_tb.log
	grep -q "ALL TESTS PASSED" top_tb.log

clean:
	rm -f *.vvp *.vcd *.log top_tb_trace.txt

.PHONY: test alu cpu clean
