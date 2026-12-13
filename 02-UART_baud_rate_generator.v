`timescale 1ns / 1ps

// -----------------------------------------------------------------------------
// Module : baud_rate_generator
// Purpose: Generates one-clock-cycle enable pulses for the UART TX and RX
//          modules by dividing the system clock down to the baud rate.
//          - tx_enable : one pulse per bit period (CLK_FREQ / BAUD_RATE)
//          - rx_enable : one pulse per 1/16 bit period (16x oversampling)
// Reset  : Asynchronous, active-low (resetn)
// -----------------------------------------------------------------------------
module baud_rate_generator #(
    parameter CLK_FREQ  = 100_000_000,                 // System clock frequency in Hz (100 MHz)
    parameter BAUD_RATE = 9600,                        // UART baud rate in bits per second
    parameter TX_LIMIT  = (CLK_FREQ / BAUD_RATE),      // Clock cycles per bit (10416 -> needs 14 bits)
    parameter RX_LIMIT  = (CLK_FREQ / (BAUD_RATE*16))  // Clock cycles per 1/16 bit (651 -> needs 10 bits), 16x oversampling
)(
    input  wire clk,        // System clock
    input  wire resetn,     // Asynchronous active-low reset
    output wire tx_enable,  // 1-cycle pulse: TX sends the next bit
    output wire rx_enable   // 1-cycle pulse: RX samples the line
);

    // Free-running counters
    reg [13:0] tx_counter;  // Counts 0 .. TX_LIMIT
    reg [9:0]  rx_counter;  // Counts 0 .. RX_LIMIT

    always @(posedge clk or negedge resetn) begin
        if (!resetn) begin
            // Reset both counters to a known state
            tx_counter <= 0;
            rx_counter <= 0;
        end else begin

            // TX counter: count up, wrap to 0 when the limit is reached
            if (tx_counter == TX_LIMIT) begin
                tx_counter <= 0;
            end else begin
                tx_counter <= tx_counter + 1;
            end

            // RX counter: count up, wrap to 0 when the limit is reached
            if (rx_counter == RX_LIMIT) begin
                rx_counter <= 0;
            end else begin
                rx_counter <= rx_counter + 1;
            end

        end
    end

    // Enable pulses are generated at the counters' final value (not 0),
    // so the outputs stay low while the design is held in reset.
    assign tx_enable = (tx_counter == TX_LIMIT);
    assign rx_enable = (rx_counter == RX_LIMIT);

endmodule
