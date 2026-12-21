module ol_uart_tx (
    input  wire       clk,
    input  wire       reset_n,
    input  wire       tick_16x,      // 1. Added missing comma
    input  wire       tx_start,
    input  wire [7:0] tx_data,
    output reg        tx_busy,
    output reg        tx_serial
);
    // Local state-params
    localparam [1:0] S_IDLE  = 2'd0,
                     S_START = 2'd1,
                     S_DATA  = 2'd2,
                     S_STOP  = 2'd3;

    reg [1:0] state;
    reg [3:0] tick_cnt;
    reg [2:0] bit_idx;
    reg [7:0] shift_reg;

    // 2. Changed '<=' to '=' for continuous wire assignment
    wire bit_done = tick_16x && (tick_cnt == 4'd15);

    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            state     <= S_IDLE;
            tick_cnt  <= 4'd0;
            bit_idx   <= 3'd0;
            tx_busy   <= 1'b0;
            tx_serial <= 1'b1;       // 3. Idle line must reset HIGH (1'b1)
            shift_reg <= 8'd0;
        end else begin
            case (state)             // 4. Removed extra 'begin' after case(state)

                S_IDLE: begin
                    tx_serial <= 1'b1;
                    if (tx_start) begin
                        shift_reg <= tx_data;
                        tx_busy   <= 1'b1;
                        tick_cnt  <= 4'd0;
                        state     <= S_START;
                    end else begin
                        tx_busy   <= 1'b0;
                    end
                end

                S_START: begin
                    tx_serial <= 1'b0;
                    if (bit_done) begin
                        tick_cnt <= 4'd0;
                        bit_idx  <= 3'd0;
                        state    <= S_DATA;
                    end else if (tick_16x) begin       // 5 & 6. Wait for tick_16x + use '<='
                        tick_cnt <= tick_cnt + 4'd1;
                    end
                end

                S_DATA: begin
                    tx_serial <= shift_reg[bit_idx];
                    if (bit_done && (bit_idx == 3'd7)) begin
                        tick_cnt <= 4'd0;
                        state    <= S_STOP;
                    end else if (bit_done) begin
                        tick_cnt <= 4'd0;
                        bit_idx  <= bit_idx + 3'd1;
                    end else if (tick_16x) begin
                        tick_cnt <= tick_cnt + 4'd1;
                    end
                end

                S_STOP: begin
                    tx_serial <= 1'b1;
                    if (bit_done) begin
                        tx_busy  <= 1'b0;
                        state    <= S_IDLE;
                    end else if (tick_16x) begin
                        tick_cnt <= tick_cnt + 4'd1;
                    end
                end

            endcase
        end // 6. Closes 'else begin'
    end     // 6. Closes 'always @(posedge clk ...)'

endmodule
