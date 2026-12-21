	component nios_system is
		port (
			clk_clk                                 : in  std_logic                    := 'X'; -- clk
			pio_0_external_lerd_export              : out std_logic_vector(9 downto 0);        -- export
			pio_esp_wifi_external_connection_export : out std_logic_vector(1 downto 0);        -- export
			reset_reset_n                           : in  std_logic                    := 'X'; -- reset_n
			uart_rx                                 : in  std_logic                    := 'X'; -- rx
			uart_tx                                 : out std_logic                            -- tx
		);
	end component nios_system;

	u0 : component nios_system
		port map (
			clk_clk                                 => CONNECTED_TO_clk_clk,                                 --                              clk.clk
			pio_0_external_lerd_export              => CONNECTED_TO_pio_0_external_lerd_export,              --              pio_0_external_lerd.export
			pio_esp_wifi_external_connection_export => CONNECTED_TO_pio_esp_wifi_external_connection_export, -- pio_esp_wifi_external_connection.export
			reset_reset_n                           => CONNECTED_TO_reset_reset_n,                           --                            reset.reset_n
			uart_rx                                 => CONNECTED_TO_uart_rx,                                 --                             uart.rx
			uart_tx                                 => CONNECTED_TO_uart_tx                                  --                                 .tx
		);

