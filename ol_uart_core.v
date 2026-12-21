
module ol_uart_core (
    input  wire       clk,
    input  wire       reset_n,
    input  wire [15:0] divisor_per_cycle,


    // TX interface
    input  wire       tx_start,
    input  wire [7:0] tx_data,
    output wire       tx_busy,
    output wire       tx_serial,

    // RX interface
    input  wire       async_serial,
    output wire [7:0] rx_data,
    output wire       rx_done,
	 output wire		 rx_frame_err
);

    wire tick_16x;

    // Instantiate ol_baud_gen, temp_tx, and temp_rx here using named ports:
    // ol_baud_gen u_baud ( .clk(clk), ... );
  
    ol_baud_gen u_baud (
    
        .clk                (clk),
        .reset_n            (reset_n),
        .divisor_per_cycle  (divisor_per_cycle),
        .tick_16x           (tick_16x)
    
    );
    
    ol_uart_tx u_tx (
       
        .clk                (clk),
        .reset_n            (reset_n),
        .tx_start           (tx_start),
        .tx_data            (tx_data),  
        .tx_busy            (tx_busy),
        .tx_serial          (tx_serial),
        .tick_16x           (tick_16x)
    
    );
    
    
    ol_uart_rx u_rx (
 
        .clk                (clk),
        .reset_n            (reset_n),
        .async_serial       (async_serial),
        .rx_data            (rx_data),
        .rx_done            (rx_done),
        .tick_16x           (tick_16x),
		  .rx_frame_err		 (rx_frame_err)
    );
    

endmodule
