`timescale 1ns / 1ps

module tb_GPIO();
parameter DATA_WIDTH = 16 ; // data width as required by the specification
parameter ADDR_WIDTH = 3  ;


reg                     clk         ;
reg                     reset       ; // active-low reset
reg                     write_enable;
reg  [ADDR_WIDTH-1:0]   addr        ;
reg  [DATA_WIDTH-1:0]   gpio_in     ;
reg  [DATA_WIDTH*2-1:0] w_data      ;
wire [DATA_WIDTH-1:0]   gpio_out    ;
wire [DATA_WIDTH*2-1:0] r_data      ;


GPIO #(
.DATA_WIDTH(DATA_WIDTH),
.ADDR_WIDTH(ADDR_WIDTH)
)GPIO_DUT(
.clk         (clk         ),
.reset       (reset       ),
.write_enable(write_enable),
.addr        (addr        ),
.gpio_in     (gpio_in     ),
.w_data      (w_data      ),
.gpio_out    (gpio_out    ),
.r_data      (r_data      )
);

//--------------------------------------------------------------------------------------
localparam REPEAT   =  10;
localparam ADDR_IDR = 'h0; // input data register (read-only)
localparam ADDR_ODR = 'h4; // output data register (read/write)
//--------------------------------------------------------------------------------------
// Per-test counters: each test counts its own failures
integer TEST_1_counter            =0;
integer TEST_1_fail_counter       =0;
integer TEST_2_counter            =0;
integer TEST_2_fail_counter       =0;
integer TEST_3_gpio_counter       =0;
integer TEST_3_fail_gpio_counter  =0;
integer TEST_3_w_data_counter     =0;
integer TEST_3_fail_w_data_counter=0;
integer TEST_4_counter            =0;
integer TEST_4_fail_counter       =0;
integer TEST_5_rdata_fail_counter =0;  
integer TEST_5_gpio_fail_counter  =0;
//--------------------------------------------------------------------------------------
always #5 clk=~clk; // 100 MHz clock (10 ns period)
//--------------------------------------------------------------------------------------
// Prints gpio_out and lists which LEDs are on
task show_leds;
    input [DATA_WIDTH-1:0] led_val;
    integer k;
    begin
      $display("gpio_out = %b", led_val);
      for (k = 0; k < DATA_WIDTH; k = k + 1) begin
        if (led_val[k] === 1'b1)
          $display("LED%0d  yaniyor", k);
      end
    end
endtask
//--------------------------------------------------------------------------------------
// Prints gpio_in and lists which switches are on
task show_switch;
    input [DATA_WIDTH-1:0] switch_val;
    integer i;
    begin
      $display("gpio_in = %b", switch_val);
      for (i = 0; i < DATA_WIDTH; i = i + 1) begin
        if (switch_val[i] === 1'b1)
          $display("switch%0d  acik", i);
      end
    end
endtask
//--------------------------------------------------------------------------------------
// Watchdog: ends the simulation if the test scenario hangs
initial begin
    #100000;    
    $display("------ GPIO TESTBENCH WATCHDOG ALARM ------");                          
    $display("FAIL: Simulation timeout! Test scenario did not finish.");
    $finish;                              
end
//--------------------------------------------------------------------------------------

initial begin 
clk           =0;
reset         =0;
write_enable  =0;
addr          =0;
gpio_in       =0;
w_data        =0;
repeat(2)@(posedge clk)#1;
$display("--------------------------------------------------------------------");
$display("-------------------------------TEST1--------------------------------");
// TEST1: read IDR and check that r_data follows gpio_in
repeat(REPEAT)begin
reset           =1               ;
write_enable    =0               ;
gpio_in         =$random         ;
addr            =ADDR_IDR        ;
TEST_1_counter  =TEST_1_counter+1;
repeat(2)@(posedge clk)#1        ; // wait 2 clocks because the DUT has 2 flip-flops on the input path
$display("%0d.data | %s",TEST_1_counter,
(r_data==={{DATA_WIDTH{1'b0}},gpio_in}) ? "data flow is correct" : "data flow is incorrect");
show_switch(gpio_in);
$display("--------------------------------------------------------------------");
if(r_data!=={{DATA_WIDTH{1'b0}},gpio_in})begin
TEST_1_fail_counter=TEST_1_fail_counter+1;
end
end
$display("--------------------------------SONUC---------------------------------");
$display("Test1 hata sayisi=%0d",TEST_1_fail_counter);
$display("%s",(TEST_1_fail_counter===0)? "PASS" :"FAIL");
repeat(2)@(posedge clk)#1;
//---------------------------------------------------------------------------------------------


$display("--------------------------------------------------------------------");
$display("-------------------------------TEST2--------------------------------");
// TEST2: read from an invalid address; the DUT must drive r_data to 0
repeat(REPEAT)begin 
write_enable    =0               ;
gpio_in         =$random         ;
addr            ='h5             ; // invalid address
TEST_2_counter  =TEST_2_counter+1;
repeat(2)@(posedge clk)#1        ; // wait 2 clocks because the DUT has 2 flip-flops on the input path
$display("switch durumu=%b  | cekirdege giden veri=%b",gpio_in,r_data);
$display("%0d.data | %s",TEST_2_counter,
(r_data==='h0) ? "adres uyumsuzlugu olmasina ragmen veri degismedi, hata yok" :
 "adres uyumsuzlugu olmasina ragmen veri degisti, hata var");
if(r_data!=='h0)begin
TEST_2_fail_counter=TEST_2_fail_counter+1;
end
end
$display("--------------------------------SONUC---------------------------------");
$display("Test2 hata sayisi=%0d",TEST_2_fail_counter);
$display("%s",(TEST_2_fail_counter===0)? "PASS" :"FAIL");
reset         =0;
repeat(2)@(posedge clk)#1;
//---------------------------------------------------------------------------------------------



$display("--------------------------------------------------------------------");
$display("-------------------------------TEST3--------------------------------");
// TEST3: write random data to ODR and check r_data and gpio_out
repeat(REPEAT)begin
reset                     =1                      ;
write_enable              =1                      ;
w_data                    =$random                ;
addr                      =ADDR_ODR               ;
TEST_3_gpio_counter       =TEST_3_gpio_counter+1  ;
TEST_3_w_data_counter     =TEST_3_w_data_counter+1;
@(posedge clk)#1        ; 
$display("%0d.data | %s",TEST_3_w_data_counter,
(r_data==={{DATA_WIDTH{1'b0}},w_data[DATA_WIDTH-1:0]}) ? "r_data flow is correct" : "r_data flow is incorrect");
$display("%0d.data | %s",TEST_3_gpio_counter,
(gpio_out===w_data[DATA_WIDTH-1:0]) ? "gpio flow is correct" : "gpio flow is incorrect");
show_leds(gpio_out);
$display("--------------------------------------------------------------------");
if(r_data!=={{DATA_WIDTH{1'b0}},w_data[DATA_WIDTH-1:0]})begin
TEST_3_fail_w_data_counter=TEST_3_fail_w_data_counter+1;
end
if(gpio_out!==w_data[DATA_WIDTH-1:0])begin
TEST_3_fail_gpio_counter=TEST_3_fail_gpio_counter+1;
end
end
$display("--------------------------------SONUC---------------------------------");
$display("Test3 w_data hata sayisi=%0d",TEST_3_fail_w_data_counter);
$display("%s",(TEST_3_fail_w_data_counter===0)? "PASS" :"FAIL");
$display("Test3 gpio hata sayisi=%0d",TEST_3_fail_gpio_counter);
$display("%s",(TEST_3_fail_gpio_counter===0)? "PASS" :"FAIL");

@(posedge clk)#1;
//---------------------------------------------------------------------------------------------



$display("--------------------------------------------------------------------");
$display("-------------------------------TEST4--------------------------------");
// TEST4: with write_enable=0, the stored ODR value must not change
reset        = 1;
write_enable = 1;
w_data       = 16'hA5A5;
addr         = ADDR_ODR;
@(posedge clk)#1; // first write a known value to ODR

repeat(REPEAT) begin
write_enable   = 0; // writing disabled
w_data         = $random; // random data must be ignored
addr           = ADDR_ODR;
TEST_4_counter = TEST_4_counter + 1;
@(posedge clk)#1;

$display("cekirdekten gelen veri=%b | led durumu=%b", w_data[DATA_WIDTH-1:0], gpio_out);
$display("cekirdege giden veri  =%b | led durumu=%b", r_data[DATA_WIDTH-1:0], gpio_out);
$display("--------------------------------------------------------------------");
$display("%0d.data | %b", TEST_4_counter, w_data[DATA_WIDTH-1:0]);
$display("cekirdege giden veri icin %s",
    (r_data === {{DATA_WIDTH{1'b0}}, 16'hA5A5}) ? "yazma izni kapaliyken veri korundu, hata yok" :
                                                  "yazma izni kapaliyken veri bozuldu, hata var");
$display("gpio_out icin %s",
    (gpio_out === 16'hA5A5) ? "yazma izni kapaliyken veri korundu, hata yok" :
                              "yazma izni kapaliyken veri bozuldu, hata var");
$display("--------------------------------------------------------------------");

if (r_data !== {{DATA_WIDTH{1'b0}}, 16'hA5A5} || gpio_out !== 16'hA5A5) begin
    TEST_4_fail_counter = TEST_4_fail_counter + 1;
end
end
$display("--------------------------------SONUC---------------------------------");
$display("Test4 yazma izni olmadan hata sayisi=%0d", TEST_4_fail_counter);
$display("%s", (TEST_4_fail_counter === 0) ? "PASS" : "FAIL");
//--------------------------------------------------------------------------------------------





$display("--------------------------------------------------------------------");
$display("-------------TEST 5: CALISMA ANINDA RESET VE ONCELIK----------------");
// TEST5: reset in the middle of operation, reset-vs-write priority, and recovery

// STAGE 1: lock a known non-zero value into ODR
reset        = 1;
write_enable = 1;
addr         = ADDR_ODR;
w_data       = 16'hA5A5;
@(posedge clk)#1;

$display("[ASAMA 1 - Kilitleme] r_data=%h | gpio_out=%h (Beklenen: A5A5)", r_data[DATA_WIDTH-1:0], gpio_out);

// Check that the lock worked, otherwise the reset check in stage 2 proves nothing
if (r_data !== {{DATA_WIDTH{1'b0}}, 16'hA5A5} || gpio_out !== 16'hA5A5) begin
    TEST_5_rdata_fail_counter = TEST_5_rdata_fail_counter + 1;
end

// STAGE 2: reset and write at the same time; reset must win
reset        = 0;
write_enable = 1;
addr         = ADDR_ODR;
w_data       = 16'hFFFF;
@(posedge clk)#1;

$display("[ASAMA 2 - Reset+Write Cakismasi] r_data=%h | gpio_out=%h (Beklenen: 0000)", r_data[DATA_WIDTH-1:0], gpio_out);
$display("cekirdege giden veri icin %s",
    (r_data === 32'h0000_0000) ? "reset yazma istegini ezdi ve sifirladi, hata yok" :
                                  "reset onceligi calismadi veya veri sifirlanmadi, hata var");
$display("gpio_out icin %s",
    (gpio_out === 16'h0000) ? "reset yazma istegini ezdi ve pinler sifirlandi, hata yok" :
                              "reset onceligi calismadi veya pinler sifirlanmadi, hata var");

if (r_data !== 32'h0000_0000) begin
    TEST_5_rdata_fail_counter = TEST_5_rdata_fail_counter + 1;
end
if (gpio_out !== 16'h0000) begin
    TEST_5_gpio_fail_counter = TEST_5_gpio_fail_counter + 1;
end

// STAGE 3: release reset and check the module accepts new data right away
reset        = 1;
write_enable = 1;
addr         = ADDR_ODR;
w_data       = 16'h5A5A;
@(posedge clk)#1;

$display("[ASAMA 3 - Recovery] r_data=%h | gpio_out=%h (Beklenen: 5A5A)", r_data[DATA_WIDTH-1:0], gpio_out);
$display("cekirdege giden veri icin %s",
    (r_data === {{DATA_WIDTH{1'b0}}, 16'h5A5A}) ? "reset sonrasi toparlanma basarili, hata yok" :
                                                  "reset sonrasi sistem kilitli kaldi, hata var");
$display("gpio_out icin %s",
    (gpio_out === 16'h5A5A) ? "reset sonrasi toparlanma basarili, hata yok" :
                              "reset sonrasi sistem kilitli kaldi, hata var");

if (r_data !== {{DATA_WIDTH{1'b0}}, 16'h5A5A}) begin
    TEST_5_rdata_fail_counter = TEST_5_rdata_fail_counter + 1;
end
if (gpio_out !== 16'h5A5A) begin
    TEST_5_gpio_fail_counter = TEST_5_gpio_fail_counter + 1;
end

$display("--------------------------------SONUC---------------------------------");
$display("Test5 r_data hata sayisi   = %0d", TEST_5_rdata_fail_counter);
$display("%s", (TEST_5_rdata_fail_counter === 0) ? "PASS" : "FAIL");
$display("Test5 gpio_out hata sayisi = %0d", TEST_5_gpio_fail_counter);
$display("%s", (TEST_5_gpio_fail_counter === 0) ? "PASS" : "FAIL");

// Overall result: sum of all fail counters, 0 means every test passed
$display("--------------------------------------------------------------------");
if (TEST_1_fail_counter + TEST_2_fail_counter + TEST_3_fail_w_data_counter +
    TEST_3_fail_gpio_counter + TEST_4_fail_counter +
    TEST_5_rdata_fail_counter + TEST_5_gpio_fail_counter == 0)
  $display("*** ALL TESTS PASSED ***");
else
  $display("*** SOME TESTS FAILED ***");
$display("--------------------------------------------------------------------");
$finish;


end // end of the main initial block
endmodule
