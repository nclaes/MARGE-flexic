`timescale 1ns / 1ps

module weight_adder_tile #(
    parameter STAGE_NUM =1,
    parameter CLAUSE_NUM =20,
    parameter WEIGHT_LENGTH =8,
    parameter CLAUSE_PER_STAGE = CLAUSE_NUM/STAGE_NUM
)
(
    input logic clk,
    input logic valid,
    input logic signed [CLAUSE_PER_STAGE - 1:0] clauses,
    input logic signed [WEIGHT_LENGTH - 1:0] weights[CLAUSE_PER_STAGE - 1:0],
    input logic [WEIGHT_LENGTH - 1:0] p_c_sum_in,
    output logic [WEIGHT_LENGTH - 1:0]p_c_sum
);
    reg[WEIGHT_LENGTH - 1:0] c_sum[CLAUSE_PER_STAGE - 1:0];
    reg [WEIGHT_LENGTH - 1:0]weight[CLAUSE_PER_STAGE - 1:0];
    generate 
        genvar k;
        for (k = 0 ; k < CLAUSE_PER_STAGE; k = k + 1) begin
            assign weight[CLAUSE_PER_STAGE - 1 - k] = weights[k];
        end
    endgenerate 
    
    generate 
        genvar j;  
        assign c_sum[0] = p_c_sum_in + clauses[0] * weight[0];
        for (j = 1 ; j < CLAUSE_PER_STAGE; j = j + 1) begin
            assign c_sum[j] = c_sum[j - 1] + clauses[j] * weight[j];
        end
    endgenerate
    always@ (posedge  clk) begin
        if (valid) begin
            p_c_sum = c_sum[CLAUSE_PER_STAGE - 1];
        end
    end
endmodule 

module weighted_adder_new #(
    parameter STAGE_NUM =1,
    parameter CLAUSE_NUM =20,
    parameter WEIGHT_LENGTH =8,
    parameter CLAUSE_PER_STAGE = CLAUSE_NUM/STAGE_NUM
)
(clauses, valid, weights, c_sum_out, clk, rst, start, finished);
    input logic clk; 
    input logic rst;
    input logic start;
    input logic valid;
	input logic signed [CLAUSE_NUM - 1:0] clauses;
	input logic signed [WEIGHT_LENGTH - 1:0] weights [CLAUSE_NUM - 1:0];
	output logic [WEIGHT_LENGTH - 1:0] c_sum_out;
	output logic finished;

	reg[WEIGHT_LENGTH - 1:0] c_sum[STAGE_NUM:0];
	reg [STAGE_NUM - 1:0] done;
	//reg [13:0] c_sum_reg[STAGE_NUM:0];
	
	generate 
        genvar i;
        assign c_sum[0] = 0;   
        for (i = 0; i < STAGE_NUM; i = i + 1) begin
            weight_adder_tile #(
                .STAGE_NUM(STAGE_NUM),
                .CLAUSE_NUM(CLAUSE_NUM),
                .WEIGHT_LENGTH(WEIGHT_LENGTH),
                .CLAUSE_PER_STAGE(CLAUSE_PER_STAGE)
            )
            w_tile (
                .clk(clk),
                .valid(done[i]),
                .clauses(clauses[i * CLAUSE_PER_STAGE+:CLAUSE_PER_STAGE]),
                .weights(weights[i * CLAUSE_PER_STAGE+:CLAUSE_PER_STAGE]),
                .p_c_sum_in(c_sum[i]),
                .p_c_sum(c_sum[i + 1])
            );
        end
    endgenerate

	always @(posedge clk) begin
	  if (rst) begin
        done <= {STAGE_NUM{1'b0}};
      end else begin
       if (!start) begin
        done <= {STAGE_NUM{1'b0}};
      end else begin
        if(valid && done == {STAGE_NUM{1'b0}}) begin 
		    done[0] <= 1'b1;
        end 
        else if (valid && done != {STAGE_NUM{1'b0}} && done[STAGE_NUM - 1] != 1'b1) begin
            done <= done << 1;
        end	
        else if (!valid && done[STAGE_NUM - 1]) begin
            done[STAGE_NUM - 1] <= 0;
//            for (int m = 1; m < STAGE_NUM; m = m + 1) begin
//                c_sum[m] = 0;
//            end
        end
       end
      end
	end
	assign c_sum_out = c_sum[STAGE_NUM];
	assign finished = done[STAGE_NUM - 1];
endmodule



module Adder_new #(
    parameter CLAUSE_NUM =20,
    parameter CLASS_NUM =2,
    parameter WEIGHT_LENGTH =8,
    parameter STAGE_NUM =1
)
(clk, rst, start, clauses, class_sums, valid,adder_done);
	input logic clk;
	input logic rst;
	input logic start;
	input logic valid;
	input logic [CLAUSE_NUM - 1:0] clauses;
	output logic signed [WEIGHT_LENGTH - 1:0] class_sums [CLASS_NUM - 1:0];
	output logic adder_done;
	wire signed [WEIGHT_LENGTH - 1:0] class_sums_local [CLASS_NUM - 1:0];
	wire signed [WEIGHT_LENGTH - 1:0] weights [CLASS_NUM- 1:0][CLAUSE_NUM - 1:0];

    hard_coded_weight #(
        .CLAUSE_NUM(CLAUSE_NUM)
    )
    HCW(
        .weights(weights)
    );
    
    logic all_done;
    logic last_done_bit;
    logic [CLASS_NUM - 1:0] weight_done;
    
	generate
		genvar i;
		for(i = 0; i < CLASS_NUM; i= i+1) begin 
			weighted_adder_new #(
            .STAGE_NUM(STAGE_NUM),
            .CLAUSE_NUM(CLAUSE_NUM),
            .WEIGHT_LENGTH(WEIGHT_LENGTH)
			)
			adder_w(
			    .valid(valid),
			    .finished(weight_done[i]),
			    .clk(clk),
			    .rst(rst),
			    .start(start),
				.clauses(clauses),
				.weights(weights[i]),
				.c_sum_out(class_sums_local[i])
			);
		end
	endgenerate
	
	assign all_done = &(weight_done);
	
	always @(posedge clk) begin
      if (rst) begin
        last_done_bit <= 1'b0;
        adder_done  <= 1'b0;
        class_sums  <= '{default: 0};
      end else begin
       if (!start) begin
        last_done_bit <= 1'b0;
        adder_done  <= 1'b0;
        class_sums  <= '{default: 0};
      end else begin
        adder_done <=  all_done && !last_done_bit;
        last_done_bit  <=  all_done;
   
        if (adder_done ) begin
          class_sums <= class_sums_local;
          
        end
      end          
    end
 end	
endmodule



