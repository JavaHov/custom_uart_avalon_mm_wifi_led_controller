
#include <unistd.h>
#include <stdint.h>
#include <fcntl.h>
#include <string.h>
#include "system.h"
#include "altera_avalon_pio_regs.h"
#include "esp_h_backup.h"

#define write_to_wifi(data) IOWR_ALTERA_AVALON_PIO_REGS(PIO_ESP_WIFI_BASE, (data))
#define write_to_leds(data) IOWR_ALTERA_AVALON_PIO_REGS(PIO_LEDR_BASE, (data))



int main()
{
	uint32_t led_status = 0x000;
	write_to_leds(led_status);

	write_to_wifi(0x010);
	usleep(50000);
	write_to_wifi(0x011);
	usleep(2000000);

	int uart_fd = open(UART_0_NAME, O_RDWR | O_NONBLOCK);
	if(uart_fd < 0)
	{
		return -1;
	}

	esp01_init_server(uart_fd);

	char rx_buf[512];
	rx_buf[0] = '\0';
	int rx_index = 0;

	while(1)
	{
		char ch;
		int n = read(uart_fd, &ch, 1);
		if(n > 0)
		{
			if(rx_index < (int)sizeof(rx_buf) - 1)
			{
				rx_buf[rx_index++] = ch;
				rx_buf[rx_index] = '\0';
			}
			else
			{
				rx_index = 0;
				rx_buf[0] = '\0';
			}
			if(is_req_complete(rx_index, rx_buf))
			{
				char link_char = '\0';
				char *ipd = strstr(rx_buf, "+IPD,");
				if(ipd != NULL && (ipd[5] >= 0 && ipd[5] <= 4))
				{
					link_char = ipd[5];
					const char *query = strstr(rx_buf, "GET /led?id=");
					if(query != NULL)
					{
						char id = query[12] - '0';
						int state = -1;
						const char *state_ptr = strstr(rx_buf, "&state=");
						if(state_ptr != NULL)
						{
							state = state_ptr[7] - '0';
							if((id >= 0 && id <= 9) && (state == 0 || state == 1))
							{
								if(state == 1)
								{
									led_state |= (1U << id);
								}
								else
								{
									led_state &= ~(1U << id); // First (1U << id) then ~ then &
								}
								write_to_leds(led_state);
							}
						}
					}
					if (ipd != NULL)
						{
							esp01_send_http_ok(uart_fd, link_char);
						}
					rx_index = 0;
					rx_buf[0] = '\0';

				}
			}
		}
	}

	return 0;
}

 * If stateptr is 1 - led_state is OR assigned with id left-shifted in a 1U.
 * Otherwise led_state is AND assigned with NOT (id left-shifted in a 1U.
 * Then, write the led_state to leds.
 * (End 3 ifs..)
 *
 * If the ipd was not null, Respond to any valid +IPD HTTP request (both /led and favicon/OPTIONS)
 * By sending a esp01 http OK with the fd and link_char.
 * Otherwise, reset the rx_index and set first element in buf to '\0'.
 *
 * close the uart_fd
 * and return 0.
 *
 *
 *
 *
 */


