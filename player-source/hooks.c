/* Behaviour of RPG Maker XP (and of The Music Box's own scripts) added to EasyRPG Player 0.8.1.1 for 3DS.
   Every function is entered from a patched spot in the player, see apply.py. State lives in the unused end of the last RAM page. */
#include <arm_acle.h>
typedef unsigned char u8; typedef unsigned int u32;
#define I(p, o) (*(int *)((u8 *)(p) + (o)))
#define B(p, o) (*((u8 *)(p) + (o)))
#define P(p, o) (*(void **)((u8 *)(p) + (o)))
struct state { int frame, last, map, fx[2], tg[2], foot; const void *step_se; u8 skip; int slow[2]; int now[4], goal[4], left, seen; u32 op[6]; const u32 *fog; int fog_at; };
#define S ((struct state *)0x9cff00)
/* EasyRPG globals */
#define PLAYER   (*(void **)0x91c1e8)
#define GSYSTEM  (*(void **)0x91c200)
#define GSCREEN  (*(void **)0x91c1dc)
#define SWITCHES (*(void **)0x91c1d8)
#define VARS     (*(int **)*(void **)0x91c224)
#define tiles_x  ((int (*)(void))0x204dc0)
#define MAPPOS   ((int *)0x91beb4)
#define DIR8     (*(int *)0x91c174)
/* EasyRPG functions */
#define se_play      ((void (*)(void *, const void *, int))0x23d0a8)
#define system_se    ((const void *(*)(void *, int))0x23dcf8)
#define is_triggered ((int (*)(int))0x2512d8)
#define win_index    ((int (*)(void *))0x341a40)
#define rand_int     ((int (*)(int, int))0x2789ec)
#define any_starting ((int (*)(void))0x2054cc)
#define move(c, d)   ((int (*)(void *, int))P(P(c, 0), 16))(c, d)
#define px_data   ((u32 *(*)(void *))0x4bdbbc)     /* of a pixman image, at 104 in a Bitmap */
#define px_width  ((int (*)(void *))0x4bdbd0)
#define px_height ((int (*)(void *))0x4bdbe4)
#define px_stride ((int (*)(void *))0x4bdbf8)
/* data() of a character: x 8, y 12, direction 16, facing 20, remaining_step 32, move_frequency 36, animation_type 48, lock_facing 52, move_speed 56, stop_count 96, max_stop_count 104, jumping 108 */
#define D(c) P(c, 12)
#define stopping(d) (!B(d, 108) && I(d, 32) <= 0)
enum { TALK_SW = 463, CAM_SW = 464, STILL_SW = 465, MENU_SW = 466, TONE_VAR = 1227, STEP_FRAMES = 15 };

static int sw(int i) { void *s = SWITCHES; u32 *w = P(s, 0), *e = P(s, 8); u32 n = (u32)(e - w) * 32 + I(s, 12); --i; return (u32)i < n && (w[i >> 5] >> (i & 31) & 1); }

/* walking pace: 2/3 of EasyRPG's, so speed 4 crosses a tile in exactly 12 frames as at XP's 40 fps; footsteps every quarter second of walking */
int step(void *c) {
	void *d = D(c); int r = I(d, 32), s = I(d, 56), k = ((256 - r) * 3 + (1 << (s + 1))) >> (s + 2), n = r - 256 + (((k + 1) << (s + 2)) + 1) / 3;
	if (c == PLAYER && ++S->foot >= STEP_FRAMES) { S->foot = 0; if (S->step_se) se_play(GSYSTEM, S->step_se, 0); }
	return n > 0 ? n : 1;
}
void foot(void *gs, const void *se) { S->step_se = se; }

/* chase / flee: the longer axis first, then the other; nothing when already there */
void chase(void *c, int away) {
	void *d = D(c), *p = D(PLAYER); int sx = I(d, 8) - I(p, 8), sy = I(d, 12) - I(p, 12), ax = sx < 0 ? -sx : sx, ay = sy < 0 ? -sy : sy, dx, dy;
	if (!(ax | ay)) return;
	if (away) { sx = -sx; sy = -sy; }
	if (ax == ay) ax += rand_int(0, 1) ? 1 : -1;
	dx = sx > 0 ? 3 : 1; dy = sy > 0 ? 0 : 2;
	move(c, ax > ay ? dx : dy);
	if (stopping(d) && (ax > ay ? sy : sx)) move(c, ax > ay ? dy : dx);
}
void back(void *c) { void *d = D(c); int f = I(d, 20); u8 l = B(d, 52); B(d, 52) = 1; move(c, (f + 2) & 3); B(d, 52) = l; I(d, 16) = f; }
void march(void *d, int on) { u8 t = B(d, 48); if (t < 4) B(d, 48) = on ? t | 1 : t & ~1; }

