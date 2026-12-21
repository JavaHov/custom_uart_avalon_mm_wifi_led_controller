
module ol_uart_rx (

	input wire 			clk,
	input wire 			reset_n,
	input wire 			tick_16x,
	input wire 			async_serial,
	output reg	[7:0] rx_data,
	output reg 			rx_done,
	output reg			rx_frame_err

);


// The same local parameters as my ol_uart_tx
	localparam [1:0] S_IDLE  = 2'd0,
						  S_START = 2'd1,
						  S_DATA  = 2'd2,
						  S_STOP  = 2'd3;

	reg sync0, rx_serial;
						  
	always @(posedge clk or negedge reset_n) begin
		if(!reset_n) begin
			sync0 	 	 <= 1'b1;
			rx_serial 	 <= 1'b1;
		end else begin
			sync0 <= async_serial;
			rx_serial <= sync0;		// This gives rx_serial time to get clean voltage 0 or 1 instead of ~1.5V
		end
	end
	
	reg [1:0] state;
	reg [3:0] tick_cnt;
	reg [2:0] bit_idx;
	reg [7:0] shift_reg;

	wire mid_start = tick_16x && (tick_cnt == 4'd7);
	wire bit_done  = tick_16x && (tick_cnt == 4'd15);


	always @(posedge clk or negedge reset_n) begin
		if(!reset_n) begin
			state 	 	<= S_IDLE;
			tick_cnt  	<= 4'd0;
			bit_idx 	 	<= 3'd0;
			shift_reg 	<= 8'd0;
			rx_data	 	<= 8'd0;
			rx_done	 	<= 1'b0;
			rx_frame_err <= 1'b0;

		end else begin
			rx_done <= 1'b0;
			rx_frame_err <= 1'b0;
		
		case(state)
		
			S_IDLE: begin
				if(!rx_serial) begin
					tick_cnt <= 4'd0;
					state <= S_START;
				end
			end
			
			S_START: begin
				if(mid_start && (!rx_serial))begin
					tick_cnt <= 4'd0;
					bit_idx  <= 3'd0;
					state <= 	S_DATA;
				end else if(mid_start && rx_serial) begin // rx_serial still 1, glitch?
					state <= S_IDLE;
				end else if(tick_16x) begin
					tick_cnt <= tick_cnt + 4'd1;
				end
			end
			
            S_DATA: begin
                if (bit_done) begin
                    shift_reg[bit_idx] <= rx_serial;
                    tick_cnt           <= 4'd0;

                    if (bit_idx == 3'd7) begin
                        bit_idx <= 3'd0;
                        state   <= S_STOP;
                    end else begin
                        bit_idx <= bit_idx + 3'd1;
                    end 

                end else if (tick_16x) begin
                    // 3. Not at tick 15 yet, so keep counting 16x ticks
                    tick_cnt <= tick_cnt + 4'd1;
                end
            end 

			
			S_STOP: begin
					if (bit_done) begin
						tick_cnt <= 4'd0;
						state    <= S_IDLE;
						if (rx_serial) begin
                    rx_data <= shift_reg;
                    rx_done <= 1'b1;
                end else begin
						  rx_frame_err <= 1'b1;
					end
					end else if (tick_16x) begin
						tick_cnt <= tick_cnt + 4'd1;
					end
				end
			
			endcase
		end
	end // always
// 

endmodule