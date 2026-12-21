`timescale 1ns / 1ps

module tb_uart;

    reg         clk;
    reg         reset_n;
    reg  [15:0] divisor_per_cycle;
    reg         tx_start;
    reg  [7:0]  tx_data;

    wire        tx_busy;
    wire        tx_serial;
    wire [7:0]  rx_data;
    wire        rx_done;

    ol_uart_core u_dut (
        .clk               (clk),
        .reset_n           (reset_n),
        .divisor_per_cycle (divisor_per_cycle),
        .tx_start          (tx_start),
        .tx_data           (tx_data),
        .tx_busy           (tx_busy),
        .tx_serial         (tx_serial),
        .async_serial      (tx_serial),
        .rx_data           (rx_data),
        .rx_done           (rx_done)
    );

    initial clk = 1'b0;
    always #10 clk = ~clk;

    initial begin
        reset_n           = 1'b0;
        divisor_per_cycle = 16'd27;
        tx_start          = 1'b0;
        tx_data           = 8'h00;

        // Release reset
        #100;
        reset_n = 1'b1;

        // --- Test Byte 1: 0x55 (01010101) ---
        @(posedge clk);
        @(posedge clk);
        tx_data  = 8'h55;
        tx_start = 1'b1;
        @(posedge clk);
        tx_start = 1'b0;

        @(posedge rx_done);
        if (rx_data == 8'h55) begin
            $display("PASS: Received 0x%h", rx_data);
        end else begin
            $display("FAIL: Expected 0x55, got 0x%h", rx_data);
        end

        // Wait until TX finishes the second half of the Stop bit
        wait (!tx_busy);
        #200;

        // --- Test Byte 2: 0xA3 (10100011) ---
        @(posedge clk);
        tx_data  = 8'hA3;
        tx_start = 1'b1;
        @(posedge clk);
        tx_start = 1'b0;

        @(posedge rx_done);
        if (rx_data == 8'hA3) begin
            $display("PASS: Received 0x%h", rx_data);
        end else begin
            $display("FAIL: Expected 0xA3, got 0x%h", rx_data);
        end

        #500;
        $stop;
    end

endmodule
