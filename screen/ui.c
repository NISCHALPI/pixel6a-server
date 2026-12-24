#include "ui.h"
#include "draw.h"
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#define PI 3.14159265f
enum { HX = 540, HY = 62, EDGE = 578 };       // the camera, and how far the rings reach: nothing below y 640
enum { PWR = 745, UP = 945, DOWN = 1130 };    // beside the real buttons
State ui;
static const uint32_t tones[] = { BREAST, SLATE, ACORN, CORAL, JAY };
static float clamp1(float v) { return !(v > 0) ? 0 : v > 1 ? 1 : v; }   // also turns "not a number" into 0
static int tone_of(const char *v) { return (unsigned)atoi(v) % 5; }
static int percent(const char *v) { int n = atoi(v); return n < 0 ? 0 : n > 100 ? 100 : n; }
static float ease(float p) { p = 1 - clamp1(p); return 1 - p * p * p; }
static float mix(float a, float b, float p) { return a + (b - a) * p; }
static float ring_r(int i) { return 230 + i * 105; }

static const char *names[] = { "off", "home", "networks", "system", "menu", "first", "boot" };
int ui_view(const char *n) { for (int i = 0; i < 7; i++) if (!strcmp(n, names[i])) return i; return -1; }
void ui_init(void) { memset(&ui, 0, sizeof ui); strcpy(ui.battery_text, "?"); strcpy(ui.charge, "Charge"); for (int i = 0; i < 61; i++) ui.load[i] = .02f; }

#define SET(f) snprintf(ui.f, sizeof ui.f, "%s", v)
void ui_line(char *l, double now) {
	char *v = strchr(l, '='); if (!v) return; *v++ = 0;
	if (!strcmp(l, "view")) {
		int n = ui_view(v); if (n < 0) return;
		if (n == BOOT) { ui.boot = 0; ui.boot_t = now; if (!ui.cap) ui.cap = .3f; }
		ui.view = n; ui.after = 0; ui.entered = now; ui.note[0] = 0;
		if (n == MENU) ui.menu_end = now + 10;
	} else if (!strcmp(l, "after")) { int n = ui_view(v); if (n < 0) return; if (ui.view == BOOT) ui.after = n; else { ui.view = n; ui.entered = now; } }
	else if (!strcmp(l, "hold")) ui.hold = atoi(v) ? now : 0;
	else if (!strcmp(l, "menu_left")) ui.menu_end = now + atof(v);
	else if (!strcmp(l, "note")) SET(note);
	else if (!strcmp(l, "clock")) SET(clock);
	else if (!strcmp(l, "date")) SET(date);
	else if (!strcmp(l, "battery")) ui.battery = clamp1(atof(v));
	else if (!strcmp(l, "battery_text")) SET(battery_text);
	else if (!strcmp(l, "battery_tone")) ui.battery_tone = tone_of(v);
	else if (!strcmp(l, "charging")) ui.charging = atoi(v);
	else if (!strcmp(l, "alarm")) ui.alarm = atoi(v);
	else if (!strcmp(l, "memory")) ui.memory = clamp1(atof(v));
	else if (!strcmp(l, "disk")) ui.disk = clamp1(atof(v));
	else if (!strcmp(l, "cpu")) { ui.cpu = clamp1(atof(v)); memmove(ui.load, ui.load + 1, 60 * sizeof *ui.load); ui.load[60] = ui.cpu; }
	else if (!strcmp(l, "usb")) SET(usb);
	else if (!strcmp(l, "usb_note")) SET(usb_note);
	else if (!strcmp(l, "wifi")) SET(wifi);
	else if (!strcmp(l, "wifi_note")) SET(wifi_note);
	else if (!strcmp(l, "wifi_ok")) ui.wifi_ok = atoi(v);
	else if (!strcmp(l, "title")) SET(title);
	else if (!strcmp(l, "detail")) SET(detail);
	else if (!strcmp(l, "tone")) ui.tone = tone_of(v);
	else if (!strcmp(l, "charge")) SET(charge);
	else if (!strcmp(l, "charge_note")) SET(charge_note);
	else if (!strcmp(l, "online")) ui.online = atoi(v);
	else if (!strcmp(l, "step")) { char *t = strchr(v, ' '); if (t) { *t++ = 0; float c = clamp1(atof(v)); if (c > ui.cap) ui.cap = c; v = t; SET(step); } }
	else if (!strcmp(l, "nets")) { ui.nnets = 0; ui.more = atoi(v); }
	else if (!strcmp(l, "net") && ui.nnets < 6) {   // signal, connected, name, by tabs
		char *a = strchr(v, '\t'), *b = a ? strchr(a + 1, '\t') : 0; if (!b) return;
		Net *n = ui.nets + ui.nnets++; n->signal = percent(v); n->mine = atoi(a + 1); snprintf(n->name, sizeof n->name, "%s", b + 1);
	} else if (!strcmp(l, "rows")) ui.nrows = 0;
	else if (!strcmp(l, "row") && ui.nrows < 9) {    // tone, label, value, by tabs
		char *a = strchr(v, '\t'), *b = a ? strchr(a + 1, '\t') : 0; if (!b) return; *b = 0;
		Row *r = ui.rows + ui.nrows++; r->tone = tone_of(v); snprintf(r->a, sizeof r->a, "%s", a + 1); snprintf(r->b, sizeof r->b, "%s", b + 1);
	}
}

