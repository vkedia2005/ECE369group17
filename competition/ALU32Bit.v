`timescale 1ns / 1ps

module ALU32Bit(ALUControl, A, B, ALUResult, ALUResult64, Zero);

    input  [4:0]  ALUControl;
    input  [31:0] A, B;

    output reg [31:0] ALUResult;    // normal 32-bit result
    output     [63:0] ALUResult64;  // kept for port compatibility (unused)
    output            Zero;

    // ---- operation encoding ----
    localparam OP_ADD     = 5'd0;
    localparam OP_SUB     = 5'd1;
    localparam OP_AND     = 5'd3;
    localparam OP_OR      = 5'd4;
    localparam OP_XOR     = 5'd5;
    localparam OP_NOR     = 5'd6;
    localparam OP_SLL     = 5'd7;
    localparam OP_SRL     = 5'd8;
    localparam OP_SLT     = 5'd9;
    localparam OP_BGEZ    = 5'd10;
    localparam OP_BGTZ    = 5'd11;
    localparam OP_BLEZ    = 5'd12;
    localparam OP_BLTZ    = 5'd13;
    localparam OP_ABSDIFF = 5'd14;

    wire [31:0] diff_ab = A - B;
    wire [31:0] diff_ba = B - A;

    assign ALUResult64 = 64'd0;

    always @(*) begin
        ALUResult = 32'd0;

        case (ALUControl)
            OP_ADD     : ALUResult = A + B;
            OP_SUB     : ALUResult = diff_ab;
            OP_AND     : ALUResult = A & B;
            OP_OR      : ALUResult = A | B;
            OP_XOR     : ALUResult = A ^ B;
            OP_NOR     : ALUResult = ~(A | B);
            OP_SLL     : ALUResult = A << B[4:0];
            OP_SRL     : ALUResult = A >> B[4:0];
            OP_SLT     : ALUResult = ($signed(A) <  $signed(B)) ? 32'd1 : 32'd0;
            OP_BGEZ    : ALUResult = ($signed(A) >= 0) ? 32'd1 : 32'd0;
            OP_BGTZ    : ALUResult = ($signed(A) >  0) ? 32'd1 : 32'd0;
            OP_BLEZ    : ALUResult = ($signed(A) <= 0) ? 32'd1 : 32'd0;
            OP_BLTZ    : ALUResult = ($signed(A) <  0) ? 32'd1 : 32'd0;
            OP_ABSDIFF : ALUResult = ($signed(A) >= $signed(B)) ? diff_ab : diff_ba;
            default    : ALUResult = 32'd0;
        endcase
    end

    assign Zero = (ALUResult == 32'd0);

endmodule