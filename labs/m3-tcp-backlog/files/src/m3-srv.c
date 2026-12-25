// SPDX-License-Identifier: Apache-2.0
// Serial TCP server: accept, reply "ok", 3 ms of work, close.
#include <arpa/inet.h>
#include <errno.h>
#include <poll.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/socket.h>
#include <time.h>
#include <unistd.h>

#define CONF "/etc/m3/srv.conf"
#define COUNT "/run/m3/accepted"
#define ADDR "10.0.3.2"
#define PORT 8080
#define WORK_NS 3000000L

static long long now_ms(void)
{
	struct timespec t;
	clock_gettime(CLOCK_MONOTONIC, &t);
	return t.tv_sec * 1000LL + t.tv_nsec / 1000000;
}

static int read_backlog(void)
{
	FILE *f = fopen(CONF, "r");
	char line[128];
	int n = -1;

	if (!f)
		return -1;
	while (fgets(line, sizeof line, f))
		sscanf(line, " backlog = %d", &n);
	fclose(f);
	return n;
}

static void publish(long total)
{
	FILE *f = fopen(COUNT ".tmp", "w");

	if (!f)
		return;
	fprintf(f, "accepted=%ld\n", total);
	fclose(f);
	rename(COUNT ".tmp", COUNT);
}

int main(void)
{
	struct sockaddr_in sa = { .sin_family = AF_INET, .sin_port = htons(PORT) };
	struct timespec work = { 0, WORK_NS }, backoff = { 0, 10000000L };
	int backlog = read_backlog(), one = 1, ls;
	long total = 0;
	long long last = 0;

	if (backlog < 0) {
		fprintf(stderr, "m3-srv: no backlog=<n> in %s\n", CONF);
		return 1;
	}
	signal(SIGPIPE, SIG_IGN);
	inet_pton(AF_INET, ADDR, &sa.sin_addr);
	ls = socket(AF_INET, SOCK_STREAM | SOCK_NONBLOCK, 0);
	setsockopt(ls, SOL_SOCKET, SO_REUSEADDR, &one, sizeof one);
	if (ls < 0 || bind(ls, (struct sockaddr *)&sa, sizeof sa) || listen(ls, backlog)) {
		perror("m3-srv");
		return 1;
	}
	fprintf(stderr, "m3-srv: listening on %s:%d backlog=%d\n", ADDR, PORT, backlog);
	publish(0);
	for (;;) {
		struct pollfd p = { .fd = ls, .events = POLLIN };
		int c;

		poll(&p, 1, 100);
		c = accept(ls, NULL, NULL);
		if (c >= 0) {
			if (write(c, "ok\n", 3) != 3)
				perror("m3-srv: write");
			nanosleep(&work, NULL);
			close(c);
			total++;
		} else if (errno != EAGAIN && errno != ECONNABORTED) {
			perror("m3-srv: accept");
			nanosleep(&backoff, NULL);
		}
		if (now_ms() - last >= 100) {
			publish(total);
			last = now_ms();
		}
	}
}
