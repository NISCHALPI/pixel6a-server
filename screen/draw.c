#include "draw.h"
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#define STB_TRUETYPE_IMPLEMENTATION
#define STBTT_STATIC
#include <stb_truetype.h>
#define STB_IMAGE_IMPLEMENTATION
#define STB_IMAGE_STATIC
#define STBI_ONLY_PNG
#define STBI_NO_STDIO
#include <stb_image.h>
extern const unsigned char f_medium[], f_semibold[], p_bowl[], p_bowl_end[], p_gold[], p_gold_end[], p_shine[], p_shine_end[], p_when[], p_when_end[];   // assets.S

Box boxes[128]; int nboxes, keep_boxes;
float alpha = 1;
static uint32_t *px; static int stride;
static inline float clampf(float v, float a, float b) { return v < a ? a : v > b ? b : v; }
static inline uint32_t over(uint32_t d, uint32_t s, uint32_t a) {   // a: 0..256
	uint32_t b = 256 - a;
	return ((((s & 0xff00ff) * a + (d & 0xff00ff) * b) >> 8) & 0xff00ff) | ((((s >> 8 & 0xff) * a + (d >> 8 & 0xff) * b)) & 0xff00);
}
void draw_target(uint32_t *p, int s) { px = p; stride = s; }
void black(void) { for (int y = 0; y < H; y++) memset(px + y * stride, 0, W * 4); }

// ---- background: a colour for every row and set of waves, worked out once
static uint32_t (*tone)[H][4];
static float wave_add[4][H][3];
static void background_init(void) {
	static const float top[] = { 10, 28, 61 }, mid[] = { 7, 18, 38 }, low[] = { 6, 48, 58 };
	static const float col[4][4] = { { 28, 96, 150, .20f }, { 20, 128, 128, .18f }, { 50, 90, 180, .16f }, { 18, 120, 110, .16f } };
	static const float dither[4][4] = { { 0, 8, 2, 10 }, { 12, 4, 14, 6 }, { 3, 11, 1, 9 }, { 15, 7, 13, 5 } };
	for (int i = 0; i < 4; i++) for (int y = 0; y < H; y++) {
		float a = 1250 + i * 220, b = 2000 + i * 150, p = clampf((y + .5f - a) / (b - a), 0, 1);
		static const float from[] = { 30, 110, 170, 0 }, to[] = { 10, 60, 90, 0 };
		const float *u = p < .55f ? from : col[i], *v = p < .55f ? col[i] : to;
		float f = p < .55f ? p / .55f : (p - .55f) / .45f, al = u[3] + (v[3] - u[3]) * f;
		for (int k = 0; k < 3; k++) wave_add[i][y][k] = (u[k] + (v[k] - u[k]) * f) * al;
	}
	tone = malloc(16 * sizeof *tone);
	for (int m = 0; m < 16; m++) for (int y = 0; y < H; y++) for (int x = 0; x < 4; x++) {
		float f = (y + .5f) / H, d = (dither[y & 3][x] + .5f) / 16; uint32_t c = 0;
		for (int k = 0; k < 3; k++) {
			float v = f < .5f ? top[k] + (mid[k] - top[k]) * f * 2 : mid[k] + (low[k] - mid[k]) * (f * 2 - 1);
			for (int i = 0; i < 4; i++) if (m >> i & 1) v += wave_add[i][y][k];
			c = c << 8 | (uint32_t)clampf(v + d, 0, 255);
		}
		tone[m][y][x] = c;
	}
}
// Each wave is less steep than 45 degrees, so between two columns its edge crosses at most one row.
void dusk(double ms) {
	static struct { short x, next; unsigned char wave; } ev[4 * W + 4];
	static short first[H], last[H], row[4][W]; static float part[4][W];
	memset(first, -1, sizeof first);
	int n = 0;
	unsigned at0[4];
	for (int i = 0; i < 4; i++) {
		double p1 = ms / (5200 + i * 900) + i * 1.9, p2 = -ms / (7000 - i * 600);
		p1 = fmod(p1, 2 * M_PI); p2 = fmod(p2, 2 * M_PI);
		for (int x = 0; x < W; x++) {
			float f = 1500 + i * 200 + 110 * sinf(x / 310.f + (float)p1) + 55 * sinf(x / 140.f + (float)p2);
			int r = (int)f; row[i][x] = r; part[i][x] = r + 1 - f;    // row r is partly covered, rows below fully
		}
		at0[i] = row[i][0];
	}
	for (int x = 1; x < W; x++) for (int i = 0; i < 4; i++) {
		int a = row[i][x - 1], b = row[i][x];
		for (int y = (a < b ? a : b) + 1; y <= (a > b ? a : b); y++) {
			if (n >= 4 * W) break;
			ev[n].x = x; ev[n].wave = i; ev[n].next = -1;
			if (first[y] < 0) first[y] = n; else ev[last[y]].next = n;
			last[y] = n++;
		}
	}
	for (int y = 0; y < H; y++) {
		unsigned m = 0; uint32_t *p = px + y * stride; int x = 0;
		for (int i = 0; i < 4; i++) m |= (unsigned)(y > (int)at0[i]) << i;
		for (int e = first[y];; e = ev[e].next) {
			int end = e < 0 ? W : ev[e].x; const uint32_t *t = tone[m][y];
			for (; x < end && x & 3; x++) p[x] = t[x & 3];
			for (; x + 4 <= end; x += 4) memcpy(p + x, t, 16);
			for (; x < end; x++) p[x] = t[x & 3];
			if (e < 0) break;
			m ^= 1u << ev[e].wave;
		}
	}
	for (int i = 0; i < 4; i++) for (int x = 0; x < W; x++) {
		int y = row[i][x]; uint32_t *p = px + y * stride + x; float a = part[i][x]; const float *g = wave_add[i][y];
		*p += (uint32_t)(g[0] * a) << 16 | (uint32_t)(g[1] * a) << 8 | (uint32_t)(g[2] * a);
	}
}

