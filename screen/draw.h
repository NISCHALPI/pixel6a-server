// Drawing for one 1080x2400 picture. Every shape has smooth edges.
#pragma once
#include <stdint.h>
enum { W = 1080, H = 2400 };
enum { MEDIUM, SEMIBOLD };
enum { LEFT, CENTER, RIGHT };
#define JAY 0x3d8bff
#define SKY 0x9cc9ff
#define BREAST 0xe6edf6
#define SLATE 0xa9b8cc
#define WING 0x2a4570
#define ACORN 0xe0a458
#define CORAL 0xff6f61
typedef struct { char s[96]; float x0, x1, y0, y1; } Box;
extern Box boxes[128]; extern int nboxes, keep_boxes;   // where text was drawn, for the overlap test
extern float alpha;                                      // applies to everything but the background
void draw_init(void);
void draw_target(uint32_t *px, int stride);
void dusk(double ms);
void rect(float x, float y, float w, float h, uint32_t c);
void bar(float cx, float cy, float dx, float dy, float len, float wide, uint32_t c, float a);  // centre, direction
void disc(float cx, float cy, float r, uint32_t c);
void ring(float cx, float cy, float r, float wide, float from, float sweep, uint32_t c, float a);  // sweep >= 2 pi: whole
void text(const char *s, float x, float y, float size, uint32_t c, int weight, int align, float max);
void bowl(float cx, float cy, float p, float shine);
void black(void);
