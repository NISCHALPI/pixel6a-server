// pixel-screen: draws the phone's screen. Takes "key=value" lines from a pipe.
//   pixel-screen PIPE [--boot] [--panel-on]    on the phone
//   pixel-screen --bench                       times every screen
//   pixel-screen --picture OUT.ppm FILE SECONDS    one picture, anywhere, from lines in FILE
#define _GNU_SOURCE
#include "display.h"
#include "draw.h"
#include "ui.h"
#include <errno.h>
#include <fcntl.h>
#include <poll.h>
#include <sched.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <sys/resource.h>
#include <sys/stat.h>
#include <unistd.h>
static volatile sig_atomic_t stop;
static void on_stop(int s) { (void)s; stop = 1; }

static int picture(const char *out, const char *in, double at) {
	static uint32_t px[W * H]; char l[512]; FILE *f = fopen(in, "r"); if (!f) return 1;
	draw_init(); draw_target(px, W); ui_init(); keep_boxes = 1;
	while (fgets(l, sizeof l, f)) { l[strcspn(l, "\n")] = 0; ui_line(l, 100); }
	fclose(f);
	for (double t = 0; t <= at; t += 1 / 60.) ui_draw(100 + t);
	if (!(f = fopen(out, "w"))) return 1;
	fprintf(f, "P6 %d %d 255\n", W, H);
	for (int i = 0; i < W * H; i++) { putc(px[i] >> 16, f); putc(px[i] >> 8, f); putc(px[i], f); }
	return fclose(f);
}
// How long each screen takes to draw, in ordinary memory: median and worst of 120 pictures
static int by_size(const void *a, const void *b) { double x = *(double *)a - *(double *)b; return (x > 0) - (x < 0); }
static int bench(void) {
	uint32_t *px = calloc(W * H, 4); static double t[120]; char l[64];
	cpu_set_t fast; CPU_ZERO(&fast); for (int i = 4; i < 8; i++) CPU_SET(i, &fast); sched_setaffinity(0, sizeof fast, &fast);
	draw_init(); draw_target(px, W); ui_init();
	const char *v[] = { "home", "networks", "system", "menu", "first", "boot" };
	for (int k = 0; k < 6; k++) {
		for (int i = 0; i < 8; i++) { snprintf(l, sizeof l, i ? i < 7 ? "net=%d\t0\tNetwork" : "step=1 Ready" : "nets=0", 90 - i * 9); if (i != 7 || k == 5) ui_line(l, 100); }
		snprintf(l, sizeof l, "view=%s", v[k]); ui_line(l, 100);
		for (int i = 0; i < 120; i++) { double a = now_s(); ui_draw(100 + i / 24.); t[i] = now_s() - a; }
		qsort(t, 120, sizeof *t, by_size); printf("%-9s %.1f ms, worst %.1f\n", v[k], t[60] * 1e3, t[119] * 1e3);
	}
	double a = now_s(); for (int i = 0; i < 100; i++) dusk(i * 100); printf("%-9s %.1f ms\n", "waves", (now_s() - a) * 10);
	return 0;
}
// The bootloader leaves the panel's frame trigger masked. One register, one known change, only on this board.
static void panel_on(void) {
	char board[32] = ""; int f = open("/proc/device-tree/compatible", O_RDONLY);
	if (f < 0 || read(f, board, 31) < 0 || strcmp(board, "google,gs101-bluejay")) return;
	close(f);
	if ((f = open("/dev/mem", O_RDWR | O_SYNC | O_CLOEXEC)) < 0) return;
	volatile uint32_t *r = mmap(0, 4096, PROT_READ | PROT_WRITE, MAP_SHARED, f, 0x1c300000);
	if (r != MAP_FAILED) { if (r[0] == 0x06010000 && r[0x30 / 4] == 0x3070) r[0x30 / 4] = 0x3061; munmap((void *)r, 4096); }
	close(f);
}
static void lines(int fd, double now) {
	static char b[8192]; static size_t n; ssize_t k;
	while ((k = read(fd, b + n, sizeof b - 1 - n)) > 0) {
		n += k; b[n] = 0; char *s = b, *e;
		while ((e = strchr(s, '\n'))) { *e = 0; ui_line(s, now); s = e + 1; }
		n -= s - b; memmove(b, s, n); if (n >= sizeof b - 1) n = 0;
	}
}
int main(int n, char **a) {
	if (n == 5 && !strcmp(a[1], "--picture")) return picture(a[2], a[3], atof(a[4]));
	if (n == 2 && !strcmp(a[1], "--bench")) return bench();
	if (n < 2 || a[1][0] == '-') { fprintf(stderr, "usage: pixel-screen PIPE [--boot] [--panel-on]\n"); return 2; }
	int start = 0; for (int i = 2; i < n; i++) { if (!strcmp(a[i], "--boot")) start = 1; if (!strcmp(a[i], "--panel-on")) panel_on(); }
	signal(SIGTERM, on_stop); signal(SIGINT, on_stop); signal(SIGPIPE, SIG_IGN);
	// Sending 4 to 8 ms after a refresh starts showed no tearing on a real 6a; 0 ms did (tear.c, 2026-12-23)
	const double offset = .006, latest = .009;
	cpu_set_t fast; CPU_ZERO(&fast); for (int i = 4; i < 8; i++) CPU_SET(i, &fast); sched_setaffinity(0, sizeof fast, &fast);
	setpriority(PRIO_PROCESS, 0, -10);
	if (mkfifo(a[1], 0600) && errno != EEXIST) { perror(a[1]); return 1; }
	int in = open(a[1], O_RDWR | O_NONBLOCK | O_CLOEXEC); if (in < 0) { perror(a[1]); return 1; }   // read-write: never sees "no writer"
	static Display d; const char *e = display_open(&d); if (e) { fprintf(stderr, "display: %s: %s\n", e, strerror(errno)); return 1; }
	draw_init(); draw_target(d.px, d.stride); ui_init();
	char l[64];
	if (start) { strcpy(l, "step=.3 Checking the battery"); ui_line(l, now_s()); strcpy(l, "view=boot"); ui_line(l, now_s()); }
	int dark = 0, frames = 0, late = 0; uint32_t prev = 0; double worst_draw = 0, worst_send = 0, sum_draw = 0, sum_send = 0;
	while (!stop) {
		lines(in, now_s());
		if (ui.view == OFF) {
			if (!dark) {
				ui_draw(0); display_wait(&d, offset); if (display_send(&d)) return 1;
				dark = 1; if (frames) fprintf(stderr, "%d frames, %d late, draw %.1f ms (worst %.1f), send %.1f ms (worst %.1f)\n", frames, late, sum_draw / frames * 1e3, worst_draw * 1e3, sum_send / frames * 1e3, worst_send * 1e3);
				frames = late = 0; worst_draw = worst_send = sum_draw = sum_send = 0; prev = 0;
			}
			struct pollfd p = { in, POLLIN, 0 }; poll(&p, 1, -1); d.last = 0; continue;
		}
		dark = 0;
		display_wait(&d, 0);                       // a refresh starts now
		double t = now_s();
		ui_draw(d.last + offset); double dr = now_s() - t;
		if (now_s() > d.last + latest) display_wait(&d, offset);   // too slow: better late than torn
		else sleep_until(d.last + offset);
		if (display_send(&d)) { perror("send"); return 1; }
		if (prev && d.count - prev > 1 && d.count - prev < 1000) late += d.count - prev - 1;
		prev = d.count; frames++; sum_draw += dr; sum_send += d.sent; if (dr > worst_draw) worst_draw = dr; if (d.sent > worst_send) worst_send = d.sent;
	}
	if (frames) fprintf(stderr, "%d frames, %d late, draw %.1f ms (worst %.1f), send %.1f ms (worst %.1f)\n", frames, late, sum_draw / frames * 1e3, worst_draw * 1e3, sum_send / frames * 1e3, worst_send * 1e3);
	display_close(&d); return 0;
}
