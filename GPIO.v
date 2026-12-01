`timescale 1ns / 1ps
// Memory-mapped GPIO peripheral: the interface between the processor core
// and the outside world (e.g. switches and LEDs).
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

always@(posedge clk or negedge reset)begin 
  if(!reset)begin
   GPIO_IDR<=0;
   GPIO_ODR<=0;
  end else begin 
    // Sample the inputs on every clock edge.
    // IDR always holds the latest sample; it does not wait for the core to read it.
    // Pin assignments are made in the XDC file, not in this module.
    GPIO_IDR<=gpio_in;
  
  if(write_enable  && (addr==ODR_ADDR))begin
       GPIO_ODR<=w_data[DATA_WIDTH-1:0]; // upper bits of w_data are ignored
  end
  
  end
end

// ODR drives the outputs directly.
assign gpio_out = GPIO_ODR;

// Combinational read; upper bits are zero, unmapped addresses return zero.
assign r_data = (addr == IDR_ADDR) ? { {DATA_WIDTH{1'b0}}, GPIO_IDR } :
                (addr == ODR_ADDR) ? { {DATA_WIDTH{1'b0}}, GPIO_ODR } :
                {(DATA_WIDTH*2){1'b0}};
endmodule
