module HCB_0 (x, partial_clause, clk, valid);
	output	logic[19:0] partial_clause;
	input	logic clk;
	input	logic [63:0] x;
	input	logic valid;
	always @(posedge clk) begin
		if(valid) begin
			// Class 0
			partial_clause[0] 	= ~x[2] & ~x[6] & ~x[10] & x[14] & ~x[18] & ~x[26] & ~x[34] & ~x[38] & x[46] & ~x[50] & ~x[54];
			partial_clause[1] 	= ~x[34];
			partial_clause[2] 	= 1'b1;
			partial_clause[3] 	= ~x[39];
			partial_clause[4] 	= ~x[2] & ~x[18] & ~x[34];
			partial_clause[5] 	= 1'b1;
			partial_clause[6] 	= ~x[9];
			partial_clause[7] 	= 1'b1;
			partial_clause[8] 	= ~x[7] & ~x[54];
			partial_clause[9] 	= ~x[5] & ~x[10] & ~x[22] & ~x[37] & ~x[38] & ~x[53] & ~x[54];
			partial_clause[10] 	= ~x[26] & ~x[34] & x[46];
			partial_clause[11] 	= ~x[6] & ~x[10] & x[14] & ~x[18] & ~x[22] & ~x[26] & x[30] & ~x[34] & ~x[38] & ~x[42] & x[46] & ~x[50] & ~x[58];
			partial_clause[12] 	= ~x[10] & ~x[54];
			partial_clause[13] 	= 1'b1;
			partial_clause[14] 	= ~x[54];
			partial_clause[15] 	= ~x[38];
			partial_clause[16] 	= x[14] & x[30] & x[46] & x[62];
			partial_clause[17] 	= ~x[10] & ~x[12] & ~x[22] & ~x[38] & ~x[42] & ~x[44] & ~x[54] & ~x[58] & ~x[60];
			partial_clause[18] 	= ~x[6];
			partial_clause[19] 	= ~x[61];
		end
	end
endmodule


module HCB_1 (x, partial_clause, partial_clause_prev, clk, valid);
	input	logic [19:0] partial_clause_prev;
	output	logic[19:0] partial_clause;
	input	logic clk;
	input	logic [63:0] x;
	input	logic valid;
	always @(posedge clk) begin
		if(valid) begin
			// Class 0
			partial_clause[0] 	= partial_clause_prev[0] & ~x[10] & ~x[15] & ~x[31];
			partial_clause[1] 	= partial_clause_prev[1] & ~x[2] & ~x[59];
			partial_clause[2] 	= partial_clause_prev[2] & ~x[17];
			partial_clause[3] 	= partial_clause_prev[3] & ~x[37];
			partial_clause[4] 	= partial_clause_prev[4] & ~x[2] & ~x[18] & ~x[50];
			partial_clause[5] 	= partial_clause_prev[5] & 1'b1;
			partial_clause[6] 	= partial_clause_prev[6] & ~x[25];
			partial_clause[7] 	= partial_clause_prev[7] & ~x[22];
			partial_clause[8] 	= partial_clause_prev[8] & ~x[54];
			partial_clause[9] 	= partial_clause_prev[9] & ~x[63];
			partial_clause[10] 	= partial_clause_prev[10] & ~x[0] & ~x[6] & ~x[10] & ~x[16] & ~x[34] & ~x[45] & ~x[61];
			partial_clause[11] 	= partial_clause_prev[11] & ~x[2] & ~x[6] & ~x[18] & ~x[42];
			partial_clause[12] 	= partial_clause_prev[12] & 1'b1;
			partial_clause[13] 	= partial_clause_prev[13] & 1'b1;
			partial_clause[14] 	= partial_clause_prev[14] & x[30] & ~x[42] & ~x[63];
			partial_clause[15] 	= partial_clause_prev[15] & 1'b1;
			partial_clause[16] 	= partial_clause_prev[16] & 1'b1;
			partial_clause[17] 	= partial_clause_prev[17] & ~x[22] & ~x[28] & ~x[60];
			partial_clause[18] 	= partial_clause_prev[18] & ~x[42] & ~x[47];
			partial_clause[19] 	= partial_clause_prev[19] & ~x[13] & x[30] & ~x[38];
		end
	end