// ---- shapes
static inline void dab(int x, int y, uint32_t c, float a) { uint32_t *p = px + y * stride + x; *p = over(*p, c, (uint32_t)(a * 256 + .5f)); }
void bar(float cx, float cy, float dx, float dy, float len, float wide, uint32_t c, float a) {
	float hl = len / 2 + .5f, hw = wide / 2 + .5f, ex = fabsf(dx) * hl + fabsf(dy) * hw, ey = fabsf(dy) * hl + fabsf(dx) * hw;
	int y0 = fmaxf(0, floorf(cy - ey)), y1 = fminf(H - 1, ceilf(cy + ey)), x0 = fmaxf(0, floorf(cx - ex)), x1 = fminf(W - 1, ceilf(cx + ex));
	a *= alpha;
	if (a <= 0 || len <= 0) return;
	for (int y = y0; y <= y1; y++) {
		float vy = y + .5f - cy;
		for (int x = x0; x <= x1; x++) {
			float vx = x + .5f - cx, u = hl - fabsf(vx * dx + vy * dy), v = hw - fabsf(vy * dx - vx * dy);
			if (u <= 0 || v <= 0) continue;
			dab(x, y, c, (u < 1 ? u : 1) * (v < 1 ? v : 1) * a);
		}
	}
}
void rect(float x, float y, float w, float h, uint32_t c) {
	if (w <= 0 || h <= 0) return;
	int x0 = fmaxf(0, floorf(x)), x1 = fminf(W, ceilf(x + w)), y0 = fmaxf(0, floorf(y)), y1 = fminf(H, ceilf(y + h));
	for (int j = y0; j < y1; j++) for (int i = x0; i < x1; i++) {
		float a = (fminf(i + 1, x + w) - fmaxf(i, x)) * (fminf(j + 1, y + h) - fmaxf(j, y)) * alpha;
		if (a > 0) dab(i, j, c, a);
	}
}
void disc(float cx, float cy, float r, uint32_t c) {
	for (int y = fmaxf(0, floorf(cy - r - 1)); y <= fminf(H - 1, cy + r + 1); y++) for (int x = fmaxf(0, floorf(cx - r - 1)); x <= fminf(W - 1, cx + r + 1); x++) {
		float d = r + .5f - hypotf(x + .5f - cx, y + .5f - cy);
		if (d > 0) dab(x, y, c, fminf(d, 1) * alpha);
	}
}
void ring(float cx, float cy, float r, float wide, float from, float sweep, uint32_t c, float a) {
	float out = r + wide / 2 + .5f, in = fmaxf(0, r - wide / 2 - .5f); a *= alpha;
	if (a <= 0 || sweep <= 0) return;
	for (int y = fmaxf(0, floorf(cy - out)); y <= fminf(H - 1, cy + out); y++) {
		float dy = y + .5f - cy, xo = sqrtf(fmaxf(0, out * out - dy * dy)), xi = sqrtf(fmaxf(0, in * in - dy * dy));
		for (int side = 0; side < 2; side++) {
			int x0 = side ? ceilf(cx + xi) - 1 : floorf(cx - xo), x1 = side ? ceilf(cx + xo) : floorf(cx - xi) + 1;
			if (side && x0 <= floorf(cx - xi) + 1) x0 = floorf(cx - xi) + 2;
			for (int x = x0 < 0 ? 0 : x0; x <= x1 && x < W; x++) {
				float dx = x + .5f - cx, d = wide / 2 + .5f - fabsf(sqrtf(dx * dx + dy * dy) - r);
				if (d <= 0) continue;
				if (sweep < 6.283f) { float q = atan2f(dy, dx) - from; while (q < 0) q += 2 * (float)M_PI; if (q > sweep) continue; }
				dab(x, y, c, fminf(d, 1) * a);
			}
		}
	}
}

