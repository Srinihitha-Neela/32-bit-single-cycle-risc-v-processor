
`timescale 1ns/1ps

//========================================
// Control Transaction Class
//========================================

class control_transaction;

    rand bit [6:0] opcode;
    rand bit [2:0] funct3;
    rand bit [6:0] funct7;

    constraint opcode_distribution {

        opcode dist {
            7'b0110011 :/ 40,
            7'b0010011 :/ 30,
            [7'd0:7'd18]   :/ 10,
            [7'd20:7'd50]  :/ 10,
            [7'd52:7'd127] :/ 10
        };

    }

    constraint funct7_distribution {

        funct7 dist {
            7'b0000000 :/ 40,
            7'b0100000 :/ 30,
            [7'd1:7'd31]   :/ 15,
            [7'd33:7'd127] :/ 15
        };

    }

endclass


//========================================
// Control Unit Testbench
//========================================

module control_unit_tb;

    logic [6:0] opcode;
    logic [2:0] funct3;
    logic [6:0] funct7;

    logic [3:0] alu_sel;
    logic reg_write;

    int tests = 0;
    int errors = 0;

    control_transaction tr;


    //--------------------------------
    // Opcode Constants
    //--------------------------------

    localparam [6:0] R_TYPE = 7'b0110011,
                     I_TYPE = 7'b0010011;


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

    control_unit dut(

        .opcode(opcode),
        .funct3(funct3),
        .funct7(funct7),

        .alu_sel(alu_sel),
        .reg_write(reg_write)

    );


    //--------------------------------
    // Reference Model
    //--------------------------------

    function automatic logic [4:0] reference_control(

        input logic [6:0] op,
        input logic [2:0] f3,
        input logic [6:0] f7

    );

        logic [3:0] exp_alu;
        logic exp_write;

        exp_alu = ADD;
        exp_write = 0;

        if (op == R_TYPE) begin

            exp_write = 1;

            if (f7 == 7'b0000000) begin

                case (f3)

                    3'b000: exp_alu = ADD;
                    3'b111: exp_alu = AND;
                    3'b110: exp_alu = OR;
                    3'b100: exp_alu = XOR;
                    3'b010: exp_alu = SLT;
                    3'b001: exp_alu = SLL;
                    3'b101: exp_alu = SRL;

                    default: exp_alu = ADD;

                endcase

            end

            else if ((f7 == 7'b0100000) &&
                     (f3 == 3'b000)) begin

                exp_alu = SUB;

            end

        end

        else if (op == I_TYPE) begin

            exp_write = 1;
            exp_alu = ADD;

        end

        // Return both expected control signals
        return {exp_write, exp_alu};

    endfunction


    //--------------------------------
    // Self-checking Task
    //--------------------------------

    task automatic check_control(

        input logic [6:0] test_opcode,
        input logic [2:0] test_funct3,
        input logic [6:0] test_funct7,

        input logic [3:0] expected_alu,
        input logic expected_write

    );

        // Drive inputs
        opcode = test_opcode;
        funct3 = test_funct3;
        funct7 = test_funct7;

        #10;

        tests++;

        // Compare both control outputs
        if ((alu_sel === expected_alu) &&
            (reg_write === expected_write)) begin

            $display(
                "PASS: OPCODE=%b FUNCT3=%b FUNCT7=%b ALU_SEL=%0d REG_WRITE=%b",
                opcode, funct3, funct7,
                alu_sel, reg_write
            );

        end

        else begin

            errors++;

            $display(
                "FAIL: OPCODE=%b FUNCT3=%b FUNCT7=%b",
                opcode, funct3, funct7
            );

            $display(
                "Expected: ALU_SEL=%0d REG_WRITE=%b",
                expected_alu, expected_write
            );

            $display(
                "Actual  : ALU_SEL=%0d REG_WRITE=%b",
                alu_sel, reg_write
            );

        end

    endtask


    //--------------------------------
    // Test Sequence
    //--------------------------------

    initial begin

        logic [4:0] expected;

        tr = new();


        //--------------------------------
        // Test 1: Supported R-Type
        //--------------------------------

        $display("\n===== R-TYPE INSTRUCTIONS =====");


        // ADD
        check_control(
            R_TYPE, 3'b000, 7'b0000000,
            ADD, 1'b1
        );


        // SUB
        check_control(
            R_TYPE, 3'b000, 7'b0100000,
            SUB, 1'b1
        );


        // AND
        check_control(
            R_TYPE, 3'b111, 7'b0000000,
            AND, 1'b1
        );


        // OR
        check_control(
            R_TYPE, 3'b110, 7'b0000000,
            OR, 1'b1
        );


        // XOR
        check_control(
            R_TYPE, 3'b100, 7'b0000000,
            XOR, 1'b1
        );


        // SLT
        check_control(
            R_TYPE, 3'b010, 7'b0000000,
            SLT, 1'b1
        );


        // SLL
        check_control(
            R_TYPE, 3'b001, 7'b0000000,
            SLL, 1'b1
        );


        // SRL
        check_control(
            R_TYPE, 3'b101, 7'b0000000,
            SRL, 1'b1
        );


        //--------------------------------
        // Test 2: ADDI Instructions
        //--------------------------------

        $display("\n===== ADDI INSTRUCTIONS =====");


        // Small positive immediate
        check_control(
            I_TYPE, 3'b000, 7'b0000000,
            ADD, 1'b1
        );


        // Positive immediate upper bits
        check_control(
            I_TYPE, 3'b000, 7'b0010101,
            ADD, 1'b1
        );


        // Negative immediate upper bits
        check_control(
            I_TYPE, 3'b000, 7'b1111111,
            ADD, 1'b1
        );


        // Maximum positive immediate upper bits
        check_control(
            I_TYPE, 3'b000, 7'b0111111,
            ADD, 1'b1
        );


        // Minimum negative immediate upper bits
        check_control(
            I_TYPE, 3'b000, 7'b1000000,
            ADD, 1'b1
        );


        //--------------------------------
        // Test 3: Unsupported Opcodes
        //--------------------------------

        $display("\n===== UNSUPPORTED OPCODES =====");


        // LOAD
        check_control(
            7'b0000011, 3'b010, 7'b0000000,
            ADD, 1'b0
        );


        // STORE
        check_control(
            7'b0100011, 3'b010, 7'b0000000,
            ADD, 1'b0
        );


        // BRANCH
        check_control(
            7'b1100011, 3'b000, 7'b0000000,
            ADD, 1'b0
        );


        // JAL
        check_control(
            7'b1101111, 3'b000, 7'b0000000,
            ADD, 1'b0
        );


        // JALR
        check_control(
            7'b1100111, 3'b000, 7'b0000000,
            ADD, 1'b0
        );


        // LUI
        check_control(
            7'b0110111, 3'b000, 7'b0000000,
            ADD, 1'b0
        );


        // AUIPC
        check_control(
            7'b0010111, 3'b000, 7'b0000000,
            ADD, 1'b0
        );


        // Invalid opcode
        check_control(
            7'b1111111, 3'b111, 7'b1111111,
            ADD, 1'b0
        );


        // All-zero opcode
        check_control(
            7'b0000000, 3'b000, 7'b0000000,
            ADD, 1'b0
        );


        //--------------------------------
        // Test 4: Unsupported R-Type
        // Existing RTL behavior
        //--------------------------------

        $display("\n===== UNSUPPORTED R-TYPE FUNCTIONS =====");


        // SLTU - not implemented
        check_control(
            R_TYPE, 3'b011, 7'b0000000,
            ADD, 1'b1
        );


        // SRA - not implemented
        check_control(
            R_TYPE, 3'b101, 7'b0100000,
            ADD, 1'b1
        );


        // MUL - not implemented
        check_control(
            R_TYPE, 3'b000, 7'b0000001,
            ADD, 1'b1
        );


        // Invalid funct7
        check_control(
            R_TYPE, 3'b111, 7'b1111111,
            ADD, 1'b1
        );


        //--------------------------------
        // Test 5: Unsupported I-Type
        // Existing RTL behavior
        //--------------------------------

        $display("\n===== UNSUPPORTED I-TYPE FUNCTIONS =====");

        for (int i = 1; i < 8; i++) begin

            check_control(

                I_TYPE,
                i[2:0],
                7'b0000000,

                ADD,
                1'b1

            );

        end


        //--------------------------------
        // Test 6: Control Signal Transitions
        //--------------------------------

        $display("\n===== CONTROL SIGNAL TRANSITIONS =====");


        // SUB
        check_control(
            R_TYPE, 3'b000, 7'b0100000,
            SUB, 1'b1
        );


        // Unsupported opcode
        check_control(
            7'b1111111, 3'b111, 7'b1111111,
            ADD, 1'b0
        );


        // AND
        check_control(
            R_TYPE, 3'b111, 7'b0000000,
            AND, 1'b1
        );


        // Unsupported opcode
        check_control(
            7'b0000000, 3'b000, 7'b0000000,
            ADD, 1'b0
        );


        // SRL
        check_control(
            R_TYPE, 3'b101, 7'b0000000,
            SRL, 1'b1
        );


        // ADDI
        check_control(
            I_TYPE, 3'b000, 7'b1111111,
            ADD, 1'b1
        );


        //--------------------------------
        // Test 7: Constrained Random Tests
        //--------------------------------

        $display("\n===== RANDOM CONTROL TESTS =====");

        repeat(100) begin

            if (!tr.randomize())
                $fatal(1, "Randomization failed");

            expected = reference_control(

                tr.opcode,
                tr.funct3,
                tr.funct7

            );

            check_control(

                tr.opcode,
                tr.funct3,
                tr.funct7,

                expected[3:0],
                expected[4]

            );

        end


        //--------------------------------
        // Test Summary
        //--------------------------------

        $display("\n===== CONTROL UNIT TEST SUMMARY =====");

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

        $dumpfile("control_unit_wave.vcd");
        $dumpvars(0, control_unit_tb);

    end

endmodule
