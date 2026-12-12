module hard_coded_weight #(
	parameter CLAUSE_NUM =20
	)
	(
	//output reg signed [7:0] weights [1:0][CLAUSE_NUM -1:0]); 
	output reg signed  [7:0] weights [2][CLAUSE_NUM]);

	assign weights[0][0] 	=	8'b11110111;
	assign weights[0][1] 	=	8'b11110101;
	assign weights[0][2] 	=	8'b11110000;
	assign weights[0][3] 	=	8'b00001101;
	assign weights[0][4] 	=	8'b11110111;
	assign weights[0][5] 	=	8'b11110000;
	assign weights[0][6] 	=	8'b00000001;
	assign weights[0][7] 	=	8'b00001011;
	assign weights[0][8] 	=	8'b11111101;
	assign weights[0][9] 	=	8'b11111001;
	assign weights[0][10] 	=	8'b00001011;
	assign weights[0][11] 	=	8'b00000010;
	assign weights[0][12] 	=	8'b11110110;
	assign weights[0][13] 	=	8'b00001010;
	assign weights[0][14] 	=	8'b00000110;
	assign weights[0][15] 	=	8'b11110111;
	assign weights[0][16] 	=	8'b00010000;
	assign weights[0][17] 	=	8'b11111100;
	assign weights[0][18] 	=	8'b00010000;
	assign weights[0][19] 	=	8'b00010000;
	assign weights[1][0] 	=	8'b00000111;
	assign weights[1][1] 	=	8'b00001110;
	assign weights[1][2] 	=	8'b00001110;
	assign weights[1][3] 	=	8'b11111010;
	assign weights[1][4] 	=	8'b11111111;
	assign weights[1][5] 	=	8'b00001010;
	assign weights[1][6] 	=	8'b11111011;
	assign weights[1][7] 	=	8'b11111011;
	assign weights[1][8] 	=	8'b00000011;
	assign weights[1][9] 	=	8'b00000101;
	assign weights[1][10] 	=	8'b11110010;
	assign weights[1][11] 	=	8'b00000000;
	assign weights[1][12] 	=	8'b00001000;
	assign weights[1][13] 	=	8'b11110100;
	assign weights[1][14] 	=	8'b11110101;
	assign weights[1][15] 	=	8'b00001110;
	assign weights[1][16] 	=	8'b11110100;
	assign weights[1][17] 	=	8'b00000110;
	assign weights[1][18] 	=	8'b11111010;
	assign weights[1][19] 	=	8'b11110010;
endmodule
