// The phone's display: one shared picture, sent whole, timed to the panel.
#pragma once
#include <stdint.h>
enum { SW = 1080, SH = 2400 };
typedef struct {
	int fd, mem, stride;             // stride in pixels
	uint32_t fb, crtc, conn, handle;
	uint32_t *px;                    // the picture to draw into
	volatile uint32_t *regs;         // display controller, read only
	double period, last;             // measured frame length and last frame start, seconds
	uint32_t count;
	double sent;                     // how long the last send took
} Display;
double now_s(void);
void sleep_until(double t);
const char *display_open(Display *d);    // NULL, or what went wrong
void display_wait(Display *d, double offset);  // until `offset` seconds after a new panel frame starts
int display_send(Display *d);
void display_close(Display *d);
