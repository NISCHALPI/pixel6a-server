#define _GNU_SOURCE
#include "display.h"
#include <drm/drm.h>
#include <drm/drm_mode.h>
#include <errno.h>
#include <fcntl.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/mman.h>
#include <time.h>
#include <unistd.h>

double now_s(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec + t.tv_nsec * 1e-9; }
void sleep_until(double t) {
	struct timespec s = { (time_t)t, (long)((t - (time_t)t) * 1e9) };
	while (clock_nanosleep(CLOCK_MONOTONIC, TIMER_ABSTIME, &s, 0) == EINTR) ;
}
static int ctl(int fd, unsigned long r, void *a) { int e; do e = ioctl(fd, r, a); while (e < 0 && (errno == EINTR || errno == EAGAIN)); return e; }

// The panel's frame counter (DECON0). Only ever read, and only on the board it was checked on.
static void open_counter(Display *d) {
	char board[32] = "";
	int f = open("/proc/device-tree/compatible", O_RDONLY);
	if (f >= 0) { if (read(f, board, 31) < 0) board[0] = 0; close(f); }
	d->regs = 0;
	if (strcmp(board, "google,gs101-bluejay")) return;
	if ((d->mem = open("/dev/mem", O_RDONLY | O_SYNC | O_CLOEXEC)) < 0) return;
	void *m = mmap(0, 4096, PROT_READ, MAP_SHARED, d->mem, 0x1c300000);
	if (m == MAP_FAILED) return;
	d->regs = m;
	if (d->regs[0] != 0x06010000) d->regs = 0;
}

const char *display_open(Display *d) {
	memset(d, 0, sizeof *d);
	d->period = 1 / 59.86;
	if ((d->fd = open("/dev/dri/card0", O_RDWR | O_CLOEXEC)) < 0) return "no display device";
	uint32_t conn[4], crtc[4];
	struct drm_mode_card_res res = { .connector_id_ptr = (uintptr_t)conn, .crtc_id_ptr = (uintptr_t)crtc, .count_connectors = 4, .count_crtcs = 4 };
	if (ctl(d->fd, DRM_IOCTL_MODE_GETRESOURCES, &res) || !res.count_connectors || !res.count_crtcs) return "no screen found";
	d->conn = conn[0]; d->crtc = crtc[0];
	struct drm_mode_modeinfo modes[64];
	struct drm_mode_get_connector c = { .connector_id = d->conn, .modes_ptr = (uintptr_t)modes, .count_modes = 64 };
	if (ctl(d->fd, DRM_IOCTL_MODE_GETCONNECTOR, &c) || !c.count_modes || c.count_modes > 64) return "no screen mode";
	if (modes[0].hdisplay != SW || modes[0].vdisplay != SH) return "unexpected screen size";
	struct drm_mode_create_dumb b = { .width = SW, .height = SH, .bpp = 32 };
	if (ctl(d->fd, DRM_IOCTL_MODE_CREATE_DUMB, &b)) return "no picture memory";
	struct drm_mode_fb_cmd fb = { .width = SW, .height = SH, .pitch = b.pitch, .bpp = 32, .depth = 24, .handle = b.handle };
	if (ctl(d->fd, DRM_IOCTL_MODE_ADDFB, &fb)) return "picture not accepted";
	struct drm_mode_map_dumb m = { .handle = b.handle };
	if (ctl(d->fd, DRM_IOCTL_MODE_MAP_DUMB, &m)) return "picture memory not mapped";
	d->px = mmap(0, b.size, PROT_READ | PROT_WRITE, MAP_SHARED, d->fd, m.offset);
	if (d->px == MAP_FAILED) return "picture memory not mapped";
	d->handle = b.handle; d->fb = fb.fb_id; d->stride = b.pitch / 4;
	memset(d->px, 0, b.size);
	struct drm_mode_crtc s = { .crtc_id = d->crtc, .fb_id = d->fb, .set_connectors_ptr = (uintptr_t)&d->conn, .count_connectors = 1, .mode = modes[0], .mode_valid = 1 };
	if (ctl(d->fd, DRM_IOCTL_MODE_SETCRTC, &s)) return "screen is in use";
	open_counter(d);
	return 0;
}

// Sleeps to just before the next frame is due, then watches the counter for the exact moment.
void display_wait(Display *d, double offset) {
	double t = now_s();
	if (d->regs) {
		if (d->last) {
			double next = d->last + d->period * (1 + (int)((t + 0.0004 - d->last) / d->period));
			sleep_until(next - 0.0006);
		}
		uint32_t c = d->regs[1];
		double give_up = now_s() + 0.05;
		while (d->regs[1] == c && (t = now_s()) < give_up) usleep(40);
		if (d->regs[1] != c) d->count = d->regs[1];
		d->last = now_s();
	} else {
		d->last = d->last && t - d->last < 0.1 ? d->last + d->period : t;
	}
	if (offset > 0 || !d->regs) sleep_until(d->last + offset);
}

int display_send(Display *d) {
	double t = now_s();
	struct drm_clip_rect all = { 0, 0, SW, SH };
	struct drm_mode_fb_dirty_cmd c = { .fb_id = d->fb, .num_clips = 1, .clips_ptr = (uintptr_t)&all };
	int e = ctl(d->fd, DRM_IOCTL_MODE_DIRTYFB, &c);
	d->sent = now_s() - t;
	return e;
}

void display_close(Display *d) { if (d->fd > 0) close(d->fd); d->fd = -1; }
