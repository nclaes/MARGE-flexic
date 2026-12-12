`timescale 1ns / 1ps
module tm_tb();

  parameter DATAPOINTS = 128; 

  reg clk;
  reg rst;
  reg start;
 
  wire finish;
  wire last_out;
  //wire run_counter;
  wire result;
  wire adder_en;

   reg [7:0] data_in [0:7167];
   reg [7:0] din;
   integer b_counter; 
   integer datapoint_counter;
   
// Clock generation: 200 kHz = 5000 ns period
initial begin :gen_clk
    #0 clk =0;
    forever begin   #2500 clk = ~clk;
    end
end
    
initial begin :gen_reset
    #0 rst =1;
    #0 start =1'b0; 
    #20000 rst = 0;  // Release reset after   
end
  
initial begin :ini_mem
    $readmemb("8bits7168.mem", data_in);
end   

int dp_index;
int errors;   
bit golden [0:DATAPOINTS-1];
initial begin : load_golden
  $readmemb("predictions128.txt", golden);
end

wrap_tm #(
	)
	dut(
    .clk(clk),
    .rst(rst),
    .start(start),
    .din (din), 
    .finish(finish),
    .last_out(last_out),
    .HCB_done(HCB_done),
    .adder_en(adder_en),
    .result (result)   
    );

initial begin :gen_start  
      
      @(negedge rst);
        
      for (datapoint_counter = 0; datapoint_counter < DATAPOINTS; datapoint_counter++) begin
            @(negedge clk);
            start = 1'b1;
            
            @(negedge finish); 
            repeat (2) @(negedge clk);           

            for (b_counter = 0; b_counter < 56; b_counter++) begin
              din = data_in[datapoint_counter*56 + b_counter];
              @(negedge clk);
            end
   
           @(negedge adder_en); 
            
            @(negedge clk); 
            start = 1'b0;
 
            repeat (10) @(posedge clk);
      end
end  
    
always @(negedge last_out) begin
  if (!rst) begin
    $display ("Time=%0t | result=%0b", $time, result);
    assert (result === golden[dp_index]) else begin 
      errors = errors + 1;
      $error("DP %0d: DUT result=%0b, golden=%0b @%0t",
                  dp_index, result, golden[dp_index], $time);
    end
    
    assert (b_counter == 56)
      else $error("DP %0d: expected 56 8-bit inputs, saw %0d @%0t",
                  dp_index, b_counter, $time);

    dp_index     <= dp_index + 1;
  end
end
  
initial begin : gen_vcd
  $display("Simulation started");
  $dumpfile("dut.vcd");
  $dumpvars(0, tm_tb);
  $dumpvars(0, tm_tb.dut);
end

initial begin : summary

  wait (dp_index == DATAPOINTS);
  if (errors == 0) $display("SELF-CHECK PASS: %0d datapoints matched.", DATAPOINTS);
  else             $fatal(1, "SELF-CHECK FAIL: %0d mismatches.", errors);
  
  #1ns;               // small delay to flush prints
  $finish;
end

endmodule


