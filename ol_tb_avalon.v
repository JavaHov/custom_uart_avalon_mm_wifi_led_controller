`timescale 1ns / 1ps

module ol_tb_avalon;

    // -------------------------------------------------------------------------
    // Clock & Reset (50 MHz -> 20 ns period)
    // -------------------------------------------------------------------------
    reg         clk;
    reg         reset_n;

    initial clk = 1'b0;
    always #10 clk = ~clk;

    // -------------------------------------------------------------------------
    // Avalon-MM & Conduit Signals
    // -------------------------------------------------------------------------
    reg  [2:0]  avs_address;
    reg         avs_read;
    wire [31:0] avs_readdata;
    reg         avs_write;
    reg  [31:0] avs_writedata;

    reg         conduit_uart_rx;
    wire        conduit_uart_tx;

    // Register Offsets (Matching Intel Avalon UART & ol_uart_avalon.v)
    localparam ADDR_RXDATA  = 3'd0;
    localparam ADDR_TXDATA  = 3'd1;
    localparam ADDR_STATUS  = 3'd2;
    localparam ADDR_CONTROL = 3'd3;
    localparam ADDR_DIVISOR = 3'd4;

    // Intel Avalon UART Status Bit Indices
    localparam STATUS_FE_BIT   = 1; // Framing Error (0x02)
    localparam STATUS_TRDY_BIT = 6; // Transmitter Ready (0x40)
    localparam STATUS_RRDY_BIT = 7; // Receiver Ready (0x80)

    // Helper variables for test tasks
    reg [31:0] rd_val;
    integer    i;

    // -------------------------------------------------------------------------
    // Instantiate Device Under Test (DUT)
    // -------------------------------------------------------------------------
    ol_uart_avalon dut
    (
        .clk             (clk),
        .reset_n         (reset_n),
        .avs_address     (avs_address),
        .avs_read        (avs_read),
        .avs_readdata    (avs_readdata),
        .avs_write       (avs_write),
        .avs_writedata   (avs_writedata),
        .conduit_uart_rx (conduit_uart_rx),
        .conduit_uart_tx (conduit_uart_tx)
    );

    // -------------------------------------------------------------------------
    // Bus Helper Tasks (Simulates Nios V IOWR / IORD)
    // -------------------------------------------------------------------------
    task avs_write_reg;
        input [2:0]  addr;
        input [31:0] data;
        begin
            @(posedge clk);
            avs_address   <= addr;
            avs_writedata <= data;
            avs_write     <= 1'b1;
            @(posedge clk);
            avs_write     <= 1'b0;
            avs_address   <= 3'd0;
            avs_writedata <= 32'd0;
        end
    endtask

    task avs_read_reg;
        input  [2:0]  addr;
        output [31:0] data;
        begin
            @(posedge clk);
            avs_address <= addr;
            avs_read    <= 1'b1;
            @(posedge clk);
            avs_read    <= 1'b0;
            // Read latency = 1: avs_readdata is valid right after this clock edge
            #1 data = avs_readdata;
            avs_address <= 3'd0;
        end
    endtask

    // -------------------------------------------------------------------------
    // Main Test Sequence
    // -------------------------------------------------------------------------
    initial
    begin
        // Initialize bus signals
        reset_n         = 1'b0;
        avs_address     = 3'd0;
        avs_read        = 1'b0;
        avs_write       = 1'b0;
        avs_writedata   = 32'd0;
        conduit_uart_rx = 1'b1; // UART idle high

        // Release reset
        repeat (5) @(posedge clk);
        reset_n = 1'b1;
        repeat (2) @(posedge clk);

        // --- TEST 1: Check Default Divisor, Idle TRDY, & Enable Loopback ---
        avs_read_reg(ADDR_DIVISOR, rd_val);
        if (rd_val !== 32'd27)
            $display("FAIL [Test 1]: Expected default divisor 27, got %0d", rd_val);
        else
            $display("PASS [Test 1]: Default divisor = %0d", rd_val);

        avs_read_reg(ADDR_STATUS, rd_val);
        if (rd_val[STATUS_TRDY_BIT] !== 1'b1)
            $display("FAIL [Test 1b]: Expected idle TRDY (bit 6) = 1, got STATUS=0x%02h", rd_val[7:0]);
        else
            $display("PASS [Test 1b]: Idle TRDY = 1 (STATUS=0x%02h)", rd_val[7:0]);

        // Speed up simulation: divisor = 2 -> 1 bit = 2 * 16 = 32 clocks (640 ns)
        avs_write_reg(ADDR_DIVISOR, 32'd2);
        avs_write_reg(ADDR_CONTROL, 32'h00008000); // Bit 15 = 1: Enable internal loopback

        // --- TEST 2: Internal Loopback Transmit & Receive (0xA3) ---
        avs_write_reg(ADDR_TXDATA, 32'h000000A3);

        // Verify TRDY drops to 0 immediately while transmitting
        avs_read_reg(ADDR_STATUS, rd_val);
        if (rd_val[STATUS_TRDY_BIT] !== 1'b0)
            $display("FAIL [Test 2a]: Expected TRDY=0 during TX, got STATUS=0x%02h", rd_val[7:0]);
        else
            $display("PASS [Test 2a]: TRDY dropped to 0 during TX");

        // Poll STATUS register until bit 7 (RRDY) == 1
        rd_val = 32'd0;
        while (rd_val[STATUS_RRDY_BIT] == 1'b0)
        begin
            avs_read_reg(ADDR_STATUS, rd_val);
        end

        // Read RXDATA and verify byte
        avs_read_reg(ADDR_RXDATA, rd_val);
        if (rd_val[7:0] !== 8'hA3)
            $display("FAIL [Test 2b]: Loopback expected 0xA3, got 0x%02h", rd_val[7:0]);
        else
            $display("PASS [Test 2b]: Internal loopback received 0x%02h", rd_val[7:0]);

        // Verify RRDY cleared after reading RXDATA
        avs_read_reg(ADDR_STATUS, rd_val);
        if (rd_val[STATUS_RRDY_BIT] !== 1'b0)
            $display("FAIL [Test 2c]: RRDY (bit 7) did not clear after RXDATA read");
        else
            $display("PASS [Test 2c]: RRDY cleared cleanly");

        // --- TEST 3: Framing Error Detection ---
        avs_write_reg(ADDR_CONTROL, 32'd0); // Disable loopback -> listen to external pin

        // Manually drive a broken frame on conduit_uart_rx (1 bit = 32 clocks)
        conduit_uart_rx = 1'b0; // Start bit (0)
        repeat (32) @(posedge clk);

        for (i = 0; i < 8; i = i + 1)
        begin
            conduit_uart_rx = 1'b1; // 8 data bits (0xFF)
            repeat (32) @(posedge clk);
        end

        conduit_uart_rx = 1'b0; // INVALID Stop bit (0 instead of 1!)
        repeat (32) @(posedge clk);
        conduit_uart_rx = 1'b1; // Return line to idle
        repeat (5) @(posedge clk);

        // Check STATUS bit 1 (FE) and bit 7 (RRDY)
        avs_read_reg(ADDR_STATUS, rd_val);
        if (rd_val[STATUS_FE_BIT] !== 1'b1 || rd_val[STATUS_RRDY_BIT] !== 1'b0)
            $display("FAIL [Test 3a]: Expected FE=1 (bit 1), RRDY=0 (bit 7); got STATUS=0x%02h", rd_val[7:0]);
        else
            $display("PASS [Test 3a]: Framing error latched cleanly (STATUS = 0x%02h)", rd_val[7:0]);

        // Read RXDATA to clear FE
        avs_read_reg(ADDR_RXDATA, rd_val);
        avs_read_reg(ADDR_STATUS, rd_val);
        if (rd_val[STATUS_FE_BIT] !== 1'b0)
            $display("FAIL [Test 3b]: FE (bit 1) did not clear after RXDATA read");
        else
            $display("PASS [Test 3b]: FE cleared cleanly");

        $display("--- ALL AVALON-MM TESTS COMPLETE ---");
        $stop;
    end

endmodule
