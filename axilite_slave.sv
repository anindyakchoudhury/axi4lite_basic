// Author : Anindya Kishore Choudhury
// Email : anindyakchoudhury@gmail.com
// Date : 15 October 2025

// axilite_slave.sv
// AXI4-Lite slave module with independent write channels

//Sets time units: 1ns for delays, 1ps for precision
`timescale 1ns/1ps


module axilite_slave (
    input  logic         ACLK,
    input  logic         ARESETn, // Active-LOW reset (n = negative/inverted)
    // When 0, resets the module. When 1, normal operation.

    // Write address channel (AW)
    input  logic [31:0]  AWADDR, // Address where master wants to write
    input  logic         AWVALID, // Master: "I have a write address"
    output logic         AWREADY, // Slave: "I can accept the address"

/*
Cycle 1: Master sets AWADDR=0x1000, AWVALID=1
         Slave sees this, sets AWREADY=1
Cycle 2: Both high → handshake complete! Address captured.
         Slave can now set AWREADY=0 (busy)
*/



    // Write data channel (W)
    input  logic [31:0]  WDATA, // Data to write
    input  logic         WVALID, // Master: "I have write data"
    output logic         WREADY, // Slave: "I can accept the data"


/*
Important: AW and W channels are independent!
- Master can send WDATA before AWADDR
- Master can send AWADDR before WDATA
- Master can send both simultaneously
- Slave must accept them independently

Example:
Cycle 1: WDATA=0xCAFE, WVALID=1, WREADY=1 → Data captured
Cycle 3: AWADDR=0x1000, AWVALID=1, AWREADY=1 → Address captured
*/



    // Write response channel (B)
    output logic [1:0]   BRESP, // Response code (00=OKAY, 01=EXOKAY, 10=SLVERR, 11=DECERR)
    output logic         BVALID, // Slave: "I have a response"
    input  logic         BREADY, // Master: "I'm ready for the response"

/*

Flow:

1. Slave receives both AWADDR and WDATA
2. Slave processes the write (stores data internally)
3. Slave sets BRESP=00 (OKAY) and BVALID=1
4. Master sets BREADY=1 to accept
5. Handshake complete → write transaction done

*/

    // Read address channel (AR)
    input  logic [31:0]  ARADDR, // Address master wants to read from
    input  logic         ARVALID, // Master: "I have a read address"
    output logic         ARREADY, // Slave: "I can accept the address"

    //Same handshake as write addres but now for reads


    // Read data channel (R)
    output logic [31:0]  RDATA, // Data being returned
    output logic [1:0]   RRESP, // Response (00=OKAY)
    output logic         RVALID, // Slave: "I have read data"
    input  logic         RREADY // Master: "I'm ready for data"

/*
Flow:

1. Master sends ARADDR with ARVALID=1
2. Slave accepts with ARREADY=1
3. Slave fetches data (takes some cycles)
4. Slave sets RDATA, RRESP=00, RVALID=1
5. Master sets RREADY=1 to accept
6. Handshake complete → read transaction done

*/
);

    // Internal State Variables
    // Write side state
    logic aw_captured; // Flag: did we capture write address?
    //Set to 1 after AWADDR handshake completes

    logic w_captured; // Flag: did we capture write data?
    //Set to 1 after WDATA handshake completes

    //Slave waits for BOTH aw_captured and w_captured before sending response

    logic [31:0] awaddr_reg; // Store the captured address
    logic [31:0] wdata_reg; // Store the captured data
    integer write_delay_cnt;  // Counter for artificial delay

    // Read side state
    logic ar_captured; // Flag: did we capture read address?
    logic [31:0] araddr_reg; // Store the captured address
    integer read_delay_cnt; // Counter for 2-cycle delay

    // Response signals - always OKAY
    assign BRESP = 2'b00; //simple example, so always success
    assign RRESP = 2'b00; //simple example, so always okay

    // Main sequential logic
    always_ff @(posedge ACLK or negedge ARESETn) begin
        if (!ARESETn) begin
            // Write channel reset
            AWREADY         <= 1'b0; // Not ready for addresses
            WREADY          <= 1'b0; // Not ready for data
            BVALID          <= 1'b0; // No response available
            aw_captured     <= 1'b0; // Nothing captured
            w_captured      <= 1'b0;
            write_delay_cnt <= 0;
            awaddr_reg      <= 32'h0;
            wdata_reg       <= 32'h0;

            // Read channel reset
            ARREADY         <= 1'b0;
            RVALID          <= 1'b0;
            ar_captured     <= 1'b0;
            read_delay_cnt  <= 0;
            araddr_reg      <= 32'h0;
            RDATA           <= 32'h0;
        end else begin
            // ============================================
            // WRITE CHANNEL - Independent AW and W
            // ============================================

            // AWREADY: ready when not captured
            // Think like I can accept a new address as long as I'm not already processing one
            AWREADY <= !aw_captured;

            //aw_captured=0 → AWREADY=1 (available)
            //aw_captured=1 → AWREADY=0 (busy)

            // Capture write address
            if (AWVALID && AWREADY && !aw_captured) begin
                aw_captured <= 1'b1; // Mark as captured
                awaddr_reg  <= AWADDR; // Store the address
            end
            /*
            When does this happen?

            Master says AWVALID=1 (I have address)
            Slave says AWREADY=1 (I can take it)
            Both are high → capture it!
            */

            // WREADY: ready when not captured (independent of AW)
            WREADY <= !w_captured;

            //W channel doesn't check aw_captured. They're independent!


            // Capture write data
            if (WVALID && WREADY && !w_captured) begin
                w_captured <= 1'b1;
                wdata_reg  <= WDATA;
            end


            // Generate write response after both AW and W captured
            if (aw_captured && w_captured && !BVALID) begin
                if (write_delay_cnt < 1) begin
                    write_delay_cnt <= write_delay_cnt + 1; //Why the delay?
                    //To simulate realistic hardware that takes time to process.
                end else begin
                    BVALID <= 1'b1;
                end
            end

            /*
            Cycle 10: aw_captured=1, w_captured=1 → start counting
            Cycle 11: write_delay_cnt=1 → set BVALID=1
            Cycle 12: Master sees BVALID, sets BREADY=1 → done!
            */

            // Complete write transaction
            if (BVALID && BREADY) begin
                BVALID          <= 1'b0; // Clear response
                aw_captured     <= 1'b0; // Ready for next write
                w_captured      <= 1'b0;
                write_delay_cnt <= 0;
            end

            //When master accepts the response (BREADY=1), reset everything for the next transaction.

            // ============================================
            // READ CHANNEL
            // ============================================

            // ARREADY: ready when not captured
            ARREADY <= !ar_captured;

            // Capture read address
            if (ARVALID && ARREADY && !ar_captured) begin
                ar_captured <= 1'b1;
                araddr_reg  <= ARADDR;
            end
            //Same logic as write address

            // Generate read response after 2-cycle delay
            if (ar_captured && !RVALID) begin
                if (read_delay_cnt < 2) begin
                    read_delay_cnt <= read_delay_cnt + 1;
                end else begin
                    // Generate data from address (for verification)
                    RDATA  <= araddr_reg ^ 32'hDEADBEEF;
                    RVALID <= 1'b1;
                end
                /*
                This creates predictable test data:

                Reading from 0x0000_0010 returns 0x0000_0010 XOR 0xDEADBEEF = 0xDEADBEFF
                Makes it easy to verify in waveforms!
                */
            end

            // Complete read transaction
            if (RVALID && RREADY) begin
                RVALID         <= 1'b0;
                ar_captured    <= 1'b0;
                read_delay_cnt <= 0;
            end
        end
    end
/*

Cycle 1: Master: AWADDR=0x1000, AWVALID=1
         Slave:  AWREADY=1
         Result: aw_captured=1

Cycle 2: Master: WDATA=0xCAFE, WVALID=1
         Slave:  WREADY=1
         Result: w_captured=1

Cycle 3: Slave:  write_delay_cnt=0→1 (processing)

Cycle 4: Slave:  BVALID=1, BRESP=00
         Master: BREADY=1
         Result: Write complete! Reset flags.


Read Transaction Timeline

Cycle 1: Master: ARADDR=0x2000, ARVALID=1
         Slave:  ARREADY=1
         Result: ar_captured=1, araddr_reg=0x2000

Cycle 2: Slave:  read_delay_cnt=0→1 (fetching data)

Cycle 3: Slave:  read_delay_cnt=1→2

Cycle 4: Slave:  RDATA=0x2000^0xDEADBEEF, RVALID=1
         Master: RREADY=1
         Result: Read complete! Reset flags.
*/

endmodule