// ---- text
static stbtt_fontinfo font[2];
typedef struct { int key[4]; short w, h, ox, oy; unsigned char *bits; } Glyph;
static Glyph cache[1024]; static int cached;
static const Glyph *glyph(int f, float size, int g, int sub) {
	int key[4] = { f + 1, (int)(size * 8 + .5f), g, sub };
	unsigned h = key[1] * 31u + g * 2654435761u + sub * 97u + f * 7u; h ^= h >> 15;
	for (unsigned i = h & 1023;; i = (i + 1) & 1023) {
		Glyph *q = cache + i;
		if (!memcmp(q->key, key, sizeof key)) return q;
		if (q->key[0]) continue;
		if (cached > 800) { for (int k = 0; k < 1024; k++) free(cache[k].bits); memset(cache, 0, sizeof cache); cached = 0; q = cache + (h & 1023); }
		float s = stbtt_ScaleForMappingEmToPixels(font + f, size); int x0, y0, x1, y1;
		stbtt_GetGlyphBitmapBoxSubpixel(font + f, g, s, s, sub / 4.f, 0, &x0, &y0, &x1, &y1);
		memcpy(q->key, key, sizeof key); cached++;
		q->w = x1 - x0; q->h = y1 - y0; q->ox = x0; q->oy = y0; q->bits = 0;
		if (q->w > 0 && q->h > 0) { q->bits = calloc(q->w, q->h); stbtt_MakeGlyphBitmapSubpixel(font + f, q->bits, q->w, q->h, q->w, s, s, sub / 4.f, 0, g); }
		return q;
	}
}
static int letter(const char **s) {   // next character of UTF-8 text; anything broken becomes '?'
	const unsigned char *p = (const unsigned char *)*s; int c = *p++, n = c >= 0xf0 ? 3 : c >= 0xe0 ? 2 : c >= 0xc0 ? 1 : 0;
	if (c >= 0x80) { if (!n) c = '?'; else { c &= 0x3f >> n; for (; n; n--) { if ((*p & 0xc0) != 0x80) { c = '?'; break; } c = c << 6 | (*p++ & 0x3f); } } }
	*s = (const char *)p; return c < 32 ? '?' : c;
}
static int glyph_of(int f, int c) { int g = stbtt_FindGlyphIndex(font + f, c); return g ? g : stbtt_FindGlyphIndex(font + f, '?'); }
static float width(const char *s, int f, float size) {
	float k = stbtt_ScaleForMappingEmToPixels(font + f, size), x = 0; int prev = 0;
	while (*s) { int g = glyph_of(f, letter(&s)), a, l; if (prev) x += stbtt_GetGlyphKernAdvance(font + f, prev, g) * k; stbtt_GetGlyphHMetrics(font + f, g, &a, &l); x += a * k; prev = g; }
	return x;
}
void text(const char *str, float x, float y, float size, uint32_t c, int f, int align, float max) {
	char s[96]; snprintf(s, sizeof s - 4, "%s", str); if (!*s) return;
	float m = width(s, f, size);
	if (max > 0 && m > max) {
		size = fmaxf(size * .8f, floorf(size * max / m * 8) / 8); m = width(s, f, size);
		if (m > max) {
			char cut[96]; size_t n = strlen(s);
			do { while (n > 1 && (s[n - 1] & 0xc0) == 0x80) n--; n--; while (n > 1 && s[n - 1] == ' ') n--; s[n] = 0; snprintf(cut, sizeof cut, "%.90s…", s); } while (n > 1 && width(cut, f, size) > max);
			strcpy(s, cut); m = width(s, f, size);
		}
	}
	if (align == RIGHT) x -= m; else if (align == CENTER) x -= m / 2;
	float k = stbtt_ScaleForMappingEmToPixels(font + f, size), at = x, y0 = 1e9f, y1 = -1e9f; int prev = 0;
	uint32_t ga = (uint32_t)(clampf(alpha, 0, 1) * 256 + .5f); int by = (int)floorf(y + .5f);
	for (const char *p = s; *p;) {
		int g = glyph_of(f, letter(&p)), a, l;
		if (prev) at += stbtt_GetGlyphKernAdvance(font + f, prev, g) * k;
		int q = (int)floorf(at * 4 + .5f), gx = q >> 2; const Glyph *b = glyph(f, size, g, q & 3);
		if (b->bits) {
			if (by + b->oy < y0) y0 = by + b->oy;
			if (by + b->oy + b->h > y1) y1 = by + b->oy + b->h;
			for (int j = 0; j < b->h; j++) {
				int Y = by + b->oy + j; if (Y < 0 || Y >= H) continue;
				uint32_t *d = px + Y * stride + gx + b->ox; const unsigned char *t = b->bits + j * b->w;
				for (int i = 0; i < b->w; i++) { int X = gx + b->ox + i; if (t[i] && X >= 0 && X < W) d[i] = over(d[i], c, (t[i] + (t[i] >> 7)) * ga >> 8); }
			}
		}
		stbtt_GetGlyphHMetrics(font + f, g, &a, &l); at += a * k; prev = g;
	}
	if (keep_boxes && nboxes < 128) { Box *b = boxes + nboxes++; snprintf(b->s, sizeof b->s, "%s", s); b->x0 = x; b->x1 = x + m; b->y0 = y0; b->y1 = y1; }
}

