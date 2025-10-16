// axilite_slave_tb.sv
// Testbench for AXI4-Lite slave module

`timescale 1ns/1ps

module axilite_slave_tb;
    
    // Clock and reset
    logic clk;
    logic rst_n;

    // AXI4-Lite Write Address Channel
    logic [31:0] AWADDR;
    logic        AWVALID;
    logic        AWREADY;

    // AXI4-Lite Write Data Channel
    logic [31:0] WDATA;
    logic        WVALID;
    logic        WREADY;

    // AXI4-Lite Write Response Channel
    logic [1:0]  BRESP;
    logic        BVALID;
    logic        BREADY;

    // AXI4-Lite Read Address Channel
    logic [31:0] ARADDR;
    logic        ARVALID;
    logic        ARREADY;

    // AXI4-Lite Read Data Channel
    logic [31:0] RDATA;
    logic [1:0]  RRESP;
    logic        RVALID;
    logic        RREADY;

    // Instantiate DUT
    axilite_slave dut (
        .ACLK(clk),
        .ARESETn(rst_n),
        .AWADDR(AWADDR),
        .AWVALID(AWVALID),
        .AWREADY(AWREADY),
        .WDATA(WDATA),
        .WVALID(WVALID),
        .WREADY(WREADY),
        .BRESP(BRESP),
        .BVALID(BVALID),
        .BREADY(BREADY),
        .ARADDR(ARADDR),
        .ARVALID(ARVALID),
        .ARREADY(ARREADY),
        .RDATA(RDATA),
        .RRESP(RRESP),
        .RVALID(RVALID),
        .RREADY(RREADY)
    );

    // Clock generation: 10ns period (100 MHz)
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    // Test stimulus
    initial begin
        // Initialize signals
        rst_n   = 0;
        AWADDR  = 32'h0;
        AWVALID = 0;
        WDATA   = 32'h0;
        WVALID  = 0;
        BREADY  = 0;
        ARADDR  = 32'h0;
        ARVALID = 0;
        RREADY  = 0;

        // Apply reset
        #25;
        rst_n = 1;
        #20;

        $display("========================================");
        $display("Starting AXI4-Lite Testbench");
        $display("========================================");

        // ==========================================
        // Test 1: Simple Read Transaction
        // ==========================================
        $display("\n[%0t] Test 1: Simple Read from 0x0000_0010", $time);
        @(posedge clk);
        ARADDR  <= 32'h0000_0010;
        ARVALID <= 1'b1;
        @(posedge clk);
        while (!ARREADY) @(posedge clk);
        ARVALID <= 1'b0;

        // Wait for read data
        wait (RVALID == 1);
        @(posedge clk);
        RREADY <= 1'b1;
        $display("[%0t] Read Data: 0x%08h (Expected: 0x%08h)", $time, RDATA, 32'h0000_0010 ^ 32'hDEADBEEF);
        @(posedge clk);
        RREADY <= 1'b0;

        repeat (3) @(posedge clk);

        // ==========================================
        // Test 2: Another Read Transaction
        // ==========================================
        $display("\n[%0t] Test 2: Read from 0x0000_0020", $time);
        @(posedge clk);
        ARADDR  <= 32'h0000_0020;
        ARVALID <= 1'b1;
        @(posedge clk);
        ARVALID <= 1'b0;

        wait (RVALID == 1);
        @(posedge clk);
        RREADY <= 1'b1;
        $display("[%0t] Read Data: 0x%08h (Expected: 0x%08h)", $time, RDATA, 32'h0000_0020 ^ 32'hDEADBEEF);
        @(posedge clk);
        RREADY <= 1'b0;

        repeat (3) @(posedge clk);

        // ==========================================
        // Test 3: Read with delayed RREADY
        // ==========================================
        $display("\n[%0t] Test 3: Read with delayed RREADY from 0x0000_00A0", $time);
        @(posedge clk);
        ARADDR  <= 32'h0000_00A0;
        ARVALID <= 1'b1;
        @(posedge clk);
        ARVALID <= 1'b0;

        // Wait for RVALID but delay RREADY assertion
        wait (RVALID == 1);
        $display("[%0t] RVALID asserted, delaying RREADY...", $time);
        repeat (3) @(posedge clk);
        RREADY <= 1'b1;
        $display("[%0t] RREADY asserted, Read Data: 0x%08h", $time, RDATA);
        @(posedge clk);
        RREADY <= 1'b0;

        repeat (3) @(posedge clk);

        // ==========================================
        // Test 4: Simple Write Transaction
        // ==========================================
        $display("\n[%0t] Test 4: Write to 0x1000_0004 with data 0xCAFEBABE", $time);
        @(posedge clk);
        AWADDR  <= 32'h1000_0004;
        AWVALID <= 1'b1;
        @(posedge clk);
        AWVALID <= 1'b0;

        @(posedge clk);
        WDATA  <= 32'hCAFEBABE;
        WVALID <= 1'b1;
        @(posedge clk);
        WVALID <= 1'b0;

        // Wait for write response
        wait (BVALID == 1);
        @(posedge clk);
        BREADY <= 1'b1;
        $display("[%0t] Write Response received (BRESP: %0d)", $time, BRESP);
        @(posedge clk);
        BREADY <= 1'b0;

        repeat (3) @(posedge clk);

        // ==========================================
        // Test 5: Write with data before address
        // ==========================================
        $display("\n[%0t] Test 5: Write with WDATA before AWADDR (independence test)", $time);
        @(posedge clk);
        WDATA  <= 32'h12345678;
        WVALID <= 1'b1;
        @(posedge clk);
        WVALID <= 1'b0;

        repeat (2) @(posedge clk);
        
        AWADDR  <= 32'h2000_0008;
        AWVALID <= 1'b1;
        @(posedge clk);
        AWVALID <= 1'b0;

        wait (BVALID == 1);
        @(posedge clk);
        BREADY <= 1'b1;
        $display("[%0t] Write Response received (BRESP: %0d)", $time, BRESP);
        @(posedge clk);
        BREADY <= 1'b0;

        repeat (3) @(posedge clk);

        // ==========================================
        // Test 6: Back-to-back reads
        // ==========================================
        $display("\n[%0t] Test 6: Back-to-back reads", $time);
        @(posedge clk);
        ARADDR  <= 32'h0000_0100;
        ARVALID <= 1'b1;
        RREADY  <= 1'b1;
        @(posedge clk);
        ARVALID <= 1'b0;

        wait (RVALID == 1);
        $display("[%0t] First read data: 0x%08h", $time, RDATA);
        @(posedge clk);

        // Immediately start second read
        ARADDR  <= 32'h0000_0200;
        ARVALID <= 1'b1;
        @(posedge clk);
        ARVALID <= 1'b0;

        wait (RVALID == 1);
        $display("[%0t] Second read data: 0x%08h", $time, RDATA);
        @(posedge clk);
        RREADY <= 1'b0;

        // Finish simulation
        repeat (10) @(posedge clk);
        $display("\n========================================");
        $display("Testbench completed successfully!");
        $display("========================================");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #10000;
        $display("ERROR: Simulation timeout!");
        $finish;
    end

endmodule