// A barred arc under the camera, like a jay's feather. Bars run left to right
static void feather(float r, float th, float fill, uint32_t col, float shift, float a) {
	int n = floorf(PI * .86f * r / 25); float step = PI * .86f / n;
	for (int i = 0; i < n; i++) {
		float an = PI * .93f - (i + .5f) * step, l = th; int lit = (float)i / n < fill;
		if (shift > 0 && lit) l = th * (.62f + .38f * cosf(((float)i / n * 7 - shift) * 2 * PI));
		float c = cosf(an), s = sinf(an); bar(HX + c * r, HY + s * r, c, s, l, 13, lit ? col : WING, a);
	}
}
static void hint(int y, const char *a, const char *b) { text(a, 1036, y, 42, BREAST, SEMIBOLD, RIGHT, 0); if (b) text(b, 1036, y + 46, 34, SLATE, MEDIUM, RIGHT, 0); }
static void hints(void) { hint(PWR, "Screen off", "Hold for menu"); hint(UP, "Back", 0); hint(DOWN, "Next", 0); }
static void dots(int page) {
	for (int i = 0; i < 3; i++) for (int k = 0; k < (i == page ? 6 : 3); k++) rect(440 + i * 75 + (i > page ? 25 : 0) + k * 11, 2290, 6, 34, i == page ? JAY : WING);
}
static void clock_text(char *t, size_t nt, char *d, size_t nd) {
	time_t s = time(0); struct tm m; localtime_r(&s, &m);
	if (*ui.clock) snprintf(t, nt, "%s", ui.clock); else strftime(t, nt, "%H:%M", &m);
	char w[12], mo[12]; strftime(w, sizeof w, "%A", &m); strftime(mo, sizeof mo, "%B", &m);
	if (*ui.date) snprintf(d, nd, "%s", ui.date); else snprintf(d, nd, "%s %d %s", w, m.tm_mday, mo);
}
static void home(float p, double now) {
	const char *label[] = { "Battery", "Memory", "Processor", "Storage" };
	for (int i = 0; i < 4; i++) {
		uint32_t col = i ? SKY : ui.charging ? ACORN : ui.battery_tone ? tones[ui.battery_tone] : JAY; char s[48];
		if (i) snprintf(s, sizeof s, "%s  %d%%", label[i], (int)(ui.shown[i] * 100 + .5f)); else snprintf(s, sizeof s, "Battery  %s", ui.battery_text);
		feather(ring_r(i), 44, ui.shown[i] * ease((p - i * .09f) / .8f), col, !i && ui.charging ? fmod(now / 2.6, 1) + .001f : 0, 1);
		text(s, HX, HY + ring_r(i) + 62, 38, !i && col != JAY ? col : BREAST, MEDIUM, CENTER, 0);
	}
	alpha = ease(p * 1.4f);
	char t[8], d[48]; clock_text(t, sizeof t, d, sizeof d);
	text(t, 64, 945, 232, BREAST, SEMIBOLD, LEFT, 0); text(d, 72, 1015, 46, SLATE, MEDIUM, LEFT, 700); hints();
	text("Log in from your computer", 72, 1290, 46, SLATE, MEDIUM, LEFT, 0);
	text(ui.usb, 72, 1385, 92, BREAST, SEMIBOLD, LEFT, 936); text(ui.usb_note, 72, 1440, 44, JAY, MEDIUM, LEFT, 936);
	text(ui.wifi, 72, 1585, 92, ui.wifi_ok ? BREAST : SLATE, SEMIBOLD, LEFT, 936); text(ui.wifi_note, 72, 1640, 44, ui.wifi_ok ? JAY : ACORN, MEDIUM, LEFT, 936);
	if (ui.alarm) { rect(0, 1830, W, 250, CORAL); text(ui.title, 72, 1945, 92, 0, SEMIBOLD, LEFT, 936); text(ui.detail, 72, 2015, 48, 0, MEDIUM, LEFT, 936); }
	else { text(ui.title, 72, 1920, 56, tones[ui.tone], SEMIBOLD, LEFT, 936); text(ui.detail, 72, 1980, 44, SLATE, MEDIUM, LEFT, 936); }
	alpha = 1;
}
// Dots keep their direction while a network is listed, so they only move nearer or further.
static void radar(float p) {
	static const float angle[] = { 1.75f, .95f, 2.35f, 1.25f, .55f, 2.1f }; static Net old[6];
	int used = 0;
	for (int i = 0; i < ui.nnets; i++) { Net *n = ui.nets + i; n->slot = -1; for (int k = 0; k < 6; k++) if (old[k].seen && !(used >> k & 1) && !strcmp(old[k].name, n->name)) { n->slot = k; n->r = old[k].r; used |= 1 << k; break; } }
	for (int i = 0; i < ui.nnets; i++) { Net *n = ui.nets + i; if (n->slot < 0) for (int k = 0; k < 6; k++) if (!(used >> k & 1)) { n->slot = k; n->r = 0; used |= 1 << k; break; } }
	memset(old, 0, sizeof old);
	for (int i = 0; i < ui.nnets; i++) {
		Net *n = ui.nets + i; float r = 120 + (100 - n->signal) / 100.f * (EDGE - 154), a = angle[n->slot];
		n->r = n->r > 0 ? n->r + (r - n->r) * .06f : r;
		float R = mix(60, n->r, ease((p - n->slot * .06f) / .7f)); int me = n->mine && ui.online;
		disc(HX + cosf(a) * R, HY + sinf(a) * R, me ? 30 : 15 + n->signal / 14.f, me ? JAY : SKY);
		old[n->slot] = *n; old[n->slot].seen = 1;
	}
}
static void networks(float p, double now) {
	for (int i = 0; i < 4; i++) feather(ring_r(i), mix(44, 12, ease(p)), 0, WING, 0, 1);
	float q = fmod(now - ui.entered, 3.2) / 3.2f; ring(HX, HY, 60 + q * (EDGE - 66), 6, 0, 7, JAY, (1 - q) * .8f);
	radar(p); alpha = ease(p * 1.4f);
	text("Networks nearby", 72, 810, 84, BREAST, SEMIBOLD, LEFT, 0); text("Closer to the camera is stronger", 72, 870, 44, SLATE, MEDIUM, LEFT, 0); hints();
	if (!ui.nnets) text("Looking for networks", 72, 1290, 60, SKY, MEDIUM, LEFT, 0);
	for (int i = 0; i < ui.nnets; i++) {
		Net *n = ui.nets + i; int y = 1270 + i * 122, me = n->mine && ui.online;
		text(n->name, 72, y, 60, me ? BREAST : SKY, me ? SEMIBOLD : MEDIUM, LEFT, 585); if (me) text("Connected", 72, y + 42, 36, JAY, MEDIUM, LEFT, 0);
		for (int k = 0; k < 14; k++) rect(690 + k * 23, y - 42, 13, 46, k < n->signal / 100.f * 14 ? me ? JAY : SKY : WING);
	}
	if (ui.more) { char s[32]; snprintf(s, sizeof s, "and %d more", ui.more); text(s, 72, 2000, 44, SLATE, MEDIUM, LEFT, 0); }
	text("To join one, log in and run: pixel wifi", 72, 2090, 44, ACORN, MEDIUM, LEFT, 936); alpha = 1;
}
static void system_page(float p) {
	float e = ease(p);
	for (int i = 0; i < 61; i++) { float a = PI * .93f - (i + .5f) * PI * .86f / 61, l = 24 + ui.load[i] * e * (EDGE - 174), c = cosf(a), s = sinf(a); bar(HX + c * (150 + l / 2), HY + s * (150 + l / 2), c, s, l, 12, i > 54 ? JAY : SKY, .25f + .75f * i / 60); }
	alpha = ease(p * 1.4f); char t[32]; snprintf(t, sizeof t, "%d%% busy", (int)(ui.cpu * 100 + .5f));
	text(t, 72, 810, 84, BREAST, SEMIBOLD, LEFT, 0); text("The last minute, newest on the right", 72, 870, 44, SLATE, MEDIUM, LEFT, 0); hints();
	for (int i = 0; i < ui.nrows; i++) { int y = 1280 + i * 100; text(ui.rows[i].a, 72, y, 48, SLATE, MEDIUM, LEFT, 340); text(ui.rows[i].b, 1008, y, 54, tones[ui.rows[i].tone], SEMIBOLD, RIGHT, 570); }
	alpha = 1;
}
static void first(float p) {
	for (int i = 0; i < 4; i++) feather(ring_r(i), 44, ease((p - i * .1f) / .9f), i % 2 ? SKY : JAY, 0, .35f + .16f * i);
	alpha = ease(p * 1.4f);
	text("Your server is ready", 72, 850, 84, BREAST, SEMIBOLD, LEFT, 0); text("Three steps to log in", 72, 915, 46, SLATE, MEDIUM, LEFT, 0);
	const char *a[] = { "Plug into your computer", ui.usb, "Choose your own password" }, *b[] = { "A USB cable that carries data", "Type this in a terminal", "You are asked at the first login" };
	for (int i = 0; i < 3; i++) { int y = 1270 + i * 230; char n[2] = { '1' + i, 0 }; text(n, 72, y + 22, 130, JAY, SEMIBOLD, LEFT, 0); text(a[i], 180, y - 18, 66, BREAST, SEMIBOLD, LEFT, 828); text(b[i], 180, y + 38, 44, SLATE, MEDIUM, LEFT, 828); }
	text("Passwords only work over the cable.", 72, 2040, 44, ACORN, MEDIUM, LEFT, 936); alpha = 1;
}
// Start-up: runs at the designed speed, but never past the step the phone has really reached.
static void boot(double now) {
	float dt = clamp1(now - ui.boot_t), left = ui.cap - ui.boot; ui.boot_t = now;
	ui.boot += dt * fminf(1 / 4.6f, ui.cap >= 1 ? 1 : fmaxf(0, left)); if (ui.boot > ui.cap) ui.boot = ui.cap;
	float p = ui.boot, age = now - ui.entered;
	bowl(HX, 1080 + sinf(age / 1.1f) * 9 + 60 * (1 - ease(p * 2.2f)), p / .78f, ease(1 - fabsf(p - .8f) / .1f));
	for (int i = 0; i < 4; i++) { float e = ease((p - .7f - i * .05f) / .2f); if (e > 0) feather(mix(90, ring_r(i), e), mix(120, 44, e), e, i % 2 ? SKY : JAY, 0, 1); }
	alpha = ease((p - .62f) / .2f); text("Kintsu", HX, 1640, 200, BREAST, SEMIBOLD, CENTER, 0);
	alpha = ease(age); text(ui.step, HX, 1900, 54, SLATE, MEDIUM, CENTER, 936); alpha = 1;
}
static void button(int y, const char *a, const char *b, uint32_t c) { rect(1062, y - 60, 18, 110, c); text(a, 1024, y - 4, 66, c, SEMIBOLD, RIGHT, 500); text(b, 1024, y + 44, 40, SLATE, MEDIUM, RIGHT, 500); }
static void menu(float p, double now) {
	float e = ease(p * 1.6f); for (int i = 0; i < 4; i++) feather(ring_r(i), mix(44, 20, e), 0, WING, 0, 1);
	alpha = e; text("Menu", 72, 850, 150, BREAST, SEMIBOLD, LEFT, 420); text("Press a button on the right", 72, 925, 46, SLATE, MEDIUM, LEFT, 0);
	button(PWR, "Cancel", "", BREAST); button(UP, ui.charge, ui.charge_note, ACORN); button(DOWN, "Shut down", "", CORAL);
	float left = clamp1((ui.menu_end - now) / 10); rect(72, 1330, 936, 14, WING); rect(72, 1330, 936 * left, 14, JAY);
	text("Closes by itself", 72, 1400, 44, SLATE, MEDIUM, LEFT, 0); alpha = 1;
}
void ui_draw(double now) {
	if (ui.view == OFF) { black(); return; }
	float want[] = { ui.battery, ui.memory, ui.cpu, ui.disk }; for (int i = 0; i < 4; i++) ui.shown[i] += (want[i] - ui.shown[i]) * .08f;
	if (ui.view == BOOT && ui.after && ui.boot >= 1) { ui.view = ui.after; ui.after = 0; ui.entered = now; }
	nboxes = 0; alpha = 1; dusk(now * 1000);
	float p = (now - ui.entered) / .9;
	if (*ui.note) text(ui.note, HX, 1250, 84, BREAST, SEMIBOLD, CENTER, 936);
	else switch (ui.view) {
		case HOME: home(p, now); break;
		case NETWORKS: networks(p, now); break;
		case SYSTEM: system_page(p); break;
		case MENU: menu(p, now); break;
		case FIRST: first(p); break;
		case BOOT: boot(now); break;
		default: break;
	}
	if (!*ui.note && ui.view >= HOME && ui.view <= SYSTEM) dots(ui.view - HOME);
	if (ui.hold && ui.view != MENU) { float q = clamp1((now - ui.hold - .18) / .82); ring(HX, HY, 72, 16, -PI / 2, q * 2 * PI, BREAST, 1); }
}
