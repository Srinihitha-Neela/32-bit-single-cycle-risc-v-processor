
`timescale 1ns/1ps

//========================================
// Instruction Transaction Class
//========================================

class instr_transaction;

    rand bit [31:0] pc;

    constraint address_distribution {

        pc dist {
            [32'd0:32'd15]             :/ 50,
            [32'd16:32'hFFFFFFFF]      :/ 50
        };

    }

endclass


//========================================
// Instruction Memory Testbench
//========================================

module instruction_memory_tb;

    logic [31:0] pc;
    logic [31:0] instruction;

    int tests = 0;
    int errors = 0;

    instr_transaction tr;


    //--------------------------------
    // DUT
    //--------------------------------

    instruction_memory dut(

        .pc(pc),
        .instruction(instruction)

    );


    //--------------------------------
    // Reference Model
    //--------------------------------

    function automatic logic [31:0] reference_memory(

        input logic [31:0] addr

    );

        case (addr / 32'd4)

            32'd0: reference_memory = 32'h00500093;

            32'd1: reference_memory = 32'h00700113;

            32'd2: reference_memory = 32'h002081B3;

            32'd3: reference_memory = 32'h40218233;

            default:
                reference_memory = 32'h00000013;

        endcase

    endfunction


    //--------------------------------
    // Self-checking Task
    //--------------------------------

    task automatic check_instruction(

        input logic [31:0] test_pc,
        input logic [31:0] expected_instruction

    );

        // Drive input
        pc = test_pc;

        #10;

        tests++;

        // Compare actual and expected instruction
        if (instruction === expected_instruction) begin

            $display(
                "PASS: PC=%h EXPECTED=%h ACTUAL=%h",
                pc, expected_instruction, instruction
            );

        end

        else begin

            errors++;

            $display(
                "FAIL: PC=%h EXPECTED=%h ACTUAL=%h",
                pc, expected_instruction, instruction
            );

        end

    endtask


    //--------------------------------
    // Test Sequence
    //--------------------------------

    initial begin

        tr = new();


        //--------------------------------
        // Test 1: Sequential Fetch
        //--------------------------------

        $display("\n===== SEQUENTIAL FETCH TEST =====");

        check_instruction(32'd0,  32'h00500093);

        check_instruction(32'd4,  32'h00700113);

        check_instruction(32'd8,  32'h002081B3);

        check_instruction(32'd12, 32'h40218233);


        //--------------------------------
        // Test 2: Non-sequential Fetch
        //--------------------------------

        $display("\n===== NON-SEQUENTIAL FETCH TEST =====");

        check_instruction(32'd12, 32'h40218233);

        check_instruction(32'd0,  32'h00500093);

        check_instruction(32'd8,  32'h002081B3);

        check_instruction(32'd4,  32'h00700113);


        //--------------------------------
        // Test 3: Repeated Fetch
        //--------------------------------

        $display("\n===== REPEATED FETCH TEST =====");

        repeat(3) begin

            check_instruction(32'd8, 32'h002081B3);

        end


        //--------------------------------
        // Test 4: Out-of-range Addresses
        //--------------------------------

        $display("\n===== OUT-OF-RANGE TEST =====");

        check_instruction(32'd16,  32'h00000013);

        check_instruction(32'd20,  32'h00000013);

        check_instruction(32'd124, 32'h00000013);

        check_instruction(32'd128, 32'h00000013);

        check_instruction(32'd256, 32'h00000013);


        //--------------------------------
        // Test 5: Unaligned Addresses
        //--------------------------------

        $display("\n===== UNALIGNED ADDRESS TEST =====");

        check_instruction(32'd1,  32'h00500093);

        check_instruction(32'd2,  32'h00500093);

        check_instruction(32'd3,  32'h00500093);


        check_instruction(32'd5,  32'h00700113);

        check_instruction(32'd6,  32'h00700113);

        check_instruction(32'd7,  32'h00700113);


        check_instruction(32'd9,  32'h002081B3);

        check_instruction(32'd10, 32'h002081B3);

        check_instruction(32'd11, 32'h002081B3);


        check_instruction(32'd13, 32'h40218233);

        check_instruction(32'd14, 32'h40218233);

        check_instruction(32'd15, 32'h40218233);


        //--------------------------------
        // Test 6: Boundary Addresses
        //--------------------------------

        $display("\n===== BOUNDARY ADDRESS TEST =====");

        check_instruction(32'h00000000, 32'h00500093);

        check_instruction(32'h0000000F, 32'h40218233);

        check_instruction(32'h00000010, 32'h00000013);

        check_instruction(32'h7FFFFFFF, 32'h00000013);

        check_instruction(32'h80000000, 32'h00000013);

        check_instruction(32'hFFFFFFFC, 32'h00000013);

        check_instruction(32'hFFFFFFFF, 32'h00000013);


        //--------------------------------
        // Test 7: Constrained Random Tests
        //--------------------------------

        $display("\n===== RANDOM FETCH TESTS =====");

        repeat(100) begin

            if (!tr.randomize())
                $fatal(1, "Randomization failed");

            check_instruction(

                tr.pc,

                reference_memory(tr.pc)

            );

        end


        //--------------------------------
        // Test Summary
        //--------------------------------

        $display("\n===== INSTRUCTION MEMORY TEST SUMMARY =====");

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

        $dumpfile("instruction_memory_wave.vcd");
        $dumpvars(0, instruction_memory_tb);

    end

endmodule
