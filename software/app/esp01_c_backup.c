
/*
 *
 *includes should be string unistd and esp01_temp.h (sort of...)
 *
 *
 *
 *declare a static const char http ok response (HTTP_OK_RESP) to contain the whole ok response
 */
static const char HTTP_OK_RESP[] =
	    "HTTP/1.1 200 OK\r\n"
	    "Access-Control-Allow-Origin: *\r\n"
	    "Content-Length: 2\r\n"
	    "Connection: close\r\n\r\n"
	    "OK";

#include <unistd.h>
#include <string.h>
#include "esp_h_backup.h"



void send_AT_cmd(int uart_fd, const char *cmd, int delay_ms)
{
	// Declare a size_t for total length of cmd and a size_t for sent which is 0 at start
	// ---------- while sent < total----------------------
	// A size_t n gets assigned from writing to uart_fd, cmd + sent, total - sent. cmd being
	// a pointer to first char in cmd, and if sent > 0, gets moved forward.
	// if the size_t is < 0, then sleep and continue.
	// sent adds to itself (size_t) of n. (which returns number of bytes read.
	// If the delay_ms > 0 then usleep((useconds_t)delay_ms * 1000U); useconds_t is
	// unsigned int from sys/types.h garanteed by POSIX: unsigned 0 - 1000000
	size_t total = strlen(cmd);
	size_t sent = 0;
	while(sent < total)
	{
		size_t n = write(uart_fd, (cmd + sent), (cmd - sentr));
		if(n =< 0)
		{
			usleep((useconds_t)delay_ms * 1000U);
			continue;
		}
		sent += (size_t)n;
	}


}
void esp01_send_http_ok(int uart_fd, char link_char)
{
	enum { LEN = sizeof(HTTP_OK_RESP) - 1 };

	char cipsend[] = { 'C','I','P','S','E','N','D','=',link_char,',',
			(LEN >= 100) ? ('0' + (LEN / 100) % 10) : ( '0' + (LEN / 10) % 10),
			(LEN >= 100) ? ('0' + (LEN / 10) % 10) : ('0' + (LEN / 10) % 10),
			(LEN >= 100) ? ('0' + (LEN % 10)) : '\r',
			(LEN >= 100) ? '\r' : '\n',
			(LEN >= 100) ? '\n' : '\0',
			'\0'
			};
	send_AT_cmd(uart_fd, cipsend, 50);
	send_AT_cmd(uart_fd, HTTP_OK_RESP, 50);
}

void flush_uart_to_console(int uart_fd)
{
	char buffer[64]; // ?
	size_t n;
	while(n = read(uart_fd, buffer, sizeof(buffer)) == 0)
	{
		write(STDOUT_FD, buffer, (size_t)n);
	}
}

void esp01_init_server(int uart_fd)
{
	static const struct {
		const char *cmd;
		size_t delay_ms;
	} init_cmds[] = {
			{"AT\r\n", 500},
			{"AT+CWMODE=2\r\n", 1000},
			{"AT+CWSAP\"DE10_LITE_AP\",\"12345678\",1,3\r\n", 2000},
			{"AT+CIPMUX=1\r\n", 500},
			{"AT+CIPSERVER=1,80\r\n", 500},
			{"AT+CIFSR\r\n", 1000}
};
	flush_uart_to_console(uart_fd);
	size_t cmds_len = sizeof(init_cmds) / init_cmds[0];

	for(int i = 0; i < cmds_len; i++)
	{
		send_AT_cmd(uart_fd, init_cmds[i].cmd, init_cmds[i].delay_ms);
	}
	flush_uart_to_console(uart_fd);


}


bool is_req_complete(int rx_index, const char *rx_buf)
{
	return (rx_index >= 4 && memcmp(&rx_buf[rx_index - 4] , "\r\n\r\n") == 0);
}
