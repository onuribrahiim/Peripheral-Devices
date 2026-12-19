`timescale 1ns / 1ps

// =============================================================================
// Module: UART_TX
// Description:
//   Parameterizable UART Transmitter (8N1 format by default).
//   Transmits serial data LSB-first with 1 start bit (0) and 1 stop bit (1).
//
// Frame Structure:
//   Idle: 1 1 1 | Start: 0 | Data: d0 d1 d2 d3 d4 d5 d6 d7 (LSB first) | Stop: 1 | Idle: 1 1 ...
// =============================================================================

module UART_TX #(
    parameter DATA_WIDTH = 8
)(
    input  wire                  clk,          // System clock
    input  wire                  resetn,       // Active-low asynchronous reset
    input  wire                  write_enable, // Start transmission strobe
    input  wire                  br_enable,    // Baud rate tick enable
    input  wire [DATA_WIDTH-1:0] data_in,      // Parallel data input
    output wire                  busy_signal,  // High while transmission is active
    output wire                  tx            // Serial transmit line
);

    // Internal registers
    reg [DATA_WIDTH-1:0]       r_data_in; // Latched input data
    reg                        r_tx;      // Registered TX output
    reg [$clog2(DATA_WIDTH):0] counter;   // Bit counter for DATA state
    reg [1:0]                  state;     // Current FSM state

    // FSM State Encoding
    localparam IDLE  = 2'b00;
    localparam START = 2'b01;
    localparam DATA  = 2'b10;
    localparam STOP  = 2'b11;

    always @(posedge clk or negedge resetn) begin
        if (!resetn) begin
            r_data_in <= {DATA_WIDTH{1'b0}};
            r_tx      <= 1'b1; // TX line must stay high when idle
            counter   <= {($clog2(DATA_WIDTH)+1){1'b0}};
            state     <= IDLE;
        end else begin
            case (state)
                // IDLE: Line remains high (1). Wait for write_enable to latch data.
                IDLE: begin
                    if (write_enable) begin
                        r_data_in <= data_in;
                        state     <= START;
                    end
                end

                // START: Line pulls low (0) on the next baud tick to signal frame start.
                START: begin
                    if (br_enable) begin
                        r_tx  <= 1'b0;
                        state <= DATA;
                    end
                end

                // DATA: Shift out latched data bits LSB-first on each baud tick.
                DATA: begin
                    if (br_enable) begin
                        r_tx <= r_data_in[counter]; // Outputs d0, d1, ..., d7
                        if (counter == DATA_WIDTH - 1) begin
                            counter <= {($clog2(DATA_WIDTH)+1){1'b0}};
                            state   <= STOP;
                        end else begin
                            counter <= counter + 1'b1;
                        end
                    end
                end

                // STOP: Drive line high (1) after all data bits are sent.
                STOP: begin
                    if (br_enable) begin
                        r_tx  <= 1'b1;
                        state <= IDLE;
                    end
                end

                // Safety fallback: return to IDLE and keep line high
                default: begin
                    r_tx  <= 1'b1;
                    state <= IDLE;
                end
            endcase
        end
    end

    // Output assignments
    assign tx = r_tx;

    // busy_signal is high whenever the FSM is not in IDLE (START, DATA, or STOP).
    // Design Note: By choice, busy deasserts on the exact clock edge where the
    // stop bit is driven onto the TX line (STOP -> IDLE transition). Thus, when
    // busy goes low, the stop bit has just begun rather than finished a full baud
    // period. A back-to-back write_enable will still preserve the full stop bit
    // duration because the START state waits for the next br_enable tick.
    assign busy_signal = (state != IDLE);

endmodule
