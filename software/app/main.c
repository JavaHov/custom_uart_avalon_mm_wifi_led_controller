#include <unistd.h>
#include <stdint.h>
#include <string.h>
#include <fcntl.h>
#include "system.h"
#include "altera_avalon_pio_regs.h"
#include "esp01.h"

#define pio_led_write(data) IOWR_ALTERA_AVALON_PIO_DATA(PIO_LEDR_BASE, (data))
#define pio_wifi_write(data) IOWR_ALTERA_AVALON_PIO_DATA(PIO_ESP_WIFI_BASE, (data))

int main()
{
	uint32_t led_state = 0x000;
	pio_led_write(led_state);

	pio_wifi_write(0x2);
	usleep(50000);

	pio_wifi_write(0x3);
	usleep(2000000);

	int uart_fd = open(OL_UART_0_NAME, O_RDWR | O_NONBLOCK);

	if (uart_fd < 0)
	{
		return -1;
	}

	esp01_init_server(uart_fd);

	char rx_buf[512];
	int rx_index = 0;
	rx_buf[0] = '\0';

	// --------- go into while(1) ---------------------------------------------
	while (1)
	{
		char ch;
		int n = read(uart_fd, &ch, 1);

		if (n > 0)
		{
			if (rx_index < (int)sizeof(rx_buf) - 1)
			{
				rx_buf[rx_index++] = ch;
				rx_buf[rx_index] = '\0';
			}
			else
			{
				// Buffer overflow guard: reset if a huge/malformed packet arrives
				rx_index = 0;
				rx_buf[0] = '\0';
			}

			// Wait until the full HTTP request finishes (\r\n\r\n)
			if (is_req_complete(rx_index, rx_buf))
			{
				// Extract single-digit link-id from "+IPD,<link>,"
				char link_char = '0';
				char *ipd = strstr(rx_buf, "+IPD,");
				if (ipd != NULL && ipd[5] >= '0' && ipd[5] <= '4')
				{
					link_char = ipd[5];
				}

				const char *query = strstr(rx_buf, "GET /led?id=");
				if (query != NULL)
				{
					char id = query[12] - '0';
					int state = -1;

					char *state_ptr = strstr(query, "&state=");
					if (state_ptr != NULL)
					{
						state = state_ptr[7] - '0';

						if (id >= 0 && id <= 9 && (state == 0 || state == 1))
						{
							if (state == 1)
							{
								led_state |= (1U << id);
							}
							else
							{
								led_state &= ~(1U << id);
							}
							pio_led_write(led_state);
						}
					}
				}

				//Respond to any valid +IPD HTTP request (both /led and favicon/OPTIONS)
				if (ipd != NULL)
					{
					    esp01_send_http_ok(uart_fd, link_char);
					}

				// Reset buffer for the next incoming packet
				rx_index = 0;
				rx_buf[0] = '\0';
			}
		}
	}

	close(uart_fd);
	return 0;
}
