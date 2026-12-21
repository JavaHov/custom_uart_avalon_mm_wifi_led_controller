# DE10-Lite Nios V Custom Avalon-MM UART IP & Wi-Fi LED Controller

An end-to-end FPGA and embedded systems project on the **Intel/Altera DE10-Lite** featuring a custom-designed **Avalon-MM UART peripheral (`ol_uart`)** in Verilog, a **Nios V (RISC-V)** soft-core processor, a custom Nios V HAL driver binding (`_sw.tcl`), and wireless LED control via an **ESP-01 (ESP8266)** Wi-Fi module. Password: 12345678

---

## System Architecture

+-----------------------------------------------------------------------+
| Intel DE10-Lite FPGA (MAX 10) |
| |
| +-------------------+ +------------------------------------+ |
| | Nios V/m CPU | | Custom IP: ol_uart_avalon | |
| | (RISC-V Core) |<------>| - Avalon-MM Slave (32-bit, 1-wait) | |
| +-------------------+ Avalon| - Baud Generator (115200 @ 50MHz) | |
| ^ -MM | - TX/RX FSMs & Loopback Mode | |
| | +------------------------------------+ |
| v | ^ |
| +-------------------+ | TX | RX |
| | PIO_LEDR (10b) | v | |
| +-------------------+ [FPGA GPIO Header Pins] |
+---------------------------------------------|---------|---------------+
| |
v |
+-----------------------+
| ESP-01 (ESP8266) |
| SoftAP HTTP Server |
| (SSID: DE10_LITE_AP) |
+-----------------------+
^
| Wi-Fi (HTTP GET)
v
+-----------------------+
| Web Test Client (JS) |
+-----------------------+

+-----------------------+
| Web Test Client (JS) |
+-----------------------+

---

## Key Engineering Highlights

### 1. Custom Avalon-MM UART IP (`ol_uart`)

Built from scratch in Verilog (`ol_uart_avalon.v`, `ol_uart_core.v`, `ol_uart_tx.v`, `ol_uart_rx.v`, `ol_baud_gen.v`) and verified via RTL simulation in **Questa** (`ol_tb_avalon.v`):

- **Configurable Baud Rate:** 16x oversampling baud generator defaulting to divisor `27` (`115200 baud` at `50 MHz`).
- **Hardware Diagnostics:** Built-in internal TX-to-RX loopback mode (controlled via bit 15 of `CONTROL`) and framing error detection.
- **Intel HAL Register Compatibility:** Mapped to match Intel's Avalon UART specification so standard polled HAL drivers attach cleanly without interrupt overhead.

#### Avalon-MM Register Map (Word Offsets)

| Offset | Register  | Access | Description                                                                                    |
| :----- | :-------- | :----- | :--------------------------------------------------------------------------------------------- |
| `0`    | `RXDATA`  | R      | Received byte `[7:0]`. Reading clears `RRDY` and `FE` flags.                                   |
| `1`    | `TXDATA`  | W      | Transmit byte `[7:0]`. Triggers TX shift FSM on write.                                         |
| `2`    | `STATUS`  | R      | Bit 7: `RRDY` (RX Ready), Bit 6: `TRDY` (TX Ready), Bit 5: `TMT`, Bit 1: `FE` (Framing Error). |
| `3`    | `CONTROL` | R/W    | Bit 15: `loopback_en` (`1` = internal TX->RX loopback, `0` = external pins).                   |
| `4`    | `DIVISOR` | R/W    | 16-bit baud rate clock divisor `[15:0]` (default: `27`).                                       |

### 2. Custom Nios V HAL Driver Integration (`ol_uart_sw.tcl`)

Instead of bypassing the OS layer with raw register reads/writes, a custom `_sw.tcl` driver package (`ol_uart_sw.tcl` + `ol_uart.h`) binds `OL_UART_0` directly into the Nios V BSP (`alt_sys_init.c`) in small/polled mode. This enables standard POSIX file I/O (`open("/dev/ol_uart_0", O_RDWR | O_NONBLOCK)`, `read()`, `write()`, `close()`) in C.

### 3. Embedded C Wi-Fi HTTP Server (`main.c`, `esp01.c`, `esp01.h`)

- Initializes the ESP-01 via hardware reset PIO and AT commands into SoftAP mode (`DE10_LITE_AP`) listening on TCP port `80`.
- Non-blocking UART polling parses incoming `+IPD` HTTP packets for `GET /led?id=<0-9>&state=<0|1>`, updates `PIO_LEDR_BASE` in real time, and returns an HTTP `200 OK` response.

### 4. Web Test Client (`web-client/`)

Includes a simple browser-based HTML/JavaScript test interface (using `fetch()`) to send HTTP `GET` commands to `http://192.168.4.1/led` once connected to `DE10_LITE_AP`.

---

## Repository Structure

├── fpga/ # Quartus Prime 25.1 project (.qpf, .qsf), Platform Designer (.qsys)
│ └── ip/ol_uart/ # Custom UART Verilog RTL, testbench, \_hw.tcl, and \_sw.tcl driver
├── firmware/ # Nios V C application (main.c, esp01.c, esp01.h, CMakeLists.txt)
└── web-client/ # Lightweight HTML/JS client for testing LED HTTP requests

---

## Build & Run Quickstart

1. **FPGA Bitstream (Quartus Prime 25.1std):**
   - Open the `.qsys` file in **Platform Designer** and click **Generate HDL...**.
   - Compile the project in **Quartus Prime** and program the generated `.sof` to the DE10-Lite.
2. **Nios V Firmware (RiscFree):**
   - Regenerate the BSP using `settings.bsp` (ensures `ol_uart_driver` binds to `OL_UART_0`).
   - Build the C application and download the `.elf` to the Nios V core.
3. **Wireless Control:**
   - Connect a PC or phone to Wi-Fi network **`DE10_LITE_AP`**.
   - Open `web-client/index.html` in a browser (or call `http://192.168.4.1/led?id=0&state=1` directly) to toggle the onboard LEDs.
