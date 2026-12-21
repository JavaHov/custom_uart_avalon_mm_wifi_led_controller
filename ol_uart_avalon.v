module ol_uart_avalon
(
    // Clock & Reset (Avalon Clock/Reset Interfaces)
    input  wire        clk,
    input  wire        reset_n,

    // Avalon-MM Slave Interface (32-bit data, 3-bit word address)
    input  wire [2:0]  avs_address,
    input  wire        avs_read,
    output reg  [31:0] avs_readdata,
    input  wire        avs_write,
    input  wire [31:0] avs_writedata,

    // Conduit Interface (Exported to FPGA pins -> ESP-01)
    input  wire        conduit_uart_rx,
    output wire        conduit_uart_tx
);

    // -------------------------------------------------------------------------
    // Register Address Map Constants (Word Offsets)
    // -------------------------------------------------------------------------
    localparam ADDR_RXDATA  = 3'd0;
    localparam ADDR_TXDATA  = 3'd1;
    localparam ADDR_STATUS  = 3'd2;
    localparam ADDR_CONTROL = 3'd3;
    localparam ADDR_DIVISOR = 3'd4;


    // -------------------------------------------------------------------------
    // Internal Signals & Registers
    // -------------------------------------------------------------------------
    reg  [15:0] reg_divisor;
    reg  [7:0]  reg_tx_data;
    reg         reg_tx_start;
    reg  [7:0]  reg_rx_data;
    reg         reg_rx_ready;
    reg         reg_frame_err;
    reg         reg_loopback_en;

    wire        core_tx_busy;
    wire [7:0]  core_rx_data;
    wire        core_rx_done;
    wire        core_rx_frame_err;

    wire        core_tx_serial;
    wire        core_rx_serial;

    // -------------------------------------------------------------------------
    // Loopback Multiplexer
    // -------------------------------------------------------------------------
    assign conduit_uart_tx = core_tx_serial;
    assign core_rx_serial  = reg_loopback_en ? core_tx_serial : conduit_uart_rx;

    // -------------------------------------------------------------------------
    // Instantiate Verified UART Core
    // -------------------------------------------------------------------------
    ol_uart_core u_uart_core
    (
        .clk               (clk),
        .reset_n           (reset_n),
        .divisor_per_cycle (reg_divisor),
        .tx_start          (reg_tx_start),
        .tx_data           (reg_tx_data),
        .tx_busy           (core_tx_busy),
        .tx_serial         (core_tx_serial),
        .async_serial      (core_rx_serial),
        .rx_data           (core_rx_data),
        .rx_done           (core_rx_done),
        .rx_frame_err      (core_rx_frame_err)
    );

    // -------------------------------------------------------------------------
    // Avalon-MM Write Logic, RX Capture & Error Latching
    // -------------------------------------------------------------------------
    always @(posedge clk or negedge reset_n)
    begin
        if (!reset_n)
        begin
            reg_divisor     <= 16'd27; // Default: 50 MHz / (16 * 115200) = 27
            reg_tx_data     <= 8'd0;
            reg_tx_start    <= 1'b0;
            reg_rx_data     <= 8'd0;
            reg_rx_ready    <= 1'b0;
            reg_frame_err   <= 1'b0;
            reg_loopback_en <= 1'b0;
        end
        else
        begin
            // Default: tx_start is a 1-cycle pulse unless triggered below
            reg_tx_start <= 1'b0;

            // Handle Avalon-MM Register Writes
            if (avs_write)
            begin
                case (avs_address)
                    ADDR_TXDATA:
                    begin
                        reg_tx_data  <= avs_writedata[7:0];
                        reg_tx_start <= 1'b1;
                    end

                    ADDR_DIVISOR:
                    begin
                        reg_divisor <= avs_writedata[15:0];
                    end

                    ADDR_CONTROL:
                    begin
                        reg_loopback_en <= avs_writedata[15];
                    end

                    default: ; // Ignore writes to read-only registers
                endcase
            end

            // Capture incoming RX byte, framing error, and manage status flags
            if (core_rx_done)
            begin
                reg_rx_data   <= core_rx_data;
                reg_rx_ready  <= 1'b1;
                reg_frame_err <= 1'b0;
            end
            else if (core_rx_frame_err)
            begin
                reg_frame_err <= 1'b1;
            end
            else if (avs_read && (avs_address == ADDR_RXDATA))
            begin
                // Clear ready and error flags once Nios V reads RXDATA
                reg_rx_ready  <= 1'b0;
                reg_frame_err <= 1'b0;
            end
        end
    end

    // -------------------------------------------------------------------------
    // Avalon-MM Read Logic (1-Cycle Read Latency)
    // -------------------------------------------------------------------------
    always @(posedge clk or negedge reset_n)
    begin
        if (!reset_n)
        begin
            avs_readdata <= 32'd0;
        end
        else if (avs_read)
        begin
            case (avs_address)
                ADDR_RXDATA:  avs_readdata <= {24'd0, reg_rx_data};
                ADDR_STATUS:  avs_readdata <= {24'd0, reg_rx_ready, (~core_tx_busy & ~reg_tx_start), (~core_tx_busy & ~reg_tx_start), 3'b000, reg_frame_err, 1'b0};
                ADDR_DIVISOR: avs_readdata <= {16'd0, reg_divisor};
                ADDR_CONTROL: avs_readdata <= {31'd0, reg_loopback_en};
                default:      avs_readdata <= 32'd0;
            endcase
        end
    end

endmodule
