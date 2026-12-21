# 1. Define the 50 MHz onboard oscillator (20.0 ns period)
create_clock -name MAX10_CLK1_50 -period 20.000 [get_ports {MAX10_CLK1_50}]

# 2. Automatically constrain internal JTAG clocks and clock uncertainties
derive_clock_uncertainty