endmodule


module HCB_2 (x, partial_clause, partial_clause_prev, clk, valid);
	input	logic [19:0] partial_clause_prev;
	output	logic[19:0] partial_clause;
	input	logic clk;
	input	logic [63:0] x;
	input	logic valid;
	always @(posedge clk) begin
		if(valid) begin
			// Class 0
			partial_clause[0] 	= partial_clause_prev[0] & 1'b1;
			partial_clause[1] 	= partial_clause_prev[1] & ~x[6] & ~x[15];
			partial_clause[2] 	= partial_clause_prev[2] & 1'b1;
			partial_clause[3] 	= partial_clause_prev[3] & 1'b1;
			partial_clause[4] 	= partial_clause_prev[4] & ~x[2] & ~x[18] & ~x[34] & ~x[50];
			partial_clause[5] 	= partial_clause_prev[5] & ~x[1] & ~x[52];
			partial_clause[6] 	= partial_clause_prev[6] & ~x[24];
			partial_clause[7] 	= partial_clause_prev[7] & 1'b1;
			partial_clause[8] 	= partial_clause_prev[8] & ~x[6];
			partial_clause[9] 	= partial_clause_prev[9] & ~x[52] & ~x[53];
			partial_clause[10] 	= partial_clause_prev[10] & 1'b1;
			partial_clause[11] 	= partial_clause_prev[11] & ~x[22] & ~x[63];
			partial_clause[12] 	= partial_clause_prev[12] & ~x[60];
			partial_clause[13] 	= partial_clause_prev[13] & ~x[6];
			partial_clause[14] 	= partial_clause_prev[14] & ~x[62];
			partial_clause[15] 	= partial_clause_prev[15] & 1'b1;
			partial_clause[16] 	= partial_clause_prev[16] & 1'b1;
			partial_clause[17] 	= partial_clause_prev[17] & ~x[12] & ~x[28] & ~x[44];
			partial_clause[18] 	= partial_clause_prev[18] & 1'b1;
			partial_clause[19] 	= partial_clause_prev[19] & 1'b1;
		end
	end
endmodule


module HCB_3 (x, partial_clause, partial_clause_prev, clk, valid);
	input	logic [19:0] partial_clause_prev;
	output	logic[19:0] partial_clause;
	input	logic clk;
	input	logic [63:0] x;
	input	logic valid;
	always @(posedge clk) begin
		if(valid) begin
			// Class 0
			partial_clause[0] 	= partial_clause_prev[0] & ~x[59];
			partial_clause[1] 	= partial_clause_prev[1] & ~x[28] & ~x[44];
			partial_clause[2] 	= partial_clause_prev[2] & ~x[10] & ~x[26] & ~x[42];
			partial_clause[3] 	= partial_clause_prev[3] & 1'b1;
			partial_clause[4] 	= partial_clause_prev[4] & ~x[17];
			partial_clause[5] 	= partial_clause_prev[5] & ~x[46];
			partial_clause[6] 	= partial_clause_prev[6] & 1'b1;
			partial_clause[7] 	= partial_clause_prev[7] & ~x[10] & ~x[14] & ~x[46] & ~x[62];
			partial_clause[8] 	= partial_clause_prev[8] & 1'b1;
			partial_clause[9] 	= partial_clause_prev[9] & ~x[5] & ~x[21];
			partial_clause[10] 	= partial_clause_prev[10] & 1'b1;
			partial_clause[11] 	= partial_clause_prev[11] & ~x[31] & ~x[63];
			partial_clause[12] 	= partial_clause_prev[12] & ~x[5] & ~x[44];
			partial_clause[13] 	= partial_clause_prev[13] & 1'b1;
			partial_clause[14] 	= partial_clause_prev[14] & 1'b1;
			partial_clause[15] 	= partial_clause_prev[15] & ~x[14] & ~x[21] & ~x[37];
			partial_clause[16] 	= partial_clause_prev[16] & ~x[19] & ~x[35];
			partial_clause[17] 	= partial_clause_prev[17] & ~x[12] & ~x[28] & ~x[44];
			partial_clause[18] 	= partial_clause_prev[18] & ~x[15];
			partial_clause[19] 	= partial_clause_prev[19] & ~x[14];
		end
	end
