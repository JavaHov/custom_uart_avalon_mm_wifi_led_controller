#include <unistd.h>
#include <string.h>
#include "esp01.h"

// Compile-time constant string so sizeof() gives the exact length at compile time
static const char HTTP_OK_RESP[] =
    "HTTP/1.1 200 OK\r\n"
    "Access-Control-Allow-Origin: *\r\n"
    "Content-Length: 2\r\n"
    "Connection: close\r\n\r\n"
    "OK";

bool is_req_complete(int rx_index, const char *rx_buf)
{
    return (rx_index >= 4 &&
            memcmp(&rx_buf[rx_index - 4], "\r\n\r\n", 4) == 0);
}

void send_AT_cmd(int uart_fd, const char *command, int delay_ms)
{
    size_t total = strlen(command);
    size_t sent = 0;

    while (sent < total)
    {
        ssize_t n = write(uart_fd, command + sent, total - sent);
        if (n <= 0)
        {
            usleep(1000); // Wait 1ms if TX FIFO is full or temporarily unavailable
            continue;
        }
        sent += (size_t)n;
    }

    if (delay_ms > 0)
    {
        usleep((useconds_t)delay_ms * 1000U);
    }
}

void esp01_send_http_ok(int uart_fd, char link_char)
{
    enum { LEN = sizeof(HTTP_OK_RESP) - 1 };

    // Automatically splits LEN (up to 999) into ASCII digits at compile time
    char cipsend[] = {
        'A','T','+','C','I','P','S','E','N','D','=',
        link_char, ',',
        (LEN >= 100) ? ('0' + (LEN / 100) % 10) : ('0' + (LEN / 10) % 10), // 123 -> 1 % 10 -> 1 || 12
        (LEN >= 100) ? ('0' + (LEN / 10) % 10)  : ('0' + (LEN % 10)),
        (LEN >= 100) ? ('0' + (LEN % 10))       : '\r',
        (LEN >= 100) ? '\r'                     : '\n',
        (LEN >= 100) ? '\n'                     : '\0',
        '\0'
    };

    send_AT_cmd(uart_fd, cipsend, 50);
    send_AT_cmd(uart_fd, HTTP_OK_RESP, 50);
}


void flush_uart_to_console(int fd)
{
    char buf[64];
    ssize_t n;
    while ((n = read(fd, buf, sizeof(buf))) > 0)
    {
        write(STDOUT_FILENO, buf, (size_t)n);
    }
}

void esp01_init_server(int uart_fd)
{
    static const struct {
        const char *cmd;
        int delay_ms;
    } init_cmds[] = {
        { "AT\r\n", 500 },
        { "AT+CWMODE=2\r\n", 1000 },
        { "AT+CWSAP=\"DE10_LITE_AP\",\"12345678\",1,3\r\n", 2000 },
        { "AT+CIPMUX=1\r\n", 500 },
        { "AT+CIPSERVER=1,80\r\n", 500 },
        { "AT+CIFSR\r\n", 1000 }
    };
	flush_uart_to_console(uart_fd);
	size_t cmds_len = sizeof(init_cmds) / sizeof(init_cmds[0]);

	for(int i = 0; i < cmds_len; i++)
	{
		send_AT_cmd(uart_fd, init_cmds[i].cmd, init_cmds[i].delay_ms);
	}
	flush_uart_to_console(uart_fd);
}
