
`timescale 1ns/1ps

//========================================
// ALU Transaction Class
//========================================

class alu_transaction;

    rand bit [31:0] a;
    rand bit [31:0] b;
    randc bit [3:0] alu_sel;

    constraint valid_opcode {
        alu_sel inside {[0:7]};
    }

endclass


//========================================
// ALU Testbench
//========================================

module alu_tb;

    logic [31:0] a;
    logic [31:0] b;
    logic [3:0] alu_sel;

    logic [31:0] result;
    logic zero;

    int tests = 0;
    int errors = 0;

    alu_transaction tr;


    //--------------------------------
    // ALU Operation Codes
    //--------------------------------

    localparam [3:0] ADD = 4'd0,
                     SUB = 4'd1,
                     AND = 4'd2,
                     OR  = 4'd3,
                     XOR = 4'd4,
                     SLT = 4'd5,
                     SLL = 4'd6,
                     SRL = 4'd7;


    //--------------------------------
    // DUT
    //--------------------------------

    alu dut(

        .a(a),
        .b(b),
        .alu_sel(alu_sel),
        .result(result),
        .zero(zero)

    );


    //--------------------------------
    // Operation Name
    //--------------------------------

    function automatic string op_name(
        input logic [3:0] op
    );

        case(op)

            ADD: return "ADD";
            SUB: return "SUB";
            AND: return "AND";
            OR : return "OR";
            XOR: return "XOR";
            SLT: return "SLT";
            SLL: return "SLL";
            SRL: return "SRL";

            default: return "INVALID";

        endcase

    endfunction


    //--------------------------------
    // Reference Model
    //--------------------------------

    function automatic logic [31:0] reference_alu(

        input logic [31:0] x,
        input logic [31:0] y,
        input logic [3:0] op

    );

        case(op)

            ADD: reference_alu = x + y;

            SUB: reference_alu = x - y;

            AND: reference_alu = x & y;

            OR:  reference_alu = x | y;

            XOR: reference_alu = x ^ y;

            SLT: reference_alu =
                 ($signed(x) < $signed(y))
                 ? 32'd1 : 32'd0;

            SLL: reference_alu = x << y[4:0];

            SRL: reference_alu = x >> y[4:0];

            default: reference_alu = 32'd0;

        endcase

    endfunction


    //--------------------------------
    // Self-checking Task
    //--------------------------------

    task automatic check_alu(

        input logic [31:0] test_a,
        input logic [31:0] test_b,
        input logic [3:0] test_op,
        input logic [31:0] expected_result

    );

        logic expected_zero;

        // Drive inputs
        a = test_a;
        b = test_b;
        alu_sel = test_op;

        expected_zero = (expected_result == 32'd0);

        #10;

        tests++;

        // Compare actual and expected outputs
        if ((result === expected_result) &&
            (zero === expected_zero)) begin

            $display(
                "PASS: OP=%s A=%h B=%h RESULT=%h ZERO=%b",
                op_name(alu_sel),
                a, b, result, zero
            );

        end

        else begin

            errors++;

            $display(
                "FAIL: OP=%s A=%h B=%h",
                op_name(alu_sel), a, b
            );

            $display(
                "Expected RESULT=%h ZERO=%b",
                expected_result, expected_zero
            );

            $display(
                "Actual   RESULT=%h ZERO=%b",
                result, zero
            );

        end

    endtask


    //--------------------------------
    // Test Sequence
    //--------------------------------

    initial begin

        tr = new();


        //--------------------------------
        // Directed Tests
        //--------------------------------

        $display("\n===== DIRECTED TESTS =====");


        // ADD
        check_alu(32'd10, 32'd20, ADD, 32'd30);

        check_alu(32'hFFFFFFFF, 32'd1,
                  ADD, 32'd0);

        check_alu(32'h7FFFFFFF, 32'd1,
                  ADD, 32'h80000000);


        // SUB
        check_alu(32'd20, 32'd10, SUB, 32'd10);

        check_alu(32'd0, 32'd1,
                  SUB, 32'hFFFFFFFF);

        check_alu(32'd15, 32'd15, SUB, 32'd0);


        // AND
        check_alu(32'hAAAAAAAA, 32'h55555555,
                  AND, 32'd0);

        check_alu(32'hFFFFFFFF, 32'h12345678,
                  AND, 32'h12345678);


        // OR
        check_alu(32'hAAAAAAAA, 32'h55555555,
                  OR, 32'hFFFFFFFF);

        check_alu(32'd0, 32'd0, OR, 32'd0);


        // XOR
        check_alu(32'hFFFFFFFF, 32'hFFFFFFFF,
                  XOR, 32'd0);

        check_alu(32'hAAAAAAAA, 32'h55555555,
                  XOR, 32'hFFFFFFFF);


        // Signed SLT
        check_alu(32'd5, 32'd10, SLT, 32'd1);

        check_alu(32'd10, 32'd5, SLT, 32'd0);

        check_alu(32'hFFFFFFFF, 32'd1,
                  SLT, 32'd1);

        check_alu(32'd1, 32'hFFFFFFFF,
                  SLT, 32'd0);

        check_alu(32'd5, 32'd5, SLT, 32'd0);

        check_alu(32'h80000000, 32'h7FFFFFFF,
                  SLT, 32'd1);


        // SLL
        check_alu(32'd1, 32'd0, SLL, 32'd1);

        check_alu(32'd1, 32'd31,
                  SLL, 32'h80000000);

        check_alu(32'd1, 32'd32, SLL, 32'd1);

        check_alu(32'h80000000, 32'd1,
                  SLL, 32'd0);


        // SRL
        check_alu(32'h80000000, 32'd1,
                  SRL, 32'h40000000);

        check_alu(32'h80000000, 32'd31,
                  SRL, 32'd1);

        check_alu(32'hFFFFFFFF, 32'd0,
                  SRL, 32'hFFFFFFFF);

        check_alu(32'hFFFFFFFF, 32'd32,
                  SRL, 32'hFFFFFFFF);


        // Invalid ALU selections
        for (int i = 8; i < 16; i++) begin

            check_alu(32'd10, 32'd20,
                      i[3:0], 32'd0);

        end


        //--------------------------------
        // Constrained Random Tests
        //--------------------------------

        $display("\n===== RANDOM TESTS =====");

        repeat(100) begin

            if (!tr.randomize())
                $fatal(1, "Randomization failed");

            check_alu(

                tr.a,
                tr.b,
                tr.alu_sel,

                reference_alu(
                    tr.a,
                    tr.b,
                    tr.alu_sel
                )

            );

        end


        //--------------------------------
        // Test Summary
        //--------------------------------

        $display("\n===== ALU TEST SUMMARY =====");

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

        $dumpfile("alu_wave.vcd");
        $dumpvars(0, alu_tb);

    end

endmodule
