`timescale 1ns / 1ps

module HCB_top #(
	parameter CLASS_NUM =2,
	parameter PACKETS_NUM = 7,
	parameter CLAUSE_NUM =20
	)
	(
	input logic clk,
	input logic rst,
	input logic [63:0] x,
	input logic start,
	input logic valid,
	output logic HCB_done,
	output logic [CLAUSE_NUM - 1:0] partial_clause
	);

	reg [1:0] clk_counter;  
    logic     TM_clk; 
    logic   tm_rise_pulse;  

	//shift register
    reg [PACKETS_NUM - 1:0] HT_en;
    reg [PACKETS_NUM - 1:0] HT_en_ctrl;
    logic HCB_done_reg;

	reg [CLAUSE_NUM - 1:0] partial_clause_reg_0;
	reg [CLAUSE_NUM - 1:0] partial_clause_reg_1;
	reg [CLAUSE_NUM - 1:0] partial_clause_reg_2;
	reg [CLAUSE_NUM - 1:0] partial_clause_reg_3;
	reg [CLAUSE_NUM - 1:0] partial_clause_reg_4;
	reg [CLAUSE_NUM - 1:0] partial_clause_reg_5;
	reg [CLAUSE_NUM - 1:0] partial_clause_reg_6;
	
	assign partial_clause = partial_clause_reg_6;
   
    always@(posedge clk) begin
        if (rst) begin
            HT_en <= 0;
            HT_en[0] <= 1'b1;
            HCB_done <= 1'b0;
            TM_clk <= 1'b0; 
            clk_counter <= 2'd3;
            tm_rise_pulse <= 1'b0;

        end else begin
            tm_rise_pulse <= 1'b0;
            
            if (start) begin

                if (clk_counter == 0) begin
                        clk_counter <= 2'd3;
                        tm_rise_pulse <= (TM_clk == 1'b0);
                        TM_clk <= ~TM_clk;  
                end 
                else begin
                        clk_counter <= clk_counter-1'b1;
                end
            end      
            
            if (tm_rise_pulse) begin
                HCB_done <= HCB_done_reg; 
                if (valid) begin
                    if (PACKETS_NUM == 1) begin
                        
                    end
                    else begin
                        HT_en <= {{HT_en[PACKETS_NUM - 2:0]},{HT_en[PACKETS_NUM - 1]}};
                    end
                end
            end
         end
      end
            
    assign HT_en_ctrl = HT_en & {PACKETS_NUM{valid}};
    assign HCB_done_reg = HT_en_ctrl[PACKETS_NUM - 1];

	HCB_0 HCB_inst_0(
		.clk(TM_clk),
		.x(x),
		.valid(HT_en_ctrl[0]),
		.partial_clause(partial_clause_reg_0)
	);

	HCB_1 HCB_inst_1(
		.clk(TM_clk),
		.x(x),
		.valid(HT_en_ctrl[1]),
		.partial_clause_prev(partial_clause_reg_0),
		.partial_clause(partial_clause_reg_1)
	);

	HCB_2 HCB_inst_2(
		.clk(TM_clk),
		.x(x),
		.valid(HT_en_ctrl[2]),
		.partial_clause_prev(partial_clause_reg_1),
		.partial_clause(partial_clause_reg_2)
	);

	HCB_3 HCB_inst_3(
		.clk(TM_clk),
		.x(x),
		.valid(HT_en_ctrl[3]),
		.partial_clause_prev(partial_clause_reg_2),
		.partial_clause(partial_clause_reg_3)
	);

	HCB_4 HCB_inst_4(
		.clk(TM_clk),
		.x(x),
		.valid(HT_en_ctrl[4]),
		.partial_clause_prev(partial_clause_reg_3),
		.partial_clause(partial_clause_reg_4)
	);

	HCB_5 HCB_inst_5(
		.clk(TM_clk),
		.x(x),
		.valid(HT_en_ctrl[5]),
		.partial_clause_prev(partial_clause_reg_4),
		.partial_clause(partial_clause_reg_5)
	);

	HCB_6 HCB_inst_6(
		.clk(TM_clk),
		.x(x),
		.valid(HT_en_ctrl[6]),
		.partial_clause_prev(partial_clause_reg_5),
		.partial_clause(partial_clause_reg_6)
	);

endmodule
