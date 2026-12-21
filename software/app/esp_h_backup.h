#ifndef ESP01_H
#define ESP01_H

#include <stdbool.h>
#include <stddef.h>

void send_AT_cmd(int uart_fd, const char *cmd, int delay_ms);
void esp01_send_http_ok(int uart_fd, char link_char);
void flush_uart_to_console(int uart_fd);
void esp01_init_server(int uart_fd);
bool is_req_complete(int rx_index, const char *rx_buf);

#endif
