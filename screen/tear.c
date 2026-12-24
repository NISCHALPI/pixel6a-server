// Tearing test: moving bars, shown with different timings. The big number says which one is on.
#include "display.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
static Display d;
static void box(int x, int y, int w, int h, uint32_t c) {
	for (int j = y; j < y + h; j++) for (int i = x < 0 ? 0 : x; i < x + w && i < SW; i++) d.px[j * d.stride + i] = c;
}
static void digit(int n) {
	static const char seg[] = { 0x3f, 0x06, 0x5b, 0x4f, 0x66, 0x6d, 0x7d };
	int x = 410, y = 950, s = seg[n], t = 46; uint32_t c = 0xffffff;
	box(x - 50, y - 50, 360, 600, 0);
	if (s & 1) box(x, y, 260, t, c);
	if (s & 2) box(x + 214, y, t, 250, c);
	if (s & 4) box(x + 214, y + 250, t, 250, c);
	if (s & 8) box(x, y + 454, 260, t, c);
	if (s & 16) box(x, y + 250, t, 250, c);
	if (s & 32) box(x, y, t, 250, c);
	if (s & 64) box(x, y + 227, 260, t, c);
}
static int cmp(const void *a, const void *b) { double x = *(double *)a - *(double *)b; return (x > 0) - (x < 0); }
int main(int n, char **a) {
	double secs = n > 1 ? atof(a[1]) : 7;
	const char *e = display_open(&d);
	if (e) { perror(e); return 1; }
	printf("counter %s\n", d.regs ? "found" : "NOT found");
	static const double off[] = { -1, 0, .004, .008, .012 };
	static double send[4000], draw[4000];
	for (int k = 0; k < 5; k++) {
		int f = 0; uint32_t c0 = 0, late = 0, prev = 0;
		double end = now_s() + secs, tick = now_s();
		for (; now_s() < end && f < 4000; f++) {
			double t = now_s();
			int pos = f * 14 % 270;
			for (int i = 0; i < SW; i++) d.px[i] = (i + 270 - pos) % 270 < 90 ? 0x3d8bff : 0x071226;
			for (int j = 1; j < SH; j++) memcpy(d.px + j * d.stride, d.px, SW * 4);
			digit(k + 1);
			draw[f] = now_s() - t;
			if (off[k] < 0) { tick += 1 / 57.3; sleep_until(tick); }
			else {
				display_wait(&d, off[k]);
				if (f) late += d.count - prev - 1; else c0 = d.count;
				prev = d.count;
			}
			if (display_send(&d)) { perror("send"); return 1; }
			send[f] = d.sent;
		}
		qsort(send, f, sizeof *send, cmp); qsort(draw, f, sizeof *draw, cmp);
		printf("%d: offset %5.1f ms, %d frames, %u missed, send median %.2f p99 %.2f max %.2f ms, draw median %.2f max %.2f ms\n",
			k + 1, off[k] * 1e3, f, late, send[f / 2] * 1e3, send[f * 99 / 100] * 1e3, send[f - 1] * 1e3, draw[f / 2] * 1e3, draw[f - 1] * 1e3);
		(void)c0;
	}
	display_close(&d);
	return 0;
}
