
`timescale 1ns/1ps

//========================================
// PC Transaction Class
//========================================

class pc_transaction;

    rand bit [31:0] pc_next;

endclass


//========================================
// Program Counter Testbench
//========================================

module pc_tb;

    logic clk;
    logic rst;

    logic [31:0] pc_next;
    logic [31:0] pc_current;

    int tests = 0;
    int errors = 0;

    pc_transaction tr;


    //--------------------------------
    // DUT
    //--------------------------------

    program_counter dut(

        .clk(clk),
        .rst(rst),
        .pc_next(pc_next),
        .pc_current(pc_current)

    );


    //--------------------------------
    // Clock Generation
    //--------------------------------

    initial clk = 0;

    always #5 clk = ~clk;


    //--------------------------------
    // Self-checking Task
    //--------------------------------

    task automatic check_pc(

        input logic [31:0] expected_pc

    );

        tests++;

        if (pc_current === expected_pc) begin

            $display(
                "PASS: PC_NEXT=%h EXPECTED=%h ACTUAL=%h",
                pc_next, expected_pc, pc_current
            );

        end

        else begin

            errors++;

            $display(
                "FAIL: PC_NEXT=%h EXPECTED=%h ACTUAL=%h",
                pc_next, expected_pc, pc_current
            );

        end

    endtask


    //--------------------------------
    // PC Update Task
    //--------------------------------

    task automatic update_pc(

        input logic [31:0] next_value

    );

        logic [31:0] previous_pc;

        // Drive input at negative edge
        @(negedge clk);

        previous_pc = pc_current;

        pc_next = next_value;

        // PC should not change before positive edge
        #1;

        check_pc(previous_pc);

        // PC should update at positive edge
        @(posedge clk);

        #1;

        check_pc(next_value);

    endtask


    //--------------------------------
    // Reset Task
    //--------------------------------

    task automatic reset_pc();

        @(negedge clk);

        rst = 1;

        // Non-zero input during reset
        pc_next = 32'h12345678;

        // Check asynchronous reset
        #1;

        check_pc(32'd0);

        // Check reset priority at positive edge
        @(posedge clk);

        #1;

        check_pc(32'd0);

        // Release reset
        @(negedge clk);

        rst = 0;

        // PC should remain zero until positive edge
        #1;

        check_pc(32'd0);

        // Check normal operation after reset
        @(posedge clk);

        #1;

        check_pc(32'h12345678);

    endtask


    //--------------------------------
    // Test Sequence
    //--------------------------------

    initial begin

        rst = 0;
        pc_next = 32'd0;

        tr = new();


        //--------------------------------
        // Test 1: Initial Reset
        //--------------------------------

        $display("\n===== INITIAL RESET TEST =====");

        reset_pc();


        //--------------------------------
        // Test 2: Sequential PC Values
        //--------------------------------

        $display("\n===== SEQUENTIAL PC TEST =====");

        update_pc(32'd0);
        update_pc(32'd4);
        update_pc(32'd8);
        update_pc(32'd12);
        update_pc(32'd16);
        update_pc(32'd20);


        //--------------------------------
        // Test 3: Arbitrary PC Values
        //--------------------------------

        $display("\n===== ARBITRARY PC TEST =====");

        update_pc(32'd100);
        update_pc(32'd15);
        update_pc(32'd200);
        update_pc(32'd4);


        //--------------------------------
        // Test 4: Repeated PC Values
        //--------------------------------

        $display("\n===== REPEATED PC TEST =====");

        update_pc(32'd64);
        update_pc(32'd64);
        update_pc(32'd64);


        //--------------------------------
        // Test 5: Boundary Values
        //--------------------------------

        $display("\n===== BOUNDARY VALUE TEST =====");

        update_pc(32'h00000000);
        update_pc(32'hFFFFFFFF);
        update_pc(32'hFFFFFFFC);
        update_pc(32'h80000000);
        update_pc(32'h7FFFFFFF);


        //--------------------------------
        // Test 6: Reset During Operation
        //--------------------------------

        $display("\n===== MID-OPERATION RESET =====");

        update_pc(32'hABCDEF00);

        reset_pc();


        //--------------------------------
        // Test 7: Random Transactions
        //--------------------------------

        $display("\n===== RANDOM PC TESTS =====");

        repeat(100) begin

            if (!tr.randomize())
                $fatal(1, "Randomization failed");

            update_pc(tr.pc_next);

        end


        //--------------------------------
        // Test 8: Final Reset
        //--------------------------------

        $display("\n===== FINAL RESET TEST =====");

        reset_pc();


        //--------------------------------
        // Test Summary
        //--------------------------------

        $display("\n===== PC TEST SUMMARY =====");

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

        $dumpfile("pc_wave.vcd");
        $dumpvars(0, pc_tb);

    end

endmodule