endmodule


module HCB_4 (x, partial_clause, partial_clause_prev, clk, valid);
	input	logic [19:0] partial_clause_prev;
	output	logic[19:0] partial_clause;
	input	logic clk;
	input	logic [63:0] x;
	input	logic valid;
	always @(posedge clk) begin
		if(valid) begin
			// Class 0
			partial_clause[0] 	= partial_clause_prev[0] & ~x[11] & ~x[17] & ~x[27] & ~x[33] & ~x[49] & ~x[59];
			partial_clause[1] 	= partial_clause_prev[1] & ~x[1] & ~x[17];
			partial_clause[2] 	= partial_clause_prev[2] & ~x[10] & ~x[58];
			partial_clause[3] 	= partial_clause_prev[3] & ~x[23] & ~x[38];
			partial_clause[4] 	= partial_clause_prev[4] & ~x[1] & ~x[17] & ~x[49];
			partial_clause[5] 	= partial_clause_prev[5] & ~x[30] & ~x[39];
			partial_clause[6] 	= partial_clause_prev[6] & ~x[10] & ~x[26];
			partial_clause[7] 	= partial_clause_prev[7] & 1'b1;
			partial_clause[8] 	= partial_clause_prev[8] & ~x[37] & ~x[53];
			partial_clause[9] 	= partial_clause_prev[9] & ~x[4] & ~x[20] & ~x[36] & ~x[53];
			partial_clause[10] 	= partial_clause_prev[10] & ~x[1] & ~x[14] & ~x[17];
			partial_clause[11] 	= partial_clause_prev[11] & ~x[1] & ~x[17] & ~x[49];
			partial_clause[12] 	= partial_clause_prev[12] & ~x[12] & ~x[26] & ~x[28] & ~x[37] & ~x[42] & ~x[53];
			partial_clause[13] 	= partial_clause_prev[13] & ~x[3];
			partial_clause[14] 	= partial_clause_prev[14] & 1'b1;
			partial_clause[15] 	= partial_clause_prev[15] & ~x[46] & ~x[62];
			partial_clause[16] 	= partial_clause_prev[16] & ~x[2] & ~x[34];
			partial_clause[17] 	= partial_clause_prev[17] & ~x[53] & ~x[57];
			partial_clause[18] 	= partial_clause_prev[18] & ~x[30] & ~x[31] & ~x[34] & ~x[49];
			partial_clause[19] 	= partial_clause_prev[19] & 1'b1;
		end
	end
endmodule


