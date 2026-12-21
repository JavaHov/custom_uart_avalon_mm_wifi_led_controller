
module ol_baud_gen (
	
	input wire 				clk,
	input wire 				reset_n,
	input wire 	  [15:0] divisor_per_cycle,
	output reg				tick_16x

);

	reg [15:0]	count_reg;
	
	always @(posedge clk or negedge reset_n) begin
		if(!reset_n) begin
			count_reg <= 16'd0;
			tick_16x  <= 1'b0;
		end else if(count_reg >= divisor_per_cycle - 1) begin
			count_reg <= 16'd0;
			tick_16x  <= 1'b1;
		end else begin
			count_reg <= count_reg + 16'd1;
			tick_16x <= 1'b0;
		end
	end
	
	endmodule
	
	
