`timescale 1ns / 1ps

// =============================================================================
// Testbench   : tb_baud_rate_generator
// Description : Self-checking testbench verifying TX and RX baud rate tick
//               periods, terminal counter accuracy, and single-cycle pulse
//               widths with a built-in watchdog timeout.
// =============================================================================

module tb_baud_rate_generator();

    // Testbench Parameters
    parameter CLK_FREQ  = 100_000_000                  ;
    parameter BAUD_RATE = 9600                         ;
    parameter TX_LIMIT  = (CLK_FREQ / BAUD_RATE) - 1   ;
    parameter RX_LIMIT  = (CLK_FREQ / (BAUD_RATE*16))-1;

    // DUT Interface Signals
    reg  clk      ;
    reg  resetn   ;
    wire tx_enable;
    wire rx_enable;

    // Instantiate Device Under Test (DUT)
    baud_rate_generator #(
        .CLK_FREQ (CLK_FREQ ),
        .BAUD_RATE(BAUD_RATE),
        .TX_LIMIT (TX_LIMIT ),
        .RX_LIMIT (RX_LIMIT )
    ) baud_rate_generator_DUT (
        .clk      (clk      ),
        .resetn   (resetn   ),
        .tx_enable(tx_enable),
        .rx_enable(rx_enable)
    );

    // 100 MHz Clock Generation (10 ns period)
    always #5 clk = ~clk;

    // -------------------------------------------------------------------------
    // Watchdog Timer: Prevents infinite simulation hang
    // -------------------------------------------------------------------------
    initial begin
        #20_000_000;
        $display("------ UART BAUD GENERATOR TB WATCHDOG ALARM ------");
        $display("FAIL: Simulation timeout! Test scenario did not finish.");
        $finish;
    end

    // Reference counters and status flags for self-checking
    reg [13:0] tx_counter_ref;
    reg [9 :0] rx_counter_ref;
    reg        tick_flag     ;

    // -------------------------------------------------------------------------
    // Main Verification Stimulus & Self-Checking Routine
    // -------------------------------------------------------------------------
    initial begin
        // Initialize signals
        clk            = 0;
        resetn         = 0;
        tx_counter_ref = 0;
        rx_counter_ref = 0;
        tick_flag      = 0;
        @(posedge clk) #1;

        // =====================================================================
        // TEST 1: Verify TX Counter Period & Single-Cycle Pulse Width
        // =====================================================================
        $display("-----------------------------------------");
        $display("--------------- TEST 1: TX Counter ----------------");
        resetn = 1;
        repeat (3 * TX_LIMIT) begin
            tx_counter_ref = tx_counter_ref + 1;
            @(posedge clk) #1;
            if (tx_enable === 1) begin
                $display("Expected counter value = %0d", TX_LIMIT);
                $display("Measured counter value = %0d -> %s", tx_counter_ref, (tx_counter_ref === TX_LIMIT) ? "PASS" : "FAIL");
                $display("%s", (tx_counter_ref === TX_LIMIT) ? "Internal TX counter is accurate" : "Internal TX counter mismatch");
                tick_flag = 1;
                @(posedge clk) #1;
                tx_counter_ref = 0;
                $display("%s", (tick_flag && tx_enable === 0) ? "Pulse width is 1 clock cycle -> PASS" : "Pulse width exceeded 1 clock cycle -> FAIL");
                tick_flag = 0;
            end
        end
        @(posedge clk) #1;

        // =====================================================================
        // TEST 2: Verify TX Enable Assertion at Exact Terminal Count
        // =====================================================================
        resetn         = 0;
        tx_counter_ref = 0;
        rx_counter_ref = 0;
        tick_flag      = 0;
        @(posedge clk) #1;
        $display("-----------------------------------------");
        $display("--------------- TEST 2: TX Enable -----------------");
        resetn = 1;
        repeat (TX_LIMIT) begin
            tx_counter_ref = tx_counter_ref + 1;
            @(posedge clk) #1;
            if (tx_counter_ref === TX_LIMIT) begin
                $display("Expected counter value = %0d", TX_LIMIT);
                $display("Measured counter value = %0d -> tx_enable = %b (%s)", tx_counter_ref, tx_enable, (tx_enable === 1) ? "PASS" : "FAIL");
                if (tx_enable === 1)
                    tick_flag = 1;
            end
        end
        @(posedge clk) #1;
        $display("%s", (tick_flag && tx_enable === 0) ? "Pulse width is 1 clock cycle -> PASS" : "Pulse width exceeded 1 clock cycle -> FAIL");

        // =====================================================================
        // TEST 3: Verify RX (16x) Counter Period & Single-Cycle Pulse Width
        // =====================================================================
        resetn         = 0;
        tx_counter_ref = 0;
        rx_counter_ref = 0;
        tick_flag      = 0;
        @(posedge clk) #1;
        $display("-----------------------------------------");
        $display("--------------- TEST 3: RX Counter ----------------");
        resetn = 1;
        repeat (3 * RX_LIMIT) begin
            rx_counter_ref = rx_counter_ref + 1;
            @(posedge clk) #1;
            if (rx_enable === 1) begin
                $display("Expected counter value = %0d", RX_LIMIT);
                $display("Measured counter value = %0d -> %s", rx_counter_ref, (rx_counter_ref === RX_LIMIT) ? "PASS" : "FAIL");
                $display("%s", (rx_counter_ref === RX_LIMIT) ? "Internal RX counter is accurate" : "Internal RX counter mismatch");
                tick_flag = 1;
                @(posedge clk) #1;
                rx_counter_ref = 0;
                $display("%s", (tick_flag && rx_enable === 0) ? "Pulse width is 1 clock cycle -> PASS" : "Pulse width exceeded 1 clock cycle -> FAIL");
                tick_flag = 0;
            end
        end
        @(posedge clk) #1;

        // =====================================================================
        // TEST 4: Verify RX (16x) Enable Assertion at Exact Terminal Count
        // =====================================================================
        resetn         = 0;
        tx_counter_ref = 0;
        rx_counter_ref = 0;
        tick_flag      = 0;
        @(posedge clk) #1;
        $display("-----------------------------------------");
        $display("--------------- TEST 4: RX Enable -----------------");
        resetn = 1;
        repeat (RX_LIMIT) begin
            rx_counter_ref = rx_counter_ref + 1;
            @(posedge clk) #1;
            if (rx_counter_ref === RX_LIMIT) begin
                $display("Expected counter value = %0d", RX_LIMIT);
                $display("Measured counter value = %0d -> rx_enable = %b (%s)", rx_counter_ref, rx_enable, (rx_enable === 1) ? "PASS" : "FAIL");
                if (rx_enable === 1)
                    tick_flag = 1;
            end
        end
        @(posedge clk) #1;
        $display("%s", (tick_flag && rx_enable === 0) ? "Pulse width is 1 clock cycle -> PASS" : "Pulse width exceeded 1 clock cycle -> FAIL");
        tick_flag = 0;

        // End simulation
        $display("-----------------------------------------");
        $display("All UART Baud Rate Generator tests completed.");
        $finish;
    end

endmodule
