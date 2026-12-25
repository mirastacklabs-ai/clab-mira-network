// SPDX-License-Identifier: Apache-2.0
#include <arpa/inet.h>
#include <netinet/in.h>
#include <stdio.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <time.h>
#include <unistd.h>

#define INTERVAL_NS 50000000L
#define HEARTBEAT "/run/m6/leak"

int main(void)
{
	struct sockaddr_in to = {.sin_family = AF_INET, .sin_port = htons(5140)};
	struct timespec next, now;
	unsigned long sent = 0;

	inet_pton(AF_INET, "10.0.2.1", &to.sin_addr);
	mkdir("/run/m6", 0755);
	clock_gettime(CLOCK_MONOTONIC, &next);
	for (;;) {
		int fd = socket(AF_INET, SOCK_DGRAM, 0);

		if (fd >= 0) {
			if (sendto(fd, "t\n", 2, 0, (struct sockaddr *)&to, sizeof(to)) == 2)
				sent++;
			close(fd);
		}
		FILE *f = fopen(HEARTBEAT ".tmp", "w");

		if (f) {
			fprintf(f, "sent=%lu\n", sent);
			fclose(f);
			rename(HEARTBEAT ".tmp", HEARTBEAT);
		}
		next.tv_nsec += INTERVAL_NS;
		if (next.tv_nsec >= 1000000000L) {
			next.tv_nsec -= 1000000000L;
			next.tv_sec++;
		}
		/* more than 1 s late: drop the backlog instead of bursting */
		clock_gettime(CLOCK_MONOTONIC, &now);
		if (now.tv_sec - next.tv_sec > 1 ||
		    (now.tv_sec - next.tv_sec == 1 && now.tv_nsec > next.tv_nsec))
			next = now;
		clock_nanosleep(CLOCK_MONOTONIC, TIMER_ABSTIME, &next, NULL);
	}
}