/* blocked while holding a diagonal: slip round the corner */
void corner(void *c) { int k = DIR8; if ((k & 1) && stopping(D(c)) && !any_starting()) move(c, k == 1 ? 6 : k == 3 ? 5 : k == 7 ? 7 : 4); }

/* where the camera should be: XP keeps the player in the exact middle, half a tile further right than 2003 does */
static int aim(int a) {
	int t = MAPPOS[a], m;
	if (a || t <= 0) return t;
	m = (tiles_x() - 20) * 256; t -= 128;
	if (t >= m - 128) {
		void *d = D(PLAYER); int k = I(d, 16), r = B(d, 108) ? 0 : I(d, 32), w = I(d, 8) * 256 - 2432 + (k == 3 || k > 5 ? r : k == 1 || k == 4 || k == 5 ? -r : 0);
		t = w < t ? t : w > m ? m : w;
	}
	return t < 0 ? 0 : t;
}

/* the camera glides: 4 % of the way each 1/40 s */
int cam(int a) {
	struct state *s = S; int map = I(D(PLAYER), 4), n = s->frame - s->last;
	if (n) {
		int i, snap = map != s->map || (u32)n > 8 || sw(CAM_SW);
		int g[2]; g[0] = aim(0); g[1] = aim(1);
		for (i = 0; i < 2; ++i) { int j = g[i] - s->tg[i]; if (j > 128 || j < -128) snap = 1; }
		for (i = 0; i < 2; ++i) { int t = g[i], d = (t << 8) - s->fx[i]; s->fx[i] = snap ? t << 8 : s->fx[i] + (((d >> 6) * 110) >> 6); s->tg[i] = t; }
		s->last = s->frame; s->map = map;
	}
	return ((s->fx[a] + 128) >> 8) + (I(GSCREEN, 104 + a * 4) << 4);
}

/* the background follows the gliding camera too: one to one if it is a floor as large as the map, else at half speed */
#define PAN ((int *)(0x91beb4 + 124))
int pan(int a) {
	struct state *s = S; int p = PAN[a], t = MAPPOS[a], c = (s->fx[a] + 128) >> 8;
	if (t) s->slow[a] = p != 2 * t;
	return -(s->slow[a] ? c / 32 : c / 16);
}

/* A while the text is being typed: show the rest at once */
void msg_skip(void *w) {
	if (B(w, 192) || win_index(w) >= 0 || B(P(w, 440), 76)) { if (S->skip) { S->skip = 0; B(w, 417) = 0; } }
	else if (is_triggered(4)) { S->skip = 1; I(w, 420) = 0; }
}
void talk(void) { if (sw(TALK_SW)) se_play(GSYSTEM, system_se(GSYSTEM, 10), 0); }

/* the screen tone, moving to what the marked picture asks for; TONE_VAR holds the time in twentieths of a second */
const u32 *tone_state(const u32 *p) {
	struct state *s = S; int i, n = s->frame - s->seen, new = 0, g = p[2] >> 8 & 255, any = 0; u32 pos = 0xff000000, neg = 0;
	if (n) {
		s->seen = s->frame;
		for (i = 0; i < 4; ++i) {
			int v = i < 3 ? p[1] >> (16 - 8 * i) & 255 : (u32)g;
			if (i < 3 && p[2] >> (16 + i) & 1) v = -v;
			if (s->goal[i] != v << 8) { s->goal[i] = v << 8; new = 1; }
		}
		if (new) s->left = VARS[TONE_VAR - 1] * 3;
		if ((u32)n > 8 || n >= s->left) { s->left = 0; for (i = 0; i < 4; ++i) s->now[i] = s->goal[i]; }
		else {
			int f = (int)(65536.0f * n / s->left);
			for (i = 0; i < 4; ++i) s->now[i] += (int)(((long long)(s->goal[i] - s->now[i]) * f) >> 16);
			s->left -= n;
		}
	}
	for (i = 0; i < 3; ++i) { int v = s->now[i] / 256; any |= v; if (v > 0) pos |= v << (16 - 8 * i); else neg |= -v << (16 - 8 * i); }
	g = s->now[3] >> 8; g += g >> 7;
	i = 256;                                        /* what the fog leaves of the picture */
	s->op[5] = 0;
	if (s->fog && s->fog_at == s->frame) { u32 a = *s->fog >> 24; i -= a + (a >> 7); s->op[5] = (u32)s->fog; }
	else if (!(any | g)) return 0;
	s->fog = 0; s->op[2] = (256 - g) * i >> 8; g = g * i >> 8;
	s->op[0] = (38 * g) << 16 | 15 * g; s->op[1] = 75 * g; s->op[3] = pos; s->op[4] = neg;
	return s->op;
}

