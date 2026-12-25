// SPDX-License-Identifier: Apache-2.0
// Probe: one burst of N connects; prints how many got no "ok" within 900 ms.
#include <arpa/inet.h>
#include <errno.h>
#include <poll.h>
#include <signal.h>
#include <stdio.h>
#include <string.h>
#include <sys/socket.h>
#include <time.h>
#include <unistd.h>

#define ADDR "10.0.3.2"
#define PORT 8080
#define N 64
#define LIMIT_MS 900

static long long now_ms(void)
{
	struct timespec t;
	clock_gettime(CLOCK_MONOTONIC, &t);
	return t.tv_sec * 1000LL + t.tv_nsec / 1000000;
}

int main(void)
{
	struct sockaddr_in sa = { .sin_family = AF_INET, .sin_port = htons(PORT) };
	struct pollfd p[N];
	int pending = 0, ok = 0;
	long long end;

	signal(SIGPIPE, SIG_IGN);
	inet_pton(AF_INET, ADDR, &sa.sin_addr);
	end = now_ms() + LIMIT_MS;
	for (int i = 0; i < N; i++) {
		p[i].events = POLLIN;
		p[i].fd = socket(AF_INET, SOCK_STREAM | SOCK_NONBLOCK, 0);
		if (p[i].fd < 0) {
			perror("m3-probe: socket");
			return 1;
		}
		if (connect(p[i].fd, (const struct sockaddr *)&sa, sizeof sa) && errno != EINPROGRESS) {
			close(p[i].fd);
			p[i].fd = -1;
			continue;
		}
		pending++;
	}
	while (pending) {
		long long left = end - now_ms();

		if (left <= 0 || poll(p, N, (int)left) < 0)
			break;
		for (int i = 0; i < N; i++) {
			char buf[8];

			if (p[i].fd < 0 || !p[i].revents)
				continue;
			if (read(p[i].fd, buf, sizeof buf) >= 2 && !strncmp(buf, "ok", 2) && now_ms() < end)
				ok++;
			close(p[i].fd);
			p[i].fd = -1;
			pending--;
		}
	}
	printf("%d\n", N - ok);
	return 0;
}
