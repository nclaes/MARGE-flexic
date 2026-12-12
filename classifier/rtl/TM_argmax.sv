`timescale 1ns / 1ps                                                                 
 
module compare #(
    parameter WEIGHT_LENGTH =8,
    parameter integer INDEX_LENGTH =1
)
(a, a_i, b, b_i, c, c_i);

	input logic  signed [WEIGHT_LENGTH - 1:0] a;
	input logic  signed [WEIGHT_LENGTH - 1:0] b;
	input logic [INDEX_LENGTH - 1:0] a_i;
	input logic [INDEX_LENGTH - 1:0] b_i;

	output logic  signed [WEIGHT_LENGTH - 1:0] c;
	output logic [INDEX_LENGTH - 1:0] c_i;
    
    always_comb begin 
        if(b > a) 
           begin
                c = b;
                c_i = b_i;
            end
        else begin 
                c = a; 
                c_i = a_i; 
            end 
    end
    
endmodule


module classify #(
    parameter CLASS_NUM =2,
    parameter WEIGHT_LENGTH =8,
    parameter integer INDEX_LENGTH = $clog2(CLASS_NUM),
    parameter integer TREE_WITH = 2 ** INDEX_LENGTH
)
(
input logic signed [WEIGHT_LENGTH - 1:0] c_sum[CLASS_NUM - 1:0],
input logic adder_done,
//input logic data_valid,
input logic last,
output logic finish,
output logic last_out,
input logic clk,
input logic rst,
input logic start,
output logic [INDEX_LENGTH - 1:0] y
);
    reg signed [INDEX_LENGTH - 1:0] index [TREE_WITH - 1:0]; 
    reg signed [INDEX_LENGTH - 1:0] cmp_index [2 * TREE_WITH - 2:0]; 
    reg signed [WEIGHT_LENGTH - 1:0] cmp_result [2 * TREE_WITH - 2:0]; 

    reg argmax;  
    reg last_registered;
    
    generate
        genvar i,j;
        for (i = 0; i < TREE_WITH; i = i + 1) begin
            assign cmp_index[2 ** (INDEX_LENGTH + 1) - 2 - i] = i;
            if (i < CLASS_NUM) begin
                assign cmp_result[2 ** (INDEX_LENGTH + 1) - 2 - i] = c_sum[CLASS_NUM - 1 - i];
            end
            else begin
                assign cmp_result[2 ** (INDEX_LENGTH + 1) - 2 - i] = {1'b1,{(WEIGHT_LENGTH - 1){1'b0}}};
            end
        end
        for (i = 0; i < INDEX_LENGTH; i = i + 1) begin
            for (j = 0; j < 2 ** i; j = j + 1) begin
                compare #(
                .WEIGHT_LENGTH(WEIGHT_LENGTH),
                .INDEX_LENGTH(INDEX_LENGTH)
                )
                c(
                .a(cmp_result[2 * (2 ** (i) + j - 1) + 1]), 
                .a_i(cmp_index[2 * (2 ** (i) + j - 1) + 1]), 
                .b(cmp_result[2 * (2 ** (i) + j - 1) + 2]), 
                .b_i(cmp_index[2 * (2 ** (i) + j - 1) + 2]), 
                .c(cmp_result[2 ** (i) + j - 1]), 
                .c_i(cmp_index[2 ** (i) + j - 1])
                );
            end
        end
    endgenerate

	always @(posedge clk)begin 
	   if (rst) begin
	   	   last_registered <= 1'b0;
	       finish <= 1'b1;
	       last_out <= 1'b0;
	       //cmp_result = '{default: 0};   
	       argmax <= 1'b0;
	   end else begin
	      if (!start) begin
	           last_registered <= 1'b0;
	           finish <= 1'b1;
	           last_out <= 1'b0;
	       end else begin
            if (finish) begin
               finish <= 1'b0;

               if (last_registered) begin
                    last_registered <= 1'b0;
               end
            end
            
            if (last) begin
               last_registered <= 1'b1;
            end

            //argmax <= adder_done && data_valid;  //data_valid is redundant
            argmax <= adder_done;
            if (argmax) begin
                y[INDEX_LENGTH - 1:0] <= cmp_index[0]; 
                //y[31:INDEX_LENGTH] = {(32 - INDEX_LENGTH){1'b0}};    

                finish <= 1'b1;
                if (last_registered) begin
                    last_out <= 1'b1;
                end
            end
        end
      end
	end 
endmodule

