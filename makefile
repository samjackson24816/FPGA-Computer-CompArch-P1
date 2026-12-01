test:

	iverilog -g2012 -o alu_tb.vvp alu_tb.sv
	vvp alu_tb.vvp