`timescale 1ns / 1ps
// Memory-mapped GPIO peripheral: the interface between the processor core
// and the outside world (e.g. switches and LEDs).
// The core is the one that reads and writes. The GPIO does not process data
// or make decisions. There is no interrupt, so the core only sees a change
// by reading (polling).
//
// Register map:
//   0x00  GPIO_IDR  input data register   (read-only)
//   0x04  GPIO_ODR  output data register  (read/write)

module GPIO #(
parameter DATA_WIDTH= 16,
parameter ADDR_WIDTH=  3
)(

input  wire                    clk          ,
input  wire                    reset        , // asynchronous, active-low
input  wire                    write_enable , // write request; only ODR is writable
input  wire [ADDR_WIDTH-1:0]   addr         , // register offset: 0x00 or 0x04
input  wire [DATA_WIDTH*2-1:0] w_data       , // write data: core -> GPIO
input  wire [DATA_WIDTH-1:0]   gpio_in      , // external inputs (e.g. switches)
output wire [DATA_WIDTH-1:0]   gpio_out     , // external outputs (e.g. LEDs)
output wire [DATA_WIDTH*2-1:0] r_data         // read data: GPIO -> core

);

localparam  ODR_ADDR = 'h4;
localparam  IDR_ADDR = 'h0;

reg [DATA_WIDTH-1:0]  GPIO_IDR;
reg [DATA_WIDTH-1:0]  GPIO_ODR;
// First stage of the 2-FF synchronizer for the asynchronous gpio_in.
// GPIO_IDR acts as the second stage.
reg [DATA_WIDTH-1:0]  sync_ff1;

always@(posedge clk or negedge reset)begin 
  if(!reset)begin
   GPIO_IDR<=0;
   GPIO_ODR<=0;
   sync_ff1<=0;
  end else begin 
    // Input path: gpio_in -> sync_ff1 -> GPIO_IDR.
    // IDR is refreshed on every clock edge (it does not wait for the core to
    // read it) and lags gpio_in by two clock edges.
    // Pin assignments (gpio_in[0] -> SW0, ...) are made in the XDC file.
    sync_ff1<=gpio_in;
    GPIO_IDR<=sync_ff1;
  
    // Output path: ODR is written only when write_enable is high and the
    // address selects ODR.
    if(write_enable  && (addr==ODR_ADDR))begin
       GPIO_ODR<=w_data[DATA_WIDTH-1:0]; // upper bits of w_data are ignored
    end
  
  end
end

// ODR drives the outputs directly.
assign gpio_out = GPIO_ODR;

// Combinational read: the upper half is zero, and any unmapped address
// returns zero.
assign r_data = (addr == IDR_ADDR) ? { {DATA_WIDTH{1'b0}}, GPIO_IDR } :
                (addr == ODR_ADDR) ? { {DATA_WIDTH{1'b0}}, GPIO_ODR } :
                {(DATA_WIDTH*2){1'b0}};
endmodule
