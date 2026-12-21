
module nios_system (
	clk_clk,
	pio_0_external_lerd_export,
	pio_esp_wifi_external_connection_export,
	reset_reset_n,
	uart_rx,
	uart_tx);	

	input		clk_clk;
	output	[9:0]	pio_0_external_lerd_export;
	output	[1:0]	pio_esp_wifi_external_connection_export;
	input		reset_reset_n;
	input		uart_rx;
	output		uart_tx;
endmodule
