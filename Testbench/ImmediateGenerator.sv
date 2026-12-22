
`timescale 1ns/1ps

//========================================
// Immediate Transaction Class
//========================================

class imm_transaction;

    randc bit [1:0] instr_type;

    rand int signed imm;

    rand bit [4:0] rs1;
    rand bit [4:0] rs2;
    rand bit [4:0] rd;

    constraint valid_type {

        instr_type inside {[0:2]};

    }

    constraint valid_immediate {

        // I-Type and S-Type
        if (instr_type inside {0, 1}) {

            imm inside {[-2048:2047]};

        }

        // B-Type
        else {

            imm inside {[-4096:4094]};

            imm % 2 == 0;

        }

    }

endclass


//========================================
// Immediate Generator Testbench
//========================================

module immediate_generator_tb;

    logic [31:0] instruction;
    logic [31:0] imm_out;

    int tests = 0;
    int errors = 0;

    imm_transaction tr;


    //--------------------------------
    // Instruction Type Constants
    //--------------------------------

    localparam [1:0] I_TYPE = 2'd0,
                     S_TYPE = 2'd1,
                     B_TYPE = 2'd2;


    //--------------------------------
    // DUT
    //--------------------------------

    immediate_generator dut(

        .instruction(instruction),
        .imm_out(imm_out)

    );


    //--------------------------------
    // I-Type Instruction Generator
    //--------------------------------

    function automatic logic [31:0] encode_i(

        input int signed imm,
        input logic [4:0] rs1,
        input logic [4:0] rd

    );

        return {

            imm[11:0],
            rs1,
            3'b000,
            rd,
            7'b0010011

        };

    endfunction


    //--------------------------------
    // S-Type Instruction Generator
    //--------------------------------

    function automatic logic [31:0] encode_s(

        input int signed imm,
        input logic [4:0] rs1,
        input logic [4:0] rs2

    );

        return {

            imm[11:5],
            rs2,
            rs1,
            3'b010,
            imm[4:0],
            7'b0100011

        };

    endfunction


    //--------------------------------
    // B-Type Instruction Generator
    //--------------------------------

    function automatic logic [31:0] encode_b(

        input int signed imm,
        input logic [4:0] rs1,
        input logic [4:0] rs2

    );

        return {

            imm[12],
            imm[10:5],
            rs2,
            rs1,
            3'b000,
            imm[4:1],
            imm[11],
            7'b1100011

        };

    endfunction


    //--------------------------------
    // Self-checking Task
    //--------------------------------

    task automatic check_imm(

        input logic [31:0] test_instruction,
        input int signed expected_imm

    );

        // Drive instruction
        instruction = test_instruction;

        #10;

        tests++;

        // Compare actual and expected immediate
        if (imm_out === expected_imm) begin

            $display(
                "PASS: INSTR=%h EXPECTED=%0d ACTUAL=%0d HEX=%h",
                instruction,
                expected_imm,
                $signed(imm_out),
                imm_out
            );

        end

        else begin

            errors++;

            $display(
                "FAIL: INSTR=%h",
                instruction
            );

            $display(
                "Expected: DEC=%0d HEX=%h",
                expected_imm,
                expected_imm
            );

            $display(
                "Actual  : DEC=%0d HEX=%h",
                $signed(imm_out),
                imm_out
            );

        end

    endtask


    //--------------------------------
    // Test Sequence
    //--------------------------------

    initial begin

        tr = new();


        //--------------------------------
        // Test 1: I-Type Instructions
        //--------------------------------

        $display("\n===== I-TYPE IMMEDIATE TESTS =====");


        // Positive immediate: +5
        check_imm(32'h00500093, 5);


        // Negative immediate: -5
        check_imm(32'hFFB00093, -5);


        // Zero immediate
        check_imm(32'h00000093, 0);


        // Maximum positive immediate
        check_imm(32'h7FF00093, 2047);


        // Minimum negative immediate
        check_imm(32'h80000093, -2048);


        // Immediate = -1
        check_imm(32'hFFF00093, -1);


        // Immediate = +1
        check_imm(32'h00100093, 1);


        //--------------------------------
        // Test 2: S-Type Instructions
        //--------------------------------

        $display("\n===== S-TYPE IMMEDIATE TESTS =====");


        // Positive immediate: +8
        check_imm(32'h0020A423, 8);


        // Negative immediate: -8
        check_imm(32'hFE20AC23, -8);


        // Zero immediate
        check_imm(
            encode_s(0, 5'd1, 5'd2),
            0
        );


        // Maximum positive immediate
        check_imm(
            encode_s(2047, 5'd1, 5'd2),
            2047
        );


        // Minimum negative immediate
        check_imm(
            encode_s(-2048, 5'd1, 5'd2),
            -2048
        );


        // Immediate = -1
        check_imm(
            encode_s(-1, 5'd1, 5'd2),
            -1
        );


        // Immediate = +1
        check_imm(
            encode_s(1, 5'd1, 5'd2),
            1
        );


        //--------------------------------
        // Test 3: B-Type Instructions
        //--------------------------------

        $display("\n===== B-TYPE IMMEDIATE TESTS =====");


        // Positive branch offset: +16
        check_imm(32'h00208863, 16);


        // Negative branch offset: -16
        check_imm(32'hFE2088E3, -16);


        // Zero offset
        check_imm(
            encode_b(0, 5'd1, 5'd2),
            0
        );


        // Maximum positive offset
        check_imm(
            encode_b(4094, 5'd1, 5'd2),
            4094
        );


        // Minimum negative offset
        check_imm(
            encode_b(-4096, 5'd1, 5'd2),
            -4096
        );


        // Smallest positive non-zero offset
        check_imm(
            encode_b(2, 5'd1, 5'd2),
            2
        );


        // Negative offset: -2
        check_imm(
            encode_b(-2, 5'd1, 5'd2),
            -2
        );


        //--------------------------------
        // Test 4: Immediate Bit Boundaries
        //--------------------------------

        $display("\n===== IMMEDIATE BIT BOUNDARY TESTS =====");


        // S-Type split-field boundary
        check_imm(
            encode_s(31, 5'd1, 5'd2),
            31
        );

        check_imm(
            encode_s(32, 5'd1, 5'd2),
            32
        );

        check_imm(
            encode_s(-32, 5'd1, 5'd2),
            -32
        );


        // B-Type bit arrangement
        check_imm(
            encode_b(32, 5'd1, 5'd2),
            32
        );

        check_imm(
            encode_b(1024, 5'd1, 5'd2),
            1024
        );

        check_imm(
            encode_b(2048, 5'd1, 5'd2),
            2048
        );


        //--------------------------------
        // Test 5: Unsupported Opcodes
        //--------------------------------

        $display("\n===== UNSUPPORTED OPCODE TESTS =====");


        // R-Type ADD
        check_imm(32'h002081B3, 0);


        // R-Type SUB
        check_imm(32'h40218233, 0);


        // LOAD - not supported by current imm_gen
        check_imm(32'h0040A103, 0);


        // LUI
        check_imm(32'h123450B7, 0);


        // JAL
        check_imm(32'h008000EF, 0);


        // All-zero instruction
        check_imm(32'h00000000, 0);


        // Invalid opcode
        check_imm(32'hFFFFFFFF, 0);


        //--------------------------------
        // Test 6: Instruction Type Transitions
        //--------------------------------

        $display("\n===== INSTRUCTION TYPE TRANSITIONS =====");


        // I-Type negative immediate
        check_imm(
            encode_i(-100, 5'd1, 5'd2),
            -100
        );


        // S-Type positive immediate
        check_imm(
            encode_s(100, 5'd1, 5'd2),
            100
        );


        // B-Type negative immediate
        check_imm(
            encode_b(-200, 5'd1, 5'd2),
            -200
        );


        // Unsupported opcode
        check_imm(32'hFFFFFFFF, 0);


        // I-Type positive immediate
        check_imm(
            encode_i(500, 5'd1, 5'd2),
            500
        );


        //--------------------------------
        // Test 7: Constrained Random Tests
        //--------------------------------

        $display("\n===== RANDOM IMMEDIATE TESTS =====");

        repeat(150) begin

            if (!tr.randomize())
                $fatal(1, "Randomization failed");

            case (tr.instr_type)

                I_TYPE: begin

                    check_imm(

                        encode_i(
                            tr.imm,
                            tr.rs1,
                            tr.rd
                        ),

                        tr.imm

                    );

                end


                S_TYPE: begin

                    check_imm(

                        encode_s(
                            tr.imm,
                            tr.rs1,
                            tr.rs2
                        ),

                        tr.imm

                    );

                end


                B_TYPE: begin

                    check_imm(

                        encode_b(
                            tr.imm,
                            tr.rs1,
                            tr.rs2
                        ),

                        tr.imm

                    );

                end

            endcase

        end


        //--------------------------------
        // Test Summary
        //--------------------------------

        $display("\n===== IMMEDIATE GENERATOR TEST SUMMARY =====");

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

        $dumpfile("immediate_generator_wave.vcd");
        $dumpvars(0, immediate_generator_tb);

    end

endmodule