module HCB_5 (x, partial_clause, partial_clause_prev, clk, valid);
	input	logic [19:0] partial_clause_prev;
	output	logic[19:0] partial_clause;
	input	logic clk;
	input	logic [63:0] x;
	input	logic valid;
	always @(posedge clk) begin
		if(valid) begin
			// Class 0
			partial_clause[0] 	= partial_clause_prev[0] & ~x[1] & ~x[17] & ~x[33] & ~x[53];
			partial_clause[1] 	= partial_clause_prev[1] & ~x[53] & x[61];
			partial_clause[2] 	= partial_clause_prev[2] & ~x[51];
			partial_clause[3] 	= partial_clause_prev[3] & ~x[38];
			partial_clause[4] 	= partial_clause_prev[4] & ~x[5] & ~x[17] & ~x[31] & ~x[33] & ~x[37] & ~x[47] & ~x[53];
			partial_clause[5] 	= partial_clause_prev[5] & 1'b1;
			partial_clause[6] 	= partial_clause_prev[6] & 1'b1;
			partial_clause[7] 	= partial_clause_prev[7] & ~x[59] & ~x[63];
			partial_clause[8] 	= partial_clause_prev[8] & ~x[5] & ~x[21] & ~x[22] & ~x[57];
			partial_clause[9] 	= partial_clause_prev[9] & ~x[4] & ~x[5] & ~x[9] & ~x[20] & ~x[21] & ~x[25] & ~x[36] & ~x[37] & ~x[52] & ~x[57];
			partial_clause[10] 	= partial_clause_prev[10] & ~x[1] & ~x[21];
			partial_clause[11] 	= partial_clause_prev[11] & ~x[1] & ~x[5] & ~x[15] & ~x[17] & ~x[25] & x[29] & ~x[49] & ~x[57] & ~x[63];
			partial_clause[12] 	= partial_clause_prev[12] & ~x[21] & ~x[53] & ~x[60];
			partial_clause[13] 	= partial_clause_prev[13] & x[29];
			partial_clause[14] 	= partial_clause_prev[14] & 1'b1;
			partial_clause[15] 	= partial_clause_prev[15] & ~x[21] & ~x[53];
			partial_clause[16] 	= partial_clause_prev[16] & ~x[18] & ~x[19] & ~x[62];
			partial_clause[17] 	= partial_clause_prev[17] & ~x[5] & ~x[9] & ~x[12] & ~x[21] & ~x[25] & ~x[28] & ~x[37] & ~x[53] & ~x[57];
			partial_clause[18] 	= partial_clause_prev[18] & ~x[2] & ~x[14] & ~x[30] & ~x[46] & ~x[62] & ~x[63];
			partial_clause[19] 	= partial_clause_prev[19] & x[13];
		end
	end
endmodule


module HCB_6 (x, partial_clause, partial_clause_prev, clk, valid);
	input	logic [19:0] partial_clause_prev;
	output	logic[19:0] partial_clause;
	input	logic clk;
	input	logic [63:0] x;
	input	logic valid;
	always @(posedge clk) begin
		if(valid) begin
			// Class 0
			partial_clause[0] 	= partial_clause_prev[0] & ~x[1] & ~x[5] & x[13];
			partial_clause[1] 	= partial_clause_prev[1] & ~x[1];
			partial_clause[2] 	= partial_clause_prev[2] & 1'b1;
			partial_clause[3] 	= partial_clause_prev[3] & 1'b1;
			partial_clause[4] 	= partial_clause_prev[4] & ~x[1];
			partial_clause[5] 	= partial_clause_prev[5] & 1'b1;
			partial_clause[6] 	= partial_clause_prev[6] & ~x[8];
			partial_clause[7] 	= partial_clause_prev[7] & 1'b1;
			partial_clause[8] 	= partial_clause_prev[8] & 1'b1;
			partial_clause[9] 	= partial_clause_prev[9] & ~x[4];
			partial_clause[10] 	= partial_clause_prev[10] & ~x[9] & ~x[12];
			partial_clause[11] 	= partial_clause_prev[11] & ~x[9];
			partial_clause[12] 	= partial_clause_prev[12] & 1'b1;
			partial_clause[13] 	= partial_clause_prev[13] & 1'b1;
			partial_clause[14] 	= partial_clause_prev[14] & 1'b1;
			partial_clause[15] 	= partial_clause_prev[15] & ~x[0];
			partial_clause[16] 	= partial_clause_prev[16] & ~x[3] & x[13] & ~x[14];
			partial_clause[17] 	= partial_clause_prev[17] & ~x[5] & ~x[9];
			partial_clause[18] 	= partial_clause_prev[18] & 1'b1;
			partial_clause[19] 	= partial_clause_prev[19] & 1'b1;
		end
	end
endmodule


