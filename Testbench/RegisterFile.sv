
`timescale 1ns/1ps

//========================================
// Register Transaction Class
//========================================

class reg_transaction;

    rand bit [4:0] rd;
    rand bit [31:0] write_data;

    rand bit [4:0] rs1;
    rand bit [4:0] rs2;

    rand bit reg_write;

endclass


//========================================
// Register File Testbench
//========================================

module reg_file_tb;

    logic clk;
    logic rst;

    logic [4:0] rs1;
    logic [4:0] rs2;

    logic [4:0] rd;
    logic [31:0] write_data;
    logic reg_write;

    logic [31:0] read_data1;
    logic [31:0] read_data2;

    int tests = 0;
    int errors = 0;

    reg_transaction tr;


    //--------------------------------
    // Reference Register Array
    //--------------------------------

    logic [31:0] expected_regs [0:31];


    //--------------------------------
    // DUT
    //--------------------------------

    reg_file dut(

        .clk(clk),
        .rst(rst),

        .rs1(rs1),
        .rs2(rs2),

        .rd(rd),
        .write_data(write_data),
        .reg_write(reg_write),

        .read_data1(read_data1),
        .read_data2(read_data2)

    );


    //--------------------------------
    // Clock Generation
    //--------------------------------

    initial clk = 0;

    always #5 clk = ~clk;


    //--------------------------------
    // Reset Task
    //--------------------------------

    task automatic reset_registers();

        @(negedge clk);

        rst = 1;
        reg_write = 0;

        // Reset reference model
        for (int i = 0; i < 32; i++) begin

            expected_regs[i] = 32'd0;

        end

        // Check asynchronous reset before next posedge
        #1;

        check_read(rs1, rs2);

        repeat(2) @(negedge clk);

        rst = 0;

        $display("Reset completed");

    endtask


    //--------------------------------
    // Write Task
    //--------------------------------

    task automatic write_register(

        input logic [4:0] addr,
        input logic [31:0] data,
        input logic enable

    );

        // Drive inputs at negative edge
        @(negedge clk);

        rd = addr;
        write_data = data;
        reg_write = enable;

        // DUT samples inputs at positive edge
        @(posedge clk);

        // Update reference model
        if (enable && addr != 5'd0) begin

            expected_regs[addr] = data;

        end

        #1;

        reg_write = 0;

        $display(
            "WRITE: rd=x%0d data=%h enable=%b",
            addr, data, enable
        );

    endtask


    //--------------------------------
    // Self-checking Read Task
    //--------------------------------

    task automatic check_read(

        input logic [4:0] addr1,
        input logic [4:0] addr2

    );

        rs1 = addr1;
        rs2 = addr2;

        #1;

        tests++;

        if ((read_data1 === expected_regs[addr1]) &&
            (read_data2 === expected_regs[addr2])) begin

            $display(
                "PASS: x%0d=%h | x%0d=%h",
                addr1, read_data1,
                addr2, read_data2
            );

        end

        else begin

            errors++;

            $display(
                "FAIL: rs1=x%0d rs2=x%0d",
                addr1, addr2
            );

            $display(
                "Expected: DATA1=%h DATA2=%h",
                expected_regs[addr1],
                expected_regs[addr2]
            );

            $display(
                "Actual  : DATA1=%h DATA2=%h",
                read_data1,
                read_data2
            );

        end

    endtask


    //--------------------------------
    // Check All Registers
    //--------------------------------

    task automatic check_all_registers();

        for (int i = 0; i < 32; i++) begin

            check_read(i[4:0], i[4:0]);

        end

    endtask


    //--------------------------------
    // Test Sequence
    //--------------------------------

    initial begin

        rst = 0;

        rs1 = 0;
        rs2 = 0;

        rd = 0;
        write_data = 0;
        reg_write = 0;

        tr = new();


        //--------------------------------
        // Test 1: Reset Verification
        //--------------------------------

        $display("\n===== RESET TEST =====");

        reset_registers();

        check_all_registers();


        //--------------------------------
        // Test 2: Basic Write and Read
        //--------------------------------

        $display("\n===== BASIC WRITE/READ =====");

        write_register(5'd1, 32'd100, 1'b1);

        write_register(5'd2, 32'd200, 1'b1);

        check_read(5'd1, 5'd2);


        //--------------------------------
        // Test 3: Overwrite Register
        //--------------------------------

        $display("\n===== OVERWRITE TEST =====");

        write_register(5'd1, 32'd500, 1'b1);

        check_read(5'd1, 5'd2);


        //--------------------------------
        // Test 4: Write Enable Disabled
        //--------------------------------

        $display("\n===== WRITE DISABLE TEST =====");

        write_register(5'd1, 32'd999, 1'b0);

        check_read(5'd1, 5'd2);


        //--------------------------------
        // Test 5: x0 Protection
        //--------------------------------

        $display("\n===== X0 PROTECTION TEST =====");

        write_register(5'd0, 32'hFFFFFFFF, 1'b1);

        check_read(5'd0, 5'd0);


        //--------------------------------
        // Test 6: Same Register Read
        //--------------------------------

        $display("\n===== SAME REGISTER READ =====");

        check_read(5'd1, 5'd1);


        //--------------------------------
        // Test 7: Boundary Register
        //--------------------------------

        $display("\n===== BOUNDARY REGISTER =====");

        write_register(5'd31, 32'hFFFFFFFF, 1'b1);

        check_read(5'd31, 5'd0);


        //--------------------------------
        // Test 8: Data Boundary Values
        //--------------------------------

        $display("\n===== DATA BOUNDARY TEST =====");

        write_register(5'd3, 32'h00000000, 1'b1);

        write_register(5'd4, 32'h80000000, 1'b1);

        check_read(5'd3, 5'd4);

        write_register(5'd5, 32'hAAAAAAAA, 1'b1);

        write_register(5'd6, 32'h55555555, 1'b1);

        check_read(5'd5, 5'd6);


        //--------------------------------
        // Test 9: All Writable Registers
        //--------------------------------

        $display("\n===== ALL REGISTER TEST =====");

        for (int i = 1; i < 32; i++) begin

            write_register(i[4:0], i * 10, 1'b1);

            check_read(i[4:0], 5'd0);

        end


        //--------------------------------
        // Test 10: Random Transactions
        //--------------------------------

        $display("\n===== RANDOM TESTS =====");

        repeat(100) begin

            if (!tr.randomize())
                $fatal(1, "Randomization failed");

            write_register(

                tr.rd,
                tr.write_data,
                tr.reg_write

            );

            // Verify destination register
            check_read(tr.rd, tr.rs1);

            // Verify random read addresses
            check_read(tr.rs1, tr.rs2);

        end


        //--------------------------------
        // Test 11: Final Register Check
        //--------------------------------

        $display("\n===== FINAL REGISTER CHECK =====");

        check_all_registers();


        //--------------------------------
        // Test 12: Reset After Writes
        //--------------------------------

        $display("\n===== RESET AFTER WRITES =====");

        reset_registers();

        check_all_registers();


        //--------------------------------
        // Test Summary
        //--------------------------------

        $display("\n===== REGISTER FILE TEST SUMMARY =====");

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

        $dumpfile("reg_file_wave.vcd");
        $dumpvars(0, reg_file_tb);

    end

endmodule
