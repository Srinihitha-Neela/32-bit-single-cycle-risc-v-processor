// Datapath and risc-v-processor testbench


`timescale 1ns/1ps

//========================================
// Datapath Transaction Class
//========================================

class datapath_transaction;

    rand bit [3:0] operation;

    rand bit [4:0] rs1;
    rand bit [4:0] rs2;
    rand bit [4:0] rd;

    rand int signed imm;

    constraint valid_operation {

        operation inside {[0:8]};

    }

    constraint valid_immediate {

        imm inside {[-2048:2047]};

    }

endclass


//========================================
// Datapath Testbench
//========================================

module datapath_tb;

    logic clk;
    logic rst;

    int tests = 0;
    int errors = 0;

    datapath_transaction tr;


    //--------------------------------
    // Operation Constants
    //--------------------------------

    localparam [3:0] ADD  = 4'd0,
                     SUB  = 4'd1,
                     AND  = 4'd2,
                     OR   = 4'd3,
                     XOR  = 4'd4,
                     SLT  = 4'd5,
                     SLL  = 4'd6,
                     SRL  = 4'd7,
                     ADDI = 4'd8;

    localparam [31:0] NOP = 32'h00000013;


    //--------------------------------
    // Reference Model
    //--------------------------------

    logic [31:0] expected_regs [0:31];

    logic [31:0] expected_pc;

    logic [31:0] program_mem [0:3];


    //--------------------------------
    // DUT
    //--------------------------------

    datapath dut(

        .clk(clk),
        .rst(rst)

    );


    //--------------------------------
    // Clock Generation
    //--------------------------------

    initial clk = 0;

    always #5 clk = ~clk;


    //--------------------------------
    // R-Type Instruction Encoder
    //--------------------------------

    function automatic logic [31:0] encode_r(

        input logic [3:0] operation,
        input logic [4:0] rd,
        input logic [4:0] rs1,
        input logic [4:0] rs2

    );

        logic [2:0] funct3;
        logic [6:0] funct7;

        funct3 = 3'b000;
        funct7 = 7'b0000000;

        case (operation)

            ADD: funct3 = 3'b000;

            SUB: begin

                funct3 = 3'b000;
                funct7 = 7'b0100000;

            end

            AND: funct3 = 3'b111;

            OR:  funct3 = 3'b110;

            XOR: funct3 = 3'b100;

            SLT: funct3 = 3'b010;

            SLL: funct3 = 3'b001;

            SRL: funct3 = 3'b101;

            default: funct3 = 3'b000;

        endcase

        return {

            funct7,
            rs2,
            rs1,
            funct3,
            rd,
            7'b0110011

        };

    endfunction


    //--------------------------------
    // ADDI Instruction Encoder
    //--------------------------------

    function automatic logic [31:0] encode_i(

        input logic [4:0] rd,
        input logic [4:0] rs1,
        input int signed imm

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
    // Reference Instruction Execution
    //--------------------------------

    task automatic reference_execute(

        input logic [31:0] instr

    );

        logic [6:0] opcode;
        logic [2:0] funct3;
        logic [6:0] funct7;

        logic [4:0] rd;
        logic [4:0] rs1;
        logic [4:0] rs2;

        logic [31:0] a;
        logic [31:0] b;
        logic [31:0] result;

        logic [31:0] immediate;

        logic write_enable;


        // Extract instruction fields
        opcode = instr[6:0];

        rd = instr[11:7];

        funct3 = instr[14:12];

        rs1 = instr[19:15];

        rs2 = instr[24:20];

        funct7 = instr[31:25];


        // Read reference registers
        a = expected_regs[rs1];

        b = expected_regs[rs2];


        result = 32'd0;

        write_enable = 0;


        case (opcode)

            //--------------------------------
            // R-Type Instructions
            //--------------------------------

            7'b0110011: begin

                write_enable = 1;

                case ({funct7, funct3})

                    // ADD
                    {7'b0000000, 3'b000}:
                        result = a + b;

                    // SUB
                    {7'b0100000, 3'b000}:
                        result = a - b;

                    // AND
                    {7'b0000000, 3'b111}:
                        result = a & b;

                    // OR
                    {7'b0000000, 3'b110}:
                        result = a | b;

                    // XOR
                    {7'b0000000, 3'b100}:
                        result = a ^ b;

                    // SLT
                    {7'b0000000, 3'b010}:
                        result =
                            ($signed(a) < $signed(b))
                            ? 32'd1 : 32'd0;

                    // SLL
                    {7'b0000000, 3'b001}:
                        result = a << b[4:0];

                    // SRL
                    {7'b0000000, 3'b101}:
                        result = a >> b[4:0];

                    // Existing RTL behavior
                    default:
                        result = a + b;

                endcase

            end


            //--------------------------------
            // ADDI Instruction
            //--------------------------------

            7'b0010011: begin

                immediate = {

                    {20{instr[31]}},
                    instr[31:20]

                };

                result = a + immediate;

                write_enable = 1;

            end


            //--------------------------------
            // Unsupported Opcodes
            //--------------------------------

            default: begin

                write_enable = 0;

            end

        endcase


        // Reference register writeback
        if (write_enable && rd != 5'd0) begin

            expected_regs[rd] = result;

        end


        // Reference PC update
        expected_pc = expected_pc + 32'd4;

    endtask


    //--------------------------------
    // Check Complete Processor State
    //--------------------------------

    task automatic check_state(

        input string test_name

    );

        bit failed;

        failed = 0;

        tests++;


        // Check PC
        if (dut.pc_current !== expected_pc) begin

            failed = 1;

            $display(

                "PC MISMATCH: Expected=%h Actual=%h",
                expected_pc,
                dut.pc_current

            );

        end


        // Check all 32 registers
        for (int i = 0; i < 32; i++) begin

            if (dut.rf.registers[i] !==
                expected_regs[i]) begin

                failed = 1;

                $display(

                    "REGISTER MISMATCH: x%0d Expected=%h Actual=%h",

                    i,
                    expected_regs[i],
                    dut.rf.registers[i]

                );

            end

        end


        if (failed) begin

            errors++;

            $display(

                "FAIL: %s PC=%h",
                test_name,
                dut.pc_current

            );

        end

        else begin

            $display(

                "PASS: %s PC=%h",
                test_name,
                dut.pc_current

            );

        end

    endtask


    //--------------------------------
    // Reset Processor
    //--------------------------------

    task automatic reset_processor();

        @(negedge clk);

        rst = 1;

        expected_pc = 32'd0;

        for (int i = 0; i < 32; i++) begin

            expected_regs[i] = 32'd0;

        end

        #1;

        // Asynchronous reset check
        check_state("RESET");


        // Hold reset
        repeat(2) @(negedge clk);

    endtask


    //--------------------------------
    // Load Four-Instruction Program
    //--------------------------------

    task automatic load_program(

        input logic [31:0] instr0,
        input logic [31:0] instr1,
        input logic [31:0] instr2,
        input logic [31:0] instr3

    );

        // Expected program
        program_mem[0] = instr0;
        program_mem[1] = instr1;
        program_mem[2] = instr2;
        program_mem[3] = instr3;


        // Load DUT instruction memory
        dut.imem.memory[0] = instr0;
        dut.imem.memory[1] = instr1;
        dut.imem.memory[2] = instr2;
        dut.imem.memory[3] = instr3;

    endtask


    //--------------------------------
    // Execute and Check One Instruction
    //--------------------------------

    task automatic execute_cycle();

        logic [31:0] expected_instruction;

        bit fetch_failed;


        // Determine expected fetched instruction
        if (expected_pc < 32'd16)

            expected_instruction =
                program_mem[expected_pc / 4];

        else

            expected_instruction = NOP;


        // Check instruction before execution
        #1;

        tests++;

        fetch_failed =
            (dut.instruction !== expected_instruction);


        if (fetch_failed) begin

            errors++;

            $display(

                "FAIL: FETCH PC=%h Expected=%h Actual=%h",

                expected_pc,
                expected_instruction,
                dut.instruction

            );

        end

        else begin

            $display(

                "PASS: FETCH PC=%h INSTRUCTION=%h",

                expected_pc,
                dut.instruction

            );

        end


        // Execute instruction in DUT
        @(posedge clk);


        // Execute instruction in reference model
        reference_execute(expected_instruction);


        // Wait for nonblocking assignments
        #1;


        // Compare complete processor state
        check_state("EXECUTION");

    endtask


    //--------------------------------
    // Execute Complete Program
    //--------------------------------

    task automatic run_program(

        input string test_name,
        input logic [31:0] instr0,
        input logic [31:0] instr1,
        input logic [31:0] instr2,
        input logic [31:0] instr3

    );

        $display("\n===== %s =====", test_name);


        // Reset before loading new program
        reset_processor();


        // Load instructions while reset is active
        load_program(

            instr0,
            instr1,
            instr2,
            instr3

        );


        // Release reset at negative edge
        rst = 0;


        // Execute four instructions
        repeat(4) begin

            execute_cycle();

        end


        // Verify default NOP after program ends
        execute_cycle();


        // Print final register values
        $display("Final register values:");

        for (int i = 0; i < 8; i++) begin

            $display(

                "x%0d = %h (%0d)",

                i,
                dut.rf.registers[i],
                $signed(dut.rf.registers[i])

            );

        end

    endtask


    //--------------------------------
    // Test Sequence
    //--------------------------------

    initial begin

        logic [31:0] random_instruction;

        rst = 0;

        tr = new();


        //--------------------------------
        // Test 1: Original RTL Program
        // No memory modification
        //--------------------------------

        $display("\n===== ORIGINAL PROGRAM =====");

        reset_processor();


        // Independent expected instructions
        program_mem[0] = 32'h00500093;
        program_mem[1] = 32'h00700113;
        program_mem[2] = 32'h002081B3;
        program_mem[3] = 32'h40218233;


        rst = 0;


        repeat(5) begin

            execute_cycle();

        end


        //--------------------------------
        // Test 2: ADD and SUB
        //--------------------------------

        run_program(

            "ADD AND SUB TEST",

            encode_i(5'd1, 5'd0, 10),

            encode_i(5'd2, 5'd0, 20),

            encode_r(ADD, 5'd3, 5'd1, 5'd2),

            encode_r(SUB, 5'd4, 5'd1, 5'd2)

        );


        //--------------------------------
        // Test 3: AND and OR
        //--------------------------------

        run_program(

            "AND AND OR TEST",

            encode_i(5'd1, 5'd0, 12),

            encode_i(5'd2, 5'd0, 10),

            encode_r(AND, 5'd3, 5'd1, 5'd2),

            encode_r(OR, 5'd4, 5'd1, 5'd2)

        );


        //--------------------------------
        // Test 4: XOR and SLT
        //--------------------------------

        run_program(

            "XOR AND SLT TEST",

            encode_i(5'd1, 5'd0, -5),

            encode_i(5'd2, 5'd0, 10),

            encode_r(XOR, 5'd3, 5'd1, 5'd2),

            encode_r(SLT, 5'd4, 5'd1, 5'd2)

        );


        //--------------------------------
        // Test 5: SLL and SRL
        //--------------------------------

        run_program(

            "SHIFT TEST",

            encode_i(5'd1, 5'd0, -16),

            encode_i(5'd2, 5'd0, 2),

            encode_r(SLL, 5'd3, 5'd1, 5'd2),

            encode_r(SRL, 5'd4, 5'd1, 5'd2)

        );


        //--------------------------------
        // Test 6: ADDI Boundaries
        //--------------------------------

        run_program(

            "ADDI BOUNDARY TEST",

            encode_i(5'd1, 5'd0, 2047),

            encode_i(5'd2, 5'd0, -2048),

            encode_i(5'd3, 5'd1, 1),

            encode_i(5'd4, 5'd2, -1)

        );


        //--------------------------------
        // Test 7: Data Dependencies
        //--------------------------------

        run_program(

            "DATA DEPENDENCY TEST",

            encode_i(5'd1, 5'd0, 5),

            encode_i(5'd2, 5'd1, 10),

            encode_r(ADD, 5'd3, 5'd1, 5'd2),

            encode_r(SUB, 5'd4, 5'd3, 5'd1)

        );


        //--------------------------------
        // Test 8: x0 Write Protection
        //--------------------------------

        run_program(

            "X0 PROTECTION TEST",

            encode_i(5'd0, 5'd0, 100),

            encode_i(5'd1, 5'd0, 20),

            encode_r(ADD, 5'd0, 5'd1, 5'd1),

            encode_i(5'd2, 5'd0, 5)

        );


        //--------------------------------
        // Test 9: Register Overwrite
        //--------------------------------

        run_program(

            "REGISTER OVERWRITE TEST",

            encode_i(5'd1, 5'd0, 10),

            encode_i(5'd1, 5'd1, 20),

            encode_r(ADD, 5'd1, 5'd1, 5'd1),

            encode_i(5'd1, 5'd1, -5)

        );


        //--------------------------------
        // Test 10: Arithmetic Wraparound
        //--------------------------------

        run_program(

            "ARITHMETIC WRAPAROUND TEST",

            encode_i(5'd1, 5'd0, -1),

            encode_i(5'd2, 5'd0, 1),

            encode_r(ADD, 5'd3, 5'd1, 5'd2),

            encode_r(SUB, 5'd4, 5'd0, 5'd2)

        );


        //--------------------------------
        // Test 11: Signed Overflow
        //--------------------------------

        run_program(

            "SIGNED OVERFLOW TEST",

            encode_i(5'd1, 5'd0, 1),

            encode_i(5'd2, 5'd0, 31),

            encode_r(SLL, 5'd3, 5'd1, 5'd2),

            encode_i(5'd4, 5'd3, -1)

        );


        //--------------------------------
        // Test 12: Shift Amount Boundary
        //--------------------------------

        run_program(

            "SHIFT AMOUNT BOUNDARY TEST",

            encode_i(5'd1, 5'd0, 5),

            encode_i(5'd2, 5'd0, 32),

            encode_r(SLL, 5'd3, 5'd1, 5'd2),

            encode_r(SRL, 5'd4, 5'd1, 5'd2)

        );


        //--------------------------------
        // Test 13: Unsupported Opcodes
        //--------------------------------

        run_program(

            "UNSUPPORTED OPCODE TEST",

            encode_i(5'd1, 5'd0, 25),

            32'hFFFFFFFF,

            32'h0040A083,  // Unsupported LOAD

            encode_i(5'd2, 5'd1, 5)

        );


        //--------------------------------
        // Test 14: NOP Instructions
        //--------------------------------

        run_program(

            "NOP TEST",

            encode_i(5'd1, 5'd0, 50),

            NOP,

            NOP,

            encode_i(5'd2, 5'd1, 10)

        );


        //--------------------------------
        // Test 15: Constrained Random Tests
        //--------------------------------

        $display("\n===== RANDOM PROGRAM TESTS =====");


        repeat(100) begin

            if (!tr.randomize())

                $fatal(1, "Randomization failed");


            if (tr.operation == ADDI) begin

                random_instruction = encode_i(

                    tr.rd,
                    tr.rs1,
                    tr.imm

                );

            end

            else begin

                random_instruction = encode_r(

                    tr.operation,
                    tr.rd,
                    tr.rs1,
                    tr.rs2

                );

            end


            // Initialize source registers before
            // executing the random instruction

            run_program(

                "RANDOM PROGRAM",

                encode_i(tr.rs1, 5'd0, 123),

                encode_i(tr.rs2, 5'd0, -17),

                random_instruction,

                NOP

            );

        end


        //--------------------------------
        // Test 16: Final Reset
        //--------------------------------

        $display("\n===== FINAL RESET TEST =====");

        reset_processor();


        //--------------------------------
        // Test Summary
        //--------------------------------

        $display("\n===== DATAPATH TEST SUMMARY =====");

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

        $dumpfile("datapath_wave.vcd");

        $dumpvars(0, datapath_tb);

    end

endmodule
