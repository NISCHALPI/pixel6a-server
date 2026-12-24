// The Kintsu screens. The status-screen service sends plain "key=value" lines; this draws them.
#pragma once
typedef struct { char name[64]; int signal, mine, slot, seen; float r; } Net;
typedef struct { char a[32], b[64]; int tone; } Row;
typedef struct {
	enum { OFF, HOME, NETWORKS, SYSTEM, MENU, FIRST, BOOT } view;
	int after;                       // the view that follows once start-up has played
	double entered, hold, menu_end;  // seconds
	char clock[8], date[48];         // empty: the real time
	float battery, memory, cpu, disk, shown[4], load[61];
	char battery_text[16]; int battery_tone, charging, alarm;
	char usb[64], usb_note[64], wifi[64], wifi_note[64]; int wifi_ok;
	char title[64], detail[96]; int tone;
	Net nets[6]; int nnets, more, online;
	Row rows[9]; int nrows;
	char charge[32], charge_note[48], note[64];
	char step[48]; float boot, cap; double boot_t;
} State;
extern State ui;
void ui_init(void);
void ui_line(char *line, double now);   // one "key=value"
void ui_draw(double now);
int ui_view(const char *name);
