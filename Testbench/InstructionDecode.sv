
`timescale 1ns/1ps

//========================================
// Decoder Transaction Class
//========================================

class decode_transaction;

    rand bit [6:0] opcode;
    rand bit [4:0] rd;
    rand bit [2:0] funct3;
    rand bit [4:0] rs1;
    rand bit [4:0] rs2;
    rand bit [6:0] funct7;

endclass


//========================================
// Instruction Decoder Testbench
//========================================

module instruction_decoder_tb;

    logic [31:0] instruction;

    logic [6:0] opcode;
    logic [4:0] rd;
    logic [2:0] funct3;
    logic [4:0] rs1;
    logic [4:0] rs2;
    logic [6:0] funct7;

    int tests = 0;
    int errors = 0;

    decode_transaction tr;


    //--------------------------------
    // DUT
    //--------------------------------

    instruction_decoder dut(

        .instruction(instruction),

        .opcode(opcode),
        .rd(rd),
        .funct3(funct3),
        .rs1(rs1),
        .rs2(rs2),
        .funct7(funct7)

    );


    //--------------------------------
    // Self-checking Task
    //--------------------------------

    task automatic check_decode(

        input logic [31:0] test_instruction,

        input logic [6:0] exp_opcode,
        input logic [4:0] exp_rd,
        input logic [2:0] exp_funct3,
        input logic [4:0] exp_rs1,
        input logic [4:0] exp_rs2,
        input logic [6:0] exp_funct7

    );

        // Drive instruction
        instruction = test_instruction;

        #10;

        tests++;

        // Compare all six decoded fields
        if ((opcode === exp_opcode) &&
            (rd     === exp_rd)     &&
            (funct3 === exp_funct3) &&
            (rs1    === exp_rs1)    &&
            (rs2    === exp_rs2)    &&
            (funct7 === exp_funct7)) begin

            $display(
                "PASS: INSTR=%h OPCODE=%h RD=%0d FUNCT3=%h RS1=%0d RS2=%0d FUNCT7=%h",
                instruction, opcode, rd,
                funct3, rs1, rs2, funct7
            );

        end

        else begin

            errors++;

            $display("FAIL: INSTRUCTION=%h",
                     instruction);

            $display(
                "Expected: OPCODE=%h RD=%0d FUNCT3=%h RS1=%0d RS2=%0d FUNCT7=%h",
                exp_opcode, exp_rd, exp_funct3,
                exp_rs1, exp_rs2, exp_funct7
            );

            $display(
                "Actual  : OPCODE=%h RD=%0d FUNCT3=%h RS1=%0d RS2=%0d FUNCT7=%h",
                opcode, rd, funct3,
                rs1, rs2, funct7
            );

        end

    endtask


    //--------------------------------
    // Test Sequence
    //--------------------------------

    initial begin

        tr = new();


        //--------------------------------
        // Test 1: Supported Instructions
        //--------------------------------

        $display("\n===== SUPPORTED INSTRUCTIONS =====");


        // ADDI x1, x0, 1
        check_decode(
            32'h00100093,
            7'h13, 5'd1, 3'd0,
            5'd0, 5'd1, 7'h00
        );


        // ADDI x2, x0, 2
        check_decode(
            32'h00200113,
            7'h13, 5'd2, 3'd0,
            5'd0, 5'd2, 7'h00
        );


        // ADD x3, x1, x2
        check_decode(
            32'h002081B3,
            7'h33, 5'd3, 3'd0,
            5'd1, 5'd2, 7'h00
        );


        // SUB x4, x3, x2
        check_decode(
            32'h40218233,
            7'h33, 5'd4, 3'd0,
            5'd3, 5'd2, 7'h20
        );


        // AND x5, x3, x2
        check_decode(
            32'h0021F2B3,
            7'h33, 5'd5, 3'd7,
            5'd3, 5'd2, 7'h00
        );


        // OR x6, x3, x2
        check_decode(
            32'h0021E333,
            7'h33, 5'd6, 3'd6,
            5'd3, 5'd2, 7'h00
        );


        // XOR x7, x3, x2
        check_decode(
            32'h0021C3B3,
            7'h33, 5'd7, 3'd4,
            5'd3, 5'd2, 7'h00
        );


        // SLL x8, x1, x2
        check_decode(
            32'h00209433,
            7'h33, 5'd8, 3'd1,
            5'd1, 5'd2, 7'h00
        );


        // SRL x9, x1, x2
        check_decode(
            32'h0020D4B3,
            7'h33, 5'd9, 3'd5,
            5'd1, 5'd2, 7'h00
        );


        // SLT x10, x1, x2
        check_decode(
            32'h0020A533,
            7'h33, 5'd10, 3'd2,
            5'd1, 5'd2, 7'h00
        );


        //--------------------------------
        // Test 2: Immediate Instructions
        //--------------------------------

        $display("\n===== IMMEDIATE FIELD TESTS =====");


        // ADDI x1, x0, -5
        check_decode(
            32'hFFB00093,
            7'h13, 5'd1, 3'd0,
            5'd0, 5'd27, 7'h7F
        );


        // ADDI x1, x0, 2047
        check_decode(
            32'h7FF00093,
            7'h13, 5'd1, 3'd0,
            5'd0, 5'd31, 7'h3F
        );


        // ADDI x1, x0, -2048
        check_decode(
            32'h80000093,
            7'h13, 5'd1, 3'd0,
            5'd0, 5'd0, 7'h40
        );


        //--------------------------------
        // Test 3: Boundary Values
        //--------------------------------

        $display("\n===== BOUNDARY TESTS =====");


        // All bits zero
        check_decode(
            32'h00000000,
            7'h00, 5'd0, 3'd0,
            5'd0, 5'd0, 7'h00
        );


        // All bits one
        check_decode(
            32'hFFFFFFFF,
            7'h7F, 5'd31, 3'd7,
            5'd31, 5'd31, 7'h7F
        );


        // Alternating bit pattern
        check_decode(
            32'hAAAAAAAA,
            7'h2A, 5'd21, 3'd2,
            5'd21, 5'd10, 7'h55
        );


        // Alternating bit pattern
        check_decode(
            32'h55555555,
            7'h55, 5'd10, 3'd5,
            5'd10, 5'd21, 7'h2A
        );


        //--------------------------------
        // Test 4: Other Instruction Formats
        //--------------------------------

        $display("\n===== OTHER INSTRUCTION FORMATS =====");


        // SW x2, 8(x1)
        check_decode(
            32'h0020A423,
            7'h23, 5'd8, 3'd2,
            5'd1, 5'd2, 7'h00
        );


        // BEQ x1, x2, 16
        check_decode(
            32'h00208863,
            7'h63, 5'd16, 3'd0,
            5'd1, 5'd2, 7'h00
        );


        //--------------------------------
        // Test 5: Randomized Instructions
        //--------------------------------

        $display("\n===== RANDOM DECODE TESTS =====");

        repeat(100) begin

            if (!tr.randomize())
                $fatal(1, "Randomization failed");

            // Construct instruction from random fields
            check_decode(

                {
                    tr.funct7,
                    tr.rs2,
                    tr.rs1,
                    tr.funct3,
                    tr.rd,
                    tr.opcode
                },

                tr.opcode,
                tr.rd,
                tr.funct3,
                tr.rs1,
                tr.rs2,
                tr.funct7

            );

        end


        //--------------------------------
        // Test Summary
        //--------------------------------

        $display("\n===== DECODER TEST SUMMARY =====");

        $display("Total Tests  : %0d", tests);
        $display("Passed Tests : %0d", tests - errors);
        $display("Failed Tests : %0d", errors);

        if (errors == 0)
            $display("FINAL RESULT : PASS");

        else
            $fatal(1, "FINAL RESULT : FAIL");

        $finish;

    end


    //--------------------------------
    // Waveform Generation
    //--------------------------------

    initial begin

        $dumpfile("decoder_wave.vcd");
        $dumpvars(0, instruction_decoder_tb);

    end

endmodule
