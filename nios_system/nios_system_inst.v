	nios_system u0 (
		.clk_clk                                 (<connected-to-clk_clk>),                                 //                              clk.clk
		.pio_0_external_lerd_export              (<connected-to-pio_0_external_lerd_export>),              //              pio_0_external_lerd.export
		.pio_esp_wifi_external_connection_export (<connected-to-pio_esp_wifi_external_connection_export>), // pio_esp_wifi_external_connection.export
		.reset_reset_n                           (<connected-to-reset_reset_n>),                           //                            reset.reset_n
		.uart_rx                                 (<connected-to-uart_rx>),                                 //                             uart.rx
		.uart_tx                                 (<connected-to-uart_tx>)                                  //                                 .tx
	);