/* fog over the whole screen, one strength, grey: leave it to the tone pass, which comes next in every frame */
int fog_hold(const u32 *p, const void *dst, int w, int h) {
	struct state *s = S; u32 v = *p & 0xffffff;
	if (w != 320 || h != 240 || (u32)(s->frame - s->seen) > 4 || v != (v & 255) * 0x10101) return 0;
	s->fog = p; s->fog_at = s->frame;
	return 1;
}

/* a picture's own tone, by the same rule as the screen's (128 is neutral here); see-through pixels hold colour times alpha */
__attribute__((optimize("O2"))) void pic_tone(void *bm, int x, int y, const int *rect, const int *tone) {
	void *im = P(bm, 104); u32 *row = px_data(im), pos = 0, neg = 0; int st = px_stride(im) >> 2, w = px_width(im) - x, h = px_height(im) - y, t[3], i, g = (128 - tone[3]) * 2;
	if (rect[2] < w) w = rect[2];
	if (rect[3] < h) h = rect[3];
	if (g < 0) g = 0;
	for (i = 0; i < 3; ++i) { int v = (tone[i] - 128) * 2; v = v > 255 ? 255 : v < -255 ? -255 : v; t[i] = v; if (v > 0) pos |= v << (16 - 8 * i); else neg |= -v << (16 - 8 * i); }
	for (row += y * st + x; h > 0; --h, row += st)
		for (i = 0; i < w; ++i) {
			u32 p = row[i], a = p >> 24, o;
			if (!a) continue;
			if (g) {
				u32 rb = p & 0xff00ff, ag = p >> 8 & 0xff00ff, l = ((rb >> 16) * 38 + (rb & 255) * 15 + (ag & 255) * 75) * g >> 7;
				l |= l << 16; p = ((rb * (256 - g) + l) >> 8 & 0xff00ff) | ((ag * (256 - g) + l) & 0xff00) | a << 24;
			}
			if (a == 255) o = __uqsub8(__uqadd8(p, pos), neg);
			else {
				int k; o = a << 24;
				for (k = 0; k < 3; ++k) { int s = 16 - 8 * k, v = (int)(p >> s & 255) + ((t[k] * (int)(a + (a >> 7))) >> 8); o |= (v < 0 ? 0 : v > (int)a ? (int)a : v) << s; }
			}
			row[i] = o;
		}
}
/* the screen flash, mixed straight into the picture; colour: red, green, blue, strength from the low byte up */
__attribute__((optimize("O3"))) void flash(void *bm, u32 c) {
	void *im = P(bm, 104); u32 *p = px_data(im), *e = p + px_width(im) * px_height(im), a = c >> 24, k = 256 - a - (a >> 7);
	u32 crb = ((c & 255) << 16 | (c >> 16 & 255)) * (256 - k), cg = (c >> 8 & 255) * (256 - k);
	do { u32 x = *p, rb = (x & 0xff00ff) * k + crb, g = (x >> 8 & 0xff00ff) * k + cg; *p = 0xff000000 | (rb >> 8 & 0xff00ff) | (g & 0xff00); } while (++p != e);
}

/* the game's own menus are events: the menu button only asks for one, and while it is open the room stands still (pictures and the running event go on) */
#define set_switch  ((int (*)(void *, int, int))0x239780)
#define interpreter ((void *(*)(void))0x20253c)
#define is_running  ((int (*)(void *))0x1e3dac)
#define resuming    ((int (*)(void *))0x201294)
#define run_event   ((int (*)(void *))0x2043cc)
#define pics_update ((void (*)(void *, int))0x21e2e8)
#define PICTURES (*(void **)0x91c1e0)
void menu(void) { set_switch(SWITCHES, MENU_SW, 1); }
int still(void *ctx, int before) {
	if (before || !sw(STILL_SW) || !is_running(interpreter()) || resuming(ctx)) return 0;
	pics_update(PICTURES, 0);
	run_event(ctx);
	return 1;
}
