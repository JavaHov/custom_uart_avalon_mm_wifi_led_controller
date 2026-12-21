#ifndef __OL_UART_H__
#define __OL_UART_H__

/* Force small/polled driver mode (no IRQ required) */
#ifndef ALTERA_AVALON_UART_SMALL
#define ALTERA_AVALON_UART_SMALL
#endif

#include "altera_avalon_uart.h"

/* Bridge BSP-generated OL_UART_* macros to Intel's altera_avalon_uart driver */
#define OL_UART_INSTANCE(name, dev) ALTERA_AVALON_UART_INSTANCE(name, dev)
#define OL_UART_INIT(name, dev) ALTERA_AVALON_UART_INIT(name, dev)

#endif /* __OL_UART_H__ */
