`timescale 1ns/100ps

module wrap_tm (
    input  logic         clk,
    input  logic         rst,
    input  logic         start,
    input  logic [7:0]   din,   

    output logic          finish,
    output logic         last_out,
    output logic          HCB_done,
    output logic          adder_en,
    output logic   result); 
		
/////////////////////////////////////////////////////////////////////////////////////////

  tm_infer main_core(
			      // Inputs
			      .rst		(rst),
			      .clk		(clk),
			      .start		(start),
			      .din		(din),
			      // Outputs
				  .finish  	(finish),
				  .last_out	(last_out),
				  .HCB_done	(HCB_done),
				  .adder_en	(adder_en),
			      .result  	(result)
);

endmodule
