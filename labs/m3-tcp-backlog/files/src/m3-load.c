// SPDX-License-Identifier: Apache-2.0
// Load: every second a burst of N connects; one log line per finished burst.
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
#define SLOTS 5
#define PERIOD_MS 1000
#define TIMEOUT_MS 3000
#define SLOW_MS 900
#define LOG "/run/m3/load.log"
#define BURSTS "/run/m3/bursts"

struct burst {
	int used, pending, ok, slow, fail;
	long long start;
	int fd[N];
};

static struct burst b[SLOTS];
static long total;

static long long now_ms(void)
{
	struct timespec t;
	clock_gettime(CLOCK_MONOTONIC, &t);
	return t.tv_sec * 1000LL + t.tv_nsec / 1000000;
}

static void finish(struct burst *u)
{
	FILE *f = fopen(LOG, "a");

	if (f) {
		fprintf(f, "ts=%ld sent=%d ok=%d slow=%d fail=%d\n",
			(long)time(NULL), N, u->ok, u->slow, u->fail);
		fclose(f);
	}
	total++;
	f = fopen(BURSTS ".tmp", "w");
	if (f) {
		fprintf(f, "bursts=%ld\n", total);
		fclose(f);
		rename(BURSTS ".tmp", BURSTS);
	}
	u->used = 0;
}

static void done(struct burst *u, int i, int *counter)
{
	close(u->fd[i]);
	u->fd[i] = -1;
	(*counter)++;
	u->pending--;
}

static void start_burst(const struct sockaddr_in *sa)
{
	struct burst *u = NULL;

	for (int s = 0; s < SLOTS && !u; s++)
		if (!b[s].used)
			u = &b[s];
	if (!u)
		return;
	memset(u, 0, sizeof *u);
	u->used = 1;
	u->pending = N;
	u->start = now_ms();
	for (int i = 0; i < N; i++) {
		u->fd[i] = socket(AF_INET, SOCK_STREAM | SOCK_NONBLOCK, 0);
		if (u->fd[i] < 0 ||
		    (connect(u->fd[i], (const struct sockaddr *)sa, sizeof *sa) && errno != EINPROGRESS))
			done(u, i, &u->fail);
	}
}

int main(void)
{
	struct sockaddr_in sa = { .sin_family = AF_INET, .sin_port = htons(PORT) };
	long long next;

	signal(SIGPIPE, SIG_IGN);
	inet_pton(AF_INET, ADDR, &sa.sin_addr);
	next = now_ms();
	for (;;) {
		struct pollfd p[SLOTS * N];
		struct burst *own[SLOTS * N];
		int idx[SLOTS * N], n = 0;
		long long t = now_ms(), wait;

		if (t >= next) {
			start_burst(&sa);
			next += PERIOD_MS;
			if (next <= t)
				next = t + PERIOD_MS;
		}
		wait = next - now_ms();
		for (int s = 0; s < SLOTS; s++) {
			if (!b[s].used)
				continue;
			for (int i = 0; i < N; i++) {
				if (b[s].fd[i] < 0)
					continue;
				p[n].fd = b[s].fd[i];
				p[n].events = POLLIN;
				own[n] = &b[s];
				idx[n++] = i;
			}
		}
		poll(p, n, wait < 0 ? 0 : wait > 50 ? 50 : (int)wait);
		t = now_ms();
		for (int k = 0; k < n; k++) {
			struct burst *u = own[k];
			char buf[8];

			if (!p[k].revents)
				continue;
			if (read(p[k].fd, buf, sizeof buf) >= 2 && !strncmp(buf, "ok", 2))
				done(u, idx[k], t - u->start >= SLOW_MS ? &u->slow : &u->ok);
			else
				done(u, idx[k], &u->fail);
		}
		for (int s = 0; s < SLOTS; s++) {
			struct burst *u = &b[s];

			if (!u->used)
				continue;
			if (t - u->start >= TIMEOUT_MS)
				for (int i = 0; i < N; i++)
					if (u->fd[i] >= 0)
						done(u, i, &u->fail);
			if (!u->pending)
				finish(u);
		}
	}
}
