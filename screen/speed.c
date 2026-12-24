// Measures how fast each core sends pictures to the display.
#define _GNU_SOURCE
#include "display.h"
#include <drm/drm.h>
#include <drm/drm_mode.h>
#include <fcntl.h>
#include <sched.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <unistd.h>
static Display d;
static double part(int h, int w) {
	struct drm_clip_rect r = { 0, 0, w, h };
	struct drm_mode_fb_dirty_cmd c = { .fb_id = d.fb, .num_clips = 1, .clips_ptr = (uintptr_t)&r };
	double best = 1; for (int i = 0; i < 8; i++) { double t = now_s(); ioctl(d.fd, DRM_IOCTL_MODE_DIRTYFB, &c); t = now_s() - t; if (t < best) best = t; }
	return best * 1e3;
}
int main(void) {
	const char *e = display_open(&d); if (e) { puts(e); return 1; }
	uint32_t *b = malloc(SW * SH * 4); memset(b, 1, SW * SH * 4);
	for (int c = 0; c < 8; c++) {
		cpu_set_t s; CPU_ZERO(&s); CPU_SET(c, &s); sched_setaffinity(0, sizeof s, &s);
		usleep(1000);
		double t = now_s(); volatile unsigned x = 1; for (int i = 0; i < 20000000; i++) x = x * 3; double cpu = now_s() - t;
		t = now_s(); memset(d.px, 0, (size_t)d.stride * SH * 4); double fill = now_s() - t;
		t = now_s(); memcpy(d.px, b, (size_t)d.stride * SH * 4); double cp = now_s() - t;
		printf("cpu%d loop %.0f ms, fill %.2f, copy %.2f, send full %.2f, half %.2f, quarter %.2f, 1 row %.3f, half width %.2f\n", c, cpu * 1e3, fill * 1e3, cp * 1e3, part(SH, SW), part(SH / 2, SW), part(SH / 4, SW), part(1, SW), part(SH, SW / 2));
	}
	return 0;
}
