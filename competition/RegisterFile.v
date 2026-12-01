`timescale 1ns / 1ps

////////////////////////////////////////////////////////////////////////////////
// ECE369 - Computer Architecture
// 
//
//
// Student(s) Name and Last Name: FILL IN YOUR INFO HERE!
//
//
// Module - register_file.v
// Description - Implements a register file with 32 32-Bit wide registers.
//
// 
// INPUTS:-
// ReadRegister1: 5-Bit address to select a register to be read through 32-Bit 
//                output port 'ReadRegister1'.
// ReadRegister2: 5-Bit address to select a register to be read through 32-Bit 
//                output port 'ReadRegister2'.
// WriteRegister: 5-Bit address to select a register to be written through 32-Bit
//                input port 'WriteRegister'.
// WriteData: 32-Bit write input port.
// RegWrite: 1-Bit control input signal.
//
// OUTPUTS:-
// ReadData1: 32-Bit registered output. 
// ReadData2: 32-Bit registered output. 
//
// FUNCTIONALITY:-
// 'ReadRegister1' and 'ReadRegister2' are two 5-bit addresses to read two 
// registers simultaneously. The two 32-bit data sets are available on ports 
// 'ReadData1' and 'ReadData2', respectively. 'ReadData1' and 'ReadData2' are 
// registered outputs (output of register file is written into these registers 
// at the falling edge of the clock). You can view it as if outputs of registers
// specified by ReadRegister1 and ReadRegister2 are written into output 
// registers ReadData1 and ReadData2 at the falling edge of the clock. 
//
// 'RegWrite' signal is high during the rising edge of the clock if the input 
// data is to be written into the register file. The contents of the register 
// specified by address 'WriteRegister' in the register file are modified at the 
// rising edge of the clock if 'RegWrite' signal is high. The D-flip flops in 
// the register file are positive-edge (rising-edge) triggered. (You have to use 
// this information to generate the write-clock properly.) 
//
// NOTE:-
// We will design the register file such that the contents of registers do not 
// change for a pre-specified time before the falling edge of the clock arrives 
// to allow for data multiplexing and setup time.
////////////////////////////////////////////////////////////////////////////////

module RegisterFile(ReadRegister1, ReadRegister2, WriteRegister, WriteData, RegWrite, Clk, ReadData1, ReadData2, V0, V1, SAD);

	/* Please fill in the implementation here... */
	input [4:0] ReadRegister1;
    input [4:0] ReadRegister2;
    input [4:0] WriteRegister;
    input [31:0] WriteData;
    input RegWrite;
    input Clk;

    // Outputs
    output [31:0] ReadData1;
    output [31:0] ReadData2;
    output [31:0] V0;     // $v0 ($2): row of the current minimum SAD (Lab 7 display)
    output [31:0] V1;     // $v1 ($3): col of the current minimum SAD (Lab 7 display)
    output [31:0] SAD;    // $t7 ($15): current minimum SAD (competition testbench / display)

    /* Please fill in the implementation here... */
    
    // 32 registers, each 32 bits wide
    reg [31:0] reg_file [0:31]; 
    
    // Initialize all registers to 0 for simulation
    integer i;
    initial begin
        for (i = 0; i < 32; i = i + 1) begin
            reg_file[i] = 32'd0;
        end
    end

    // Write operation: Rising edge of the clock
    always @(posedge Clk) begin
        // Only write if RegWrite is high AND the target is NOT Register 0
        if (RegWrite == 1'b1 && WriteRegister != 5'd0) begin
            reg_file[WriteRegister] <= WriteData;
        end
    end

    // Combinational read with write-through bypass (Lab 8 critical-path fix).
    // The old version read on the falling edge, so every path from the register
    // file into the ID stage (branch compare -> flush/stall -> IF/ID) only had half
    // a clock period. Reading combinationally gives ID the full cycle. Behavior is
    // the same: the value ID/EX captures at the rising edge is identical, and a
    // register being written by WB this cycle is still passed straight through.
    assign ReadData1 = (RegWrite && WriteRegister != 5'd0 && WriteRegister == ReadRegister1)
                       ? WriteData : reg_file[ReadRegister1];
    assign ReadData2 = (RegWrite && WriteRegister != 5'd0 && WriteRegister == ReadRegister2)
                       ? WriteData : reg_file[ReadRegister2];

    // Lab 7: $v0/$v1 straight to the top level for the 7-segment display
    assign V0 = reg_file[2];
    assign V1 = reg_file[3];
    assign SAD = reg_file[15];   // vbsme keeps the best SAD in $t7

endmodule
