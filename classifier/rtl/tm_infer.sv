`timescale 1ns / 1ps

module tm_infer #(

	parameter STAGE_NUM = 1,
	parameter CLAUSE_NUM = 20,
	parameter CLASS_NUM = 2,
	parameter WEIGHT_LENGTH = 8,
	parameter DATAPOINTS = 1,
	parameter PACKETS_NUM = 7 
)
(
    input  logic         clk,
    input  logic         rst,
    input  logic         start,
    input  logic [7:0]   din,   

    output logic          finish,
    output logic          run_counter,
    output logic          last_out,
    output logic          HCB_done,
    output logic          adder_en,
    output logic   result);    

    reg         adder_done;
    (* preserve, keep *) reg [63:0] input_data_reg;    
    reg [2:0]  b_counter; 
    reg [2:0] packet_counter;  
    reg  datapoint_counter; 
    reg old_finish;
    reg o_old_finish;
    //reg run_counter;
	reg last;
	reg data_valid;

	wire [CLAUSE_NUM - 1:0] clauses [CLASS_NUM - 1:0];
	wire signed [WEIGHT_LENGTH - 1:0] class_sums [CLASS_NUM - 1 :0];

	(* syn_preserve *) reg [63:0] x;
	//reg argmax;

	reg [CLAUSE_NUM - 1:0] partial_clause_reg;

	assign clauses[0] = partial_clause_reg;
	assign clauses[1] = partial_clause_reg;

    always @(posedge clk) begin
       if (rst) begin
//		(*DONT_TOUCH = "TRUE"*) argmax = 1'b0;
		//y = {64'b0};
            data_valid <= 1'b0;
            adder_en <= 1'b0;
            input_data_reg <= '{default: 0};
            x <= '{default: 0};
            b_counter <= 3'b0;
            packet_counter <= 3'b0;
            datapoint_counter <= 1'b0; 
            run_counter <= 1'b0;
            last <= 1'b0; 

       end else begin

            adder_en <= HCB_done;
                         		
            old_finish <= finish;  
            o_old_finish <= old_finish; 
      if (start) begin

        if (o_old_finish && !finish && !last_out) begin
                run_counter <= 1'b1;
                b_counter <= 3'b0;
                packet_counter <= 3'b0;
        end

        if (run_counter) begin
            input_data_reg <= { input_data_reg[55:0], din };
            b_counter <= b_counter + 1'b1;
            
            if (b_counter == 7 && packet_counter < PACKETS_NUM) begin
                b_counter      <= 3'b0;
                packet_counter <= packet_counter + 1'b1;
                x              <= { input_data_reg[55:0], din };
                data_valid     <= 1'b1;
            end

            //if (packet_counter == PACKETS_NUM) begin
            if (packet_counter == PACKETS_NUM && HCB_done) begin
                run_counter       <= 1'b0;
                b_counter         <= 3'b0;
                packet_counter    <= 3'b0;
                datapoint_counter <= datapoint_counter + 1'b1;
            end

        end
        else begin    
            b_counter <= 3'b0;
            if (packet_counter == 0) begin
            //if (packet_counter == 0 && HCB_done) begin
                data_valid     <= 1'b0;                   
            end
        end 
	        
	        if (last_out) begin
	           datapoint_counter <= 1'b0;
	           data_valid <= 1'b0; 
	           last <= 1'b0;
	        end else 
                if (packet_counter == 1) begin
                    data_valid <= 1'b1; 
                end else if(datapoint_counter == DATAPOINTS) begin 
                    last     <= 1'b1; 
                end        
       end     
     end
    end


	HCB_top #(
		.CLASS_NUM(CLASS_NUM),
		.PACKETS_NUM(PACKETS_NUM),
		.CLAUSE_NUM(CLAUSE_NUM)
	)
	HT( .clk(clk),
	    .rst(rst),
		.x(x),
		.start(start),
		.valid(data_valid),
		.HCB_done(HCB_done),
		.partial_clause(partial_clause_reg));

 	Adder_new #(
 	.STAGE_NUM(STAGE_NUM),
    .CLAUSE_NUM(CLAUSE_NUM),
    .CLASS_NUM(CLASS_NUM),
    .WEIGHT_LENGTH(WEIGHT_LENGTH)
 	)add_inst
 	(
 		.clk(clk),
 		.rst(rst),
 		.start(start),
 		.clauses(partial_clause_reg),
 		.class_sums(class_sums),
 		.valid(adder_en),
 		.adder_done(adder_done)
 	);
    
	classify #(
    .CLASS_NUM(CLASS_NUM),    
    .WEIGHT_LENGTH(WEIGHT_LENGTH)
	)
	classify_inst (
		.c_sum(class_sums),
		.y(result),
		.last(last),
 		.adder_done(adder_done),
		.finish(finish),
		.last_out(last_out),
		.clk(clk),
		.rst(rst),
		.start(start)
	);

endmodule
