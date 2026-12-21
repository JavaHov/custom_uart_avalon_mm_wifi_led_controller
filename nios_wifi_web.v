
module nios_wifi_web (

	input wire 					MAX10_CLK1_50,
	input wire 					[1:0] KEY,
	output wire					[9:0] LEDR,
	inout  wire 				[35:0] GPIO
	

);

	nios_system u0 (

        .clk_clk                        				(MAX10_CLK1_50),               
        .pio_0_external_lerd_export 					(LEDR[9:0]), 
        .reset_reset_n                  				(KEY[0]),              
        .uart_rx									  			(GPIO[0]),   
        .uart_tx									  			(GPIO[1]),
		  .pio_esp_wifi_external_connection_export  	(GPIO[3:2])  // GPIO[2]=RST, GPIO[3]=EN
	);
	
endmodule