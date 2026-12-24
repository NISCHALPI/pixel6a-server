// Draws every screen in every situation, many times during its animation, and checks that no text
// touches other text, leaves the screen, or enters the rings' area. Built with memory checking on.
#include "../screen/ui.c"
static uint32_t px[W * H];
static int pictures, texts, bad;
static void feed(const char *s) { char b[4096]; snprintf(b, sizeof b, "%s", s); for (char *l = strtok(b, "\n"); l; l = strtok(0, "\n")) ui_line(l, 100); }
static void check(const char *what, double t) {
	pictures++; texts += nboxes;
	int inside = ui.view == HOME && !*ui.note;     // the ring labels
	for (int i = 0; i < nboxes; i++) {
		Box *a = boxes + i; const char *why = 0;
		if (a->x0 < 40 || a->x1 > 1040 || a->y0 < 0 || a->y1 > H - 40) why = "leaves the screen";
		if (a->y0 < 690 && !(inside && i < 4)) why = "is in the rings' area";
		if (ui.view == NETWORKS && a->y0 > 1150 && a->y1 < 1960 && a->x1 > 680) why = "touches the signal bars";
		if (ui.alarm && inside && a->y1 > 1810 && (a->y0 < 1830 || a->y1 > 2080)) why = "leaves the alarm band";
		if (why && bad++ < 10) printf("FAIL %s at %.2f s: \"%s\" %s\n", what, t, a->s, why);
		for (int k = 0; k < i; k++) { Box *b = boxes + k; if (a->x0 < b->x1 + 4 && b->x0 < a->x1 + 4 && a->y0 < b->y1 && b->y0 < a->y1 && bad++ < 10) printf("FAIL %s at %.2f s: \"%s\" touches \"%s\"\n", what, t, a->s, b->s); }
	}
	if (ui.view != BOOT && !*ui.note) for (int y = 648; y < 690; y++) for (int x = 0; x < (ui.view == MENU ? 1060 : W); x++) { if (inside && x > boxes[3].x0 - 2 && x < boxes[3].x1 + 2) continue; uint32_t c = px[y * W + x]; if ((c >> 16) + (c >> 8 & 255) + (c & 255) > 200) { if (bad++ < 10) printf("FAIL %s: something bright between rings and text at %d,%d\n", what, x, y); return; } }
}
static void play(const char *what, double secs, double step) { for (double t = 0; t <= secs; t += step) { ui_draw(100 + t); check(what, t); } }
#define NET "nets=99\nnet=100\t1\tWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWW\nnet=100\t0\tWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWW\nnet=50\t0\tCaf\xc3\xa9 \xe6\x97\xa5\xe6\x9c\xac \xf0\x9f\x98\x80 net\nnet=0\t0\t\xff\xfe\xc3\nnet=1\t0\ta\nnet=99\t0\tgjpqy ggggggggggggggggggggggggg\n"
#define LONG "battery=1\nbattery_text=100%\nmemory=1\ncpu=1\ndisk=1\nclock=00:00\ndate=Wednesday 30 September\nusb=ssh pixel@172.16.42.1\nusb_note=once a USB cable is plugged in\nwifi=ssh pixel@192.168.188.188\nwifi_ok=1\nonline=1\nwifi_note=on WWWWWWWWWWWWWWWWWWWWWWWWWWWW, with your key\ntitle=Charging slowly, 180 minutes left\ndetail=Stay near the phone until it stops\ncharging=1\ntone=2\ncharge=Stop charging\ncharge_note=180 minutes left\n" NET \
	"rows=\nrow=3\tBattery\t-10.5 \xc2\xb0""C, 4.00 V\nrow=0\tProcessor\t8 cores, load 100.00\nrow=0\tRunning for\t1000 days, 23 hours\nrow=0\tPeople logged in\tNobody\nrow=0\tStorage\t116 of 116 GB used\nrow=0\tMemory\t5.7 of 5.7 GB used\nrow=0\tWi-Fi since start\t9999.9 GB in, 9999.9 GB out\nrow=0\tServices\t12 failed\nrow=0\tSystem\tDebian 13.12, Linux 7.13\n"
int main(void) {
	const char *views[] = { "home", "networks", "system", "menu", "first" };
	const struct { const char *name, *set; } situations[] = {
		{ "nothing known yet", "" },
		{ "longest texts", LONG },
		{ "no Wi-Fi", LONG "wifi=No Wi-Fi yet\nwifi_ok=0\nonline=0\nwifi_note=Log in over USB, then run: pixel wifi\nnets=0\ntitle=Battery resting\ndetail=Running from USB power\ntone=0\ncharging=0\ncharge=Charge\ncharge_note=For 60 minutes\n" },
		{ "alarm", LONG "alarm=1\nbattery_tone=3\nbattery_text=100 \xc2\xb0""C\ntitle=Unplug the phone now\ndetail=The battery temperature cannot be read.\n" },
		{ "battery low", LONG "battery=0\ntitle=Battery nearly empty\ndetail=Services are stopped. Keep the cable in.\ntone=3\n" } };
	draw_init(); draw_target(px, W); keep_boxes = 1; char what[96], l[128];
	for (unsigned s = 0; s < sizeof situations / sizeof *situations; s++) for (int v = 0; v < 5; v++) {
		ui_init(); feed(situations[s].set); snprintf(l, sizeof l, "view=%s\nhold=%d", views[v], v == 0); feed(l);
		snprintf(what, sizeof what, "%s, %s", views[v], situations[s].name); play(what, 1.2, .1);
	}
	const char *fixed[] = { "Plug in the cable first", "Not safe to charge now", "Charging stopped", "Charging for 60 minutes", "Could not change charging", "Unplug to shut down", "Not shutting down", "Could not shut down", "Shutting down", "One moment" };
	for (unsigned i = 0; i < sizeof fixed / sizeof *fixed; i++) { ui_init(); snprintf(l, sizeof l, "view=home\nnote=%s", fixed[i]); feed(l); play(fixed[i], .1, .1); if (strstr(boxes[0].s, "\xe2\x80\xa6") && bad++ < 10) printf("FAIL \"%s\" is cut off\n", fixed[i]); }
	ui_init(); feed(LONG "step=1 Starting the server\nview=boot\nafter=home"); play("start-up", 7, .1);
	if (ui.view != HOME) { bad++; puts("FAIL start-up does not reach home"); }
	ui_init(); feed("step=.3 Opening storage\nview=boot"); play("start-up, waiting", 6, .2);
	if (ui.view != BOOT || ui.boot > .3f) { bad++; puts("FAIL start-up ran ahead"); }
	// nonsense must not crash it
	feed("=\nview=\nview=zzz\nnet\nnet=\nnet=5\nnet=5\t1\nrow=9\ta\tb\nrow=\t\t\ntone=-7\nbattery=nan\ncpu=inf\nstep=\nstep=x\nmemory=-5\nbattery_tone=-3\nrow=-4\ta\tb"); feed("view=home"); play("nonsense", .5, .1);
	printf("%s %d pictures, %d texts, %d problems\n", bad ? "FAIL" : "ok  ", pictures, texts, bad);
	return bad > 0;
}