// ---- the bowl: pictures drawn by design/logo.js, colours already multiplied by their alpha
enum { BW = 680, BH = 560 };
static uint32_t *i_bowl, *i_gold, *i_shine; static unsigned char *i_when;
static uint32_t *picture(const unsigned char *a, const unsigned char *b) {
	int w, h, n; unsigned char *d = stbi_load_from_memory(a, b - a, &w, &h, &n, 4);
	if (!d || w != BW || h != BH) { fprintf(stderr, "bad picture\n"); exit(1); }
	uint32_t *o = calloc(BW * (BH + 1), 4);    // one empty row below, for the halfway positions
	for (int i = 0; i < BW * BH; i++) { uint32_t A = d[i * 4 + 3]; o[i] = A << 24 | d[i * 4] * A / 255 << 16 | d[i * 4 + 1] * A / 255 << 8 | d[i * 4 + 2] * A / 255; }
	stbi_image_free(d); return o;
}
static inline uint32_t scale(uint32_t c, uint32_t a) { return (((c & 0xff00ff) * a >> 8) & 0xff00ff) | (((c >> 8 & 0xff00ff) * a) & 0xff00ff00); }
static inline uint32_t onto(uint32_t d, uint32_t s) { return s + scale(d, 256 - (s >> 24) - (s >> 31)); }
void bowl(float cx, float cy, float p, float shine) {
	float l = clampf(p / .4f, 0, 1); l = l * l * (3 - 2 * l);
	float step = clampf((p - .3f) / .6f, 0, 1) * 110; uint32_t lit = l * 256 * alpha, sh = shine * 256 * alpha;
	int x0 = (int)floorf(cx + .5f) - 340; float top = cy - 240; int y0 = floorf(top); uint32_t fy = (top - y0) * 256;
	uint32_t ramp[256];
	for (int i = 0; i < 256; i++) ramp[i] = step <= 0 ? 0 : (uint32_t)(clampf((step + 1.5f - i) / 3, 0, 1) * 256);
	static uint32_t line[2][BW]; uint32_t *a = line[0], *b = line[1]; memset(a, 0, sizeof line[0]);
	if (!lit) return;
	for (int j = 0; j <= BH; j++) {
		const uint32_t *B = i_bowl + j * BW, *G = i_gold + j * BW, *S = i_shine + j * BW; const unsigned char *T = i_when + (j < BH ? j : 0) * BW;
		for (int i = 0; i < BW; i++) {
			uint32_t c = B[i];
			if (G[i] && step > 0) { c = onto(c, scale(G[i], ramp[T[i]])); if (sh) c = onto(c, scale(S[i], sh)); }
			b[i] = c;
		}
		int Y = y0 + j;
		if (Y >= 0 && Y < H) { uint32_t *d = px + Y * stride + x0;
			for (int i = 0; i < BW; i++) if (a[i] | b[i]) { uint32_t c = scale(a[i], fy) + scale(b[i], 256 - fy); d[i] = onto(d[i], lit < 256 ? scale(c, lit) : c); } }
		uint32_t *t = a; a = b; b = t;
	}
}

void draw_init(void) {
	background_init();
	const unsigned char *f[] = { f_medium, f_semibold };
	for (int i = 0; i < 2; i++) if (!stbtt_InitFont(font + i, f[i], 0)) { fprintf(stderr, "bad font\n"); exit(1); }
	i_bowl = picture(p_bowl, p_bowl_end); i_gold = picture(p_gold, p_gold_end); i_shine = picture(p_shine, p_shine_end);
	int w, h, n; i_when = stbi_load_from_memory(p_when, p_when_end - p_when, &w, &h, &n, 1);
	if (!i_when || w != BW || h != BH) { fprintf(stderr, "bad picture\n"); exit(1); }
	for (int i = 0; i < BW * BH; i++) if (!i_when[i]) i_when[i] = 99;    // pixels too faint to have been timed
}
