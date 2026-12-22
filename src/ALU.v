
`timescale 1ns/1ps

//========================================
// 1. Arithmetic Logic Unit (ALU)
//========================================

module alu(
    input  [31:0] a,
    input  [31:0] b,
    input  [3:0] alu_sel,

    output reg [31:0] result,
    output zero
);

    // ALU operation codes
    localparam [3:0] ADD = 4'b0000,
                     SUB = 4'b0001,
                     AND = 4'b0010,
                     OR  = 4'b0011,
                     XOR = 4'b0100,
                     SLT = 4'b0101,
                     SLL = 4'b0110,
                     SRL = 4'b0111;

    always @(*) begin

        case(alu_sel)

            ADD: result = a + b;

            SUB: result = a - b;

            AND: result = a & b;

            OR:  result = a | b;

            XOR: result = a ^ b;

            SLT: result = ($signed(a) < $signed(b))
                          ? 32'd1 : 32'd0;

            SLL: result = a << b[4:0];

            SRL: result = a >> b[4:0];

            default: result = 32'd0;

        endcase

    end

    assign zero = (result == 32'd0);

endmodule
