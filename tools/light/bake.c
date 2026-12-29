// Light in the lanes: bakes and checks the irradiance volume that shaders/lane_light.gdshaderinc reads.
//
//   gcc -O3 -march=native -ffast-math -fopenmp -o /tmp/light/bake tools/light/bake.c -lm
//   bake world.bin above  OUT.pgm                      height of what stands there, seen from above
//   bake world.bin volume OUT.bin  el,az [el,az ...]   the volume: sky first, then one bounce field per sun
//   bake world.bin fit    VOL.bin  OUT.bin             the same volume, bent until the surfaces themselves are right
//   bake world.bin judge  VOL.bin  marks.txt [points paths]      error against path tracing, at what the marks see
//   bake world.bin losses VOL.bin  marks.txt points paths KEYS   and what is lost by fewer points, eight bits, mixing
//   bake world.bin pack   VOL.bin  OUT.game 13459      the suns to keep, by number, for build_light.gd
//
// BOX="x y z  width height depth" in the environment bakes another part of the world than the family's quarter; judge,
// fit and pack read it from the volume.
//
// Units. Radiances are relative: 1 is an open, even sky, or a white wall that faces the sun squarely. What is
// kept is E/pi, the cosine-weighted mean of the radiance that arrives, which is what Godot calls ambient light.
#include <math.h>
#include <omp.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef struct { float x, y, z; } v3;
static inline v3 V(float x, float y, float z) { v3 r = {x, y, z}; return r; }
static inline v3 add(v3 a, v3 b) { return V(a.x + b.x, a.y + b.y, a.z + b.z); }
static inline v3 sub(v3 a, v3 b) { return V(a.x - b.x, a.y - b.y, a.z - b.z); }
static inline v3 mul(v3 a, float s) { return V(a.x * s, a.y * s, a.z * s); }
static inline v3 had(v3 a, v3 b) { return V(a.x * b.x, a.y * b.y, a.z * b.z); }
static inline float dot(v3 a, v3 b) { return a.x * b.x + a.y * b.y + a.z * b.z; }
static inline v3 cross(v3 a, v3 b) { return V(a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x); }
static inline v3 unit(v3 a) { float l = sqrtf(dot(a, a)); return l > 1e-20f ? mul(a, 1.0f / l) : V(0, 1, 0); }

// ---------------------------------------------------------------- chance
typedef struct { uint64_t s; } rng;
static inline uint32_t next(rng *r) { r->s = r->s * 6364136223846793005ull + 1442695040888963407ull; uint32_t x = (uint32_t)(((r->s >> 18) ^ r->s) >> 27), k = r->s >> 59; return (x >> k) | (x << ((-k) & 31)); }
static inline float rnd(rng *r) { return (next(r) >> 8) * (1.0f / 16777216.0f); }

// ---------------------------------------------------------------- the world
typedef struct { v3 a, e1, e2, n, rho; float open; } tri;
typedef struct { float lo[3], hi[3]; int32_t left, count; } node;  // count > 0: a leaf from `left`
static tri *T; static int nt; static node *B; static int nb; static int *ix; static v3 *mid;

static void grow(node *n, int from, int to) {
	for (int k = 0; k < 3; k++) { n->lo[k] = 1e30f; n->hi[k] = -1e30f; }
	for (int i = from; i < to; i++) { tri *t = &T[ix[i]]; v3 p[3] = {t->a, add(t->a, t->e1), add(t->a, t->e2)};
		for (int j = 0; j < 3; j++) { float *f = &p[j].x; for (int k = 0; k < 3; k++) { if (f[k] < n->lo[k]) n->lo[k] = f[k]; if (f[k] > n->hi[k]) n->hi[k] = f[k]; } } }
}
static float area(const float *lo, const float *hi) { float x = hi[0] - lo[0], y = hi[1] - lo[1], z = hi[2] - lo[2]; return x < 0 ? 0 : x * y + y * z + z * x; }
static void split(int me, int from, int to) {
	node *n = &B[me]; grow(n, from, to);
	if (to - from <= 4) { n->left = from; n->count = to - from; return; }
	float lo[3] = {1e30f, 1e30f, 1e30f}, hi[3] = {-1e30f, -1e30f, -1e30f};
	for (int i = from; i < to; i++) { float *f = &mid[ix[i]].x; for (int k = 0; k < 3; k++) { if (f[k] < lo[k]) lo[k] = f[k]; if (f[k] > hi[k]) hi[k] = f[k]; } }
	enum { BINS = 16 }; float best = 1e30f; int bk = -1, bb = 0;
	for (int k = 0; k < 3; k++) { if (hi[k] - lo[k] < 1e-6f) continue;
		float blo[BINS][3], bhi[BINS][3]; int c[BINS] = {0};
		for (int b = 0; b < BINS; b++) for (int j = 0; j < 3; j++) { blo[b][j] = 1e30f; bhi[b][j] = -1e30f; }
		float s = BINS * 0.9999f / (hi[k] - lo[k]);
		for (int i = from; i < to; i++) { int b = (int)(((&mid[ix[i]].x)[k] - lo[k]) * s); tri *t = &T[ix[i]]; v3 p[3] = {t->a, add(t->a, t->e1), add(t->a, t->e2)}; c[b]++;
			for (int j = 0; j < 3; j++) { float *f = &p[j].x; for (int q = 0; q < 3; q++) { if (f[q] < blo[b][q]) blo[b][q] = f[q]; if (f[q] > bhi[b][q]) bhi[b][q] = f[q]; } } }
		float ra[BINS]; int rc[BINS]; float l[3] = {1e30f, 1e30f, 1e30f}, h[3] = {-1e30f, -1e30f, -1e30f}; int m = 0;
		for (int b = BINS - 1; b > 0; b--) { for (int j = 0; j < 3; j++) { l[j] = fminf(l[j], blo[b][j]); h[j] = fmaxf(h[j], bhi[b][j]); } m += c[b]; ra[b] = area(l, h); rc[b] = m; }
		for (int j = 0; j < 3; j++) { l[j] = 1e30f; h[j] = -1e30f; } m = 0;
		for (int b = 0; b < BINS - 1; b++) { for (int j = 0; j < 3; j++) { l[j] = fminf(l[j], blo[b][j]); h[j] = fmaxf(h[j], bhi[b][j]); } m += c[b];
			if (!m || !rc[b + 1]) continue; float cost = area(l, h) * m + ra[b + 1] * rc[b + 1]; if (cost < best) { best = cost; bk = k; bb = b; } } }
	int cut = from;
	if (bk >= 0) { float s = BINS * 0.9999f / (hi[bk] - lo[bk]); for (int i = from; i < to; i++) if ((int)(((&mid[ix[i]].x)[bk] - lo[bk]) * s) <= bb) { int t = ix[i]; ix[i] = ix[cut]; ix[cut++] = t; } }
	if (cut == from || cut == to) cut = (from + to) / 2;
	int l = nb; nb += 2; n->left = l; n->count = 0; split(l, from, cut); split(l + 1, cut, to);
}
static void load(const char *name) {
	FILE *f = fopen(name, "rb"); char m[4]; int32_t c; if (!f || fread(m, 1, 4, f) != 4 || memcmp(m, "PJW1", 4) || fread(&c, 4, 1, f) != 1) { fprintf(stderr, "no world\n"); exit(2); }
	float *d = malloc((size_t)c * 52); if (fread(d, 52, c, f) != (size_t)c) { fprintf(stderr, "short world\n"); exit(2); } fclose(f);
	T = malloc(sizeof(tri) * c); mid = malloc(sizeof(v3) * c);
	for (int i = 0; i < c; i++) { float *p = d + (size_t)i * 13; tri t; t.a = V(p[0], p[1], p[2]); t.e1 = sub(V(p[3], p[4], p[5]), t.a); t.e2 = sub(V(p[6], p[7], p[8]), t.a);
		v3 n = cross(t.e1, t.e2); if (dot(n, n) < 1e-14f) continue; t.n = unit(n); t.rho = V(p[9], p[10], p[11]); t.open = p[12]; mid[nt] = add(t.a, mul(add(t.e1, t.e2), 1.0f / 3)); T[nt++] = t; }
	free(d); ix = malloc(4 * nt); for (int i = 0; i < nt; i++) ix[i] = i;
	B = malloc(sizeof(node) * 2 * (size_t)nt); nb = 1; split(0, 0, nt);
	tri *o = malloc(sizeof(tri) * nt); for (int i = 0; i < nt; i++) o[i] = T[ix[i]]; free(T); T = o; free(mid); free(ix);
	fprintf(stderr, "%d triangles, %d boxes\n", nt, nb);
}
// The nearest thing along a ray, or with `any` whether there is one. Leaves let some rays through.
static int hit(v3 o, v3 d, float *far, int any, rng *r) {
	float inv[3] = {1.0f / d.x, 1.0f / d.y, 1.0f / d.z}, org[3] = {o.x, o.y, o.z}; int st[96], sp = 0, got = -1, at = 0; float t = *far;
	for (;;) { node *n = &B[at];
		if (n->count > 0) { for (int i = n->left; i < n->left + n->count; i++) { tri *q = &T[i]; v3 p = cross(d, q->e2); float det = dot(q->e1, p); if (fabsf(det) < 1e-12f) continue; float id = 1.0f / det; v3 s = sub(o, q->a); float u = dot(s, p) * id; if (u < 0 || u > 1) continue;
				v3 c = cross(s, q->e1); float v = dot(d, c) * id; if (v < 0 || u + v > 1) continue; float w = dot(q->e2, c) * id; if (w > 1e-4f && w < t && (q->open <= 0 || rnd(r) >= q->open)) { t = w; got = i; if (any) return 1; } } }
		else { float tn[2]; for (int s = 0; s < 2; s++) { node *c = &B[n->left + s]; float a = 0, b = t; for (int k = 0; k < 3; k++) { float x = (c->lo[k] - org[k]) * inv[k], y = (c->hi[k] - org[k]) * inv[k]; a = fmaxf(a, fminf(x, y)); b = fminf(b, fmaxf(x, y)); } tn[s] = a <= b * 1.00001f ? a : 1e30f; }
			int l = n->left, r2 = l + 1; if (tn[1] < tn[0]) { int q = l; l = r2; r2 = q; float x = tn[0]; tn[0] = tn[1]; tn[1] = x; }
			if (tn[1] < 1e29f) st[sp++] = r2; if (tn[0] < 1e29f) { at = l; continue; } }
		if (!sp) break; at = st[--sp]; }
	*far = t; return got;
}

// ---------------------------------------------------------------- the volume
#define SUNS 16
static v3 LOW = {-16.0f, -0.55f, -28.0f}; static float WIDE[3] = {50.0f, 9.0f, 84.0f};
static float H = 0.5f; static int N[3]; static float OFFSET = 0.35f; static int CURVED = 1;
static int suns; static v3 sun[SUNS];  // Towards the sun.
// field[0] is the sky, field[1 + s] what sun s puts on the walls. Each probe: mean r g b, and one direction x y z for all three.
static float *field[SUNS + 1];
// Two numbers more for every probe, 1 before the fit: what a face turned down, and what an upright one, really gets
// against what the mean and the direction say. They lie in the two alpha channels that stood empty.
static float *own[SUNS + 1];
static uint8_t *inside;
static v3 toward(float el, float az) { el *= (float)M_PI / 180; az *= (float)M_PI / 180; return V(cosf(el) * sinf(az), sinf(el), cosf(el) * cosf(az)); }
static void size_up(void) { for (int k = 0; k < 3; k++) N[k] = (int)(WIDE[k] / H + 0.5f); }
static v3 probe(int x, int y, int z) { return V(LOW.x + (x + 0.5f) * H, LOW.y + (y + 0.5f) * H, LOW.z + (z + 0.5f) * H); }

// From mean and direction to the light on a surface that faces n. The curved form keeps E above zero and
// peaks where the light comes from; it has the same mean and first moment as the straight one.
static inline float bend(v3 dir, v3 n) {
	float k = sqrtf(dot(dir, dir)); if (k < 1e-4f) return 1; if (k > 0.98f) k = 0.98f; v3 u = unit(dir);
	if (!CURVED) return fmaxf(0, 1 + 2 * dot(dir, n));
	float q = 0.5f * (1 + dot(u, n)), p = 1 + 2 * k, a = (1 - k) / (1 + k); return a + (1 - a) * (p + 1) * powf(fmaxf(q, 0), p);
}
static inline float share(const float *e, v3 n) { float d = n.y < 0 ? n.y * n.y : 0, h = 1 - n.y * n.y; return 1 + d * (e[0] - 1) + h * (e[1] - 1); }
static v3 look_up(const float *f, const float *x2, v3 at, v3 n) {
	at = add(at, mul(n, OFFSET)); float g[3] = {(at.x - LOW.x) / H - 0.5f, (at.y - LOW.y) / H - 0.5f, (at.z - LOW.z) / H - 0.5f}; int i[3]; float w[3];
	for (int k = 0; k < 3; k++) { g[k] = fminf(fmaxf(g[k], 0), N[k] - 1.001f); i[k] = (int)g[k]; w[k] = g[k] - i[k]; }
	// The game's pictures hold roots, and the card blends between those: so does this.
	float s[6] = {0}, e[2] = {0}; for (int c = 0; c < 8; c++) { float x = (c & 1 ? w[0] : 1 - w[0]) * (c & 2 ? w[1] : 1 - w[1]) * (c & 4 ? w[2] : 1 - w[2]); size_t it = (size_t)(i[0] + (c & 1)) + N[0] * ((size_t)(i[1] + (c >> 1 & 1)) + N[1] * (size_t)(i[2] + (c >> 2))); const float *p = f + 6 * it; for (int k = 0; k < 3; k++) s[k] += x * sqrtf(p[k]); for (int k = 3; k < 6; k++) s[k] += x * p[k]; if (x2) { e[0] += x * x2[2 * it]; e[1] += x * x2[2 * it + 1]; } }
	return mul(V(s[0] * s[0], s[1] * s[1], s[2] * s[2]), bend(V(s[3], s[4], s[5]), n) * (x2 ? share(e, n) : 1));
}
static v3 on_ball(int i, int n, float turn) { float z = 1 - (2.0f * i + 1) / n, r = sqrtf(fmaxf(0, 1 - z * z)), a = 2.39996323f * i + turn; return V(r * cosf(a), z, r * sinf(a)); }

// What comes from direction d: radiance from the sky, and off the walls for each sun. `before` holds the last round's fields.
static void arriving(v3 o, v3 d, float **before, int want_suns, v3 *out, rng *r, float *dist, int *back) {
	for (int s = 0; s <= suns; s++) out[s] = V(0, 0, 0);
	float t = 400; int h = hit(o, d, &t, 0, r); *dist = t; *back = 0;
	if (h < 0) { if (d.y > 0) out[0] = V(1, 1, 1); else out[0] = V(0.27f, 0.20f, 0.14f); return; }
	tri *q = &T[h]; v3 n = q->n; if (dot(n, d) > 0) { n = mul(n, -1); }
	v3 p = add(add(o, mul(d, t)), mul(n, 2e-3f));
	if (before) out[0] = had(q->rho, look_up(before[0], own[0], p, n));
	for (int s = 0; s < want_suns; s++) { float c = dot(n, sun[s]); v3 e = V(0, 0, 0); if (c > 0) { float far = 400; if (hit(p, sun[s], &far, 1, r) < 0) e = V(c, c, c); }
		if (before) e = add(e, look_up(before[1 + s], own[1 + s], p, n)); out[1 + s] = had(q->rho, e); }
}

static void fill_in(void) {  // Probes inside masonry take the mean of their free neighbours, ring by ring.
	size_t all = (size_t)N[0] * N[1] * N[2]; uint8_t *now = malloc(all), *then = malloc(all); memcpy(now, inside, all);
	for (int round = 0; round < 6; round++) { memcpy(then, now, all);
		for (int z = 0; z < N[2]; z++) for (int y = 0; y < N[1]; y++) for (int x = 0; x < N[0]; x++) { size_t me = x + N[0] * (y + (size_t)N[1] * z); if (!now[me]) continue; float w = 0, s[SUNS + 1][6]; memset(s, 0, sizeof s);
			for (int c = 0; c < 27; c++) { int a = x + c % 3 - 1, b = y + c / 3 % 3 - 1, e = z + c / 9 - 1; if (a < 0 || b < 0 || e < 0 || a >= N[0] || b >= N[1] || e >= N[2]) continue; size_t it = a + N[0] * (b + (size_t)N[1] * e); if (now[it]) continue; int far = abs(a - x) + abs(b - y) + abs(e - z); float q = far == 1 ? 1 : far == 2 ? 0.2f : 0.05f; w += q; for (int f = 0; f <= suns; f++) for (int k = 0; k < 6; k++) s[f][k] += q * field[f][it * 6 + k]; }
			if (w > 0) { for (int f = 0; f <= suns; f++) for (int k = 0; k < 6; k++) field[f][me * 6 + k] = s[f][k] / w; then[me] = 0; } }
		memcpy(now, then, all); }
	free(now); free(then);
}

static void bake(int rays, int rounds) {
	size_t all = (size_t)N[0] * N[1] * N[2]; inside = calloc(all, 1); float *old[SUNS + 1]; for (int f = 0; f <= suns; f++) { field[f] = calloc(all * 6, 4); old[f] = calloc(all * 6, 4); }
	for (int round = 0; round < rounds; round++) { int n = round == rounds - 1 ? rays : rays / 2; double began = omp_get_wtime();
		#pragma omp parallel for schedule(dynamic, 1)
		for (int z = 0; z < N[2]; z++) for (int y = 0; y < N[1]; y++) for (int x = 0; x < N[0]; x++) { size_t me = x + N[0] * (y + (size_t)N[1] * z); rng r = {me * 7919u + round * 104729u + 1}; next(&r); float turn = 6.2831853f * rnd(&r); v3 o = probe(x, y, z), in[SUNS + 1]; float sum[SUNS + 1][6]; memset(sum, 0, sizeof sum); int bad = 0;
			for (int i = 0; i < n; i++) { v3 d = on_ball(i, n, turn); float t; int b; arriving(o, d, round ? old : NULL, suns, in, &r, &t, &b); if (t < 0.22f) bad++; for (int f = 0; f <= suns; f++) { float g = in[f].x * 0.35f + in[f].y * 0.45f + in[f].z * 0.20f; sum[f][0] += in[f].x; sum[f][1] += in[f].y; sum[f][2] += in[f].z; sum[f][3] += g * d.x; sum[f][4] += g * d.y; sum[f][5] += g * d.z; } }
			// Buried: nearly everything round it is close by, or it sees no sky and is boxed in.
			if (!round) inside[me] = bad > n * 0.45f;
			for (int f = 0; f <= suns; f++) { float g = sum[f][0] * 0.35f + sum[f][1] * 0.45f + sum[f][2] * 0.20f; for (int k = 0; k < 3; k++) field[f][me * 6 + k] = sum[f][k] / n; for (int k = 3; k < 6; k++) field[f][me * 6 + k] = g > 1e-9f ? sum[f][k] / g : 0; } }
		fill_in(); for (int f = 0; f <= suns; f++) memcpy(old[f], field[f], all * 24);
		size_t in = 0; for (size_t i = 0; i < all; i++) in += inside[i]; fprintf(stderr, "round %d: %d rays each, %.1f s, %zu of %zu probes in masonry\n", round + 1, n, omp_get_wtime() - began, in, all); }
	for (int f = 0; f <= suns; f++) free(old[f]);
}

static void keep(const char *name) { FILE *f = fopen(name, "wb"); int32_t head[4] = {N[0], N[1], N[2], suns}; fwrite("PJL1", 1, 4, f); fwrite(head, 4, 4, f); fwrite(&LOW, 4, 3, f); fwrite(&H, 4, 1, f); fwrite(sun, 12, suns, f); for (int k = 0; k <= suns; k++) fwrite(field[k], 24, (size_t)N[0] * N[1] * N[2], f); if (own[0]) for (int k = 0; k <= suns; k++) fwrite(own[k], 8, (size_t)N[0] * N[1] * N[2], f); fclose(f); }
static void fetch(const char *name) { FILE *f = fopen(name, "rb"); char m[4]; int32_t head[4]; float low[4]; if (!f || !fread(m, 4, 1, f) || !fread(head, 16, 1, f) || !fread(low, 16, 1, f)) { fprintf(stderr, "no volume\n"); exit(2); } H = low[3]; LOW = V(low[0], low[1], low[2]); for (int k = 0; k < 3; k++) { N[k] = head[k]; WIDE[k] = N[k] * H; } suns = head[3]; if (fread(sun, 12, suns, f) != (size_t)suns) exit(2); size_t all = (size_t)N[0] * N[1] * N[2]; for (int k = 0; k <= suns; k++) { field[k] = malloc(all * 24); if (fread(field[k], 24, all, f) != all) exit(2); } for (int k = 0; k <= suns; k++) { own[k] = malloc(all * 8); if (fread(own[k], 8, all, f) != all) { for (size_t i = 0; i < 2 * all; i++) own[k][i] = 1; } } fclose(f); }

// ---------------------------------------------------------------- the fit
// A probe half a metre from a wall knows the light where it stands, not on the wall: high up it looks over the parapet that
// the wall is shut off by, and under an eave it sees the ground that the eave's own board does not. So the light is reckoned
// once more on several hundred thousand points of the surfaces themselves, and every probe is moved until the picture that
// the game blends from eight of them is right there: its mean by a factor, and the two numbers of own[]. What is compared
// is the root, as an eye would.
static void fit(int per, int rays, int rounds) {
	size_t all = (size_t)N[0] * N[1] * N[2]; int cap = 1200000, n = 0; v3 *P = malloc(12 * (size_t)cap), *Q = malloc(12 * (size_t)cap); rng r = {271828}; double began = omp_get_wtime();
	size_t *shuffled = malloc(8 * all); for (size_t i = 0; i < all; i++) shuffled[i] = i; for (size_t i = all - 1; i > 0; i--) { size_t j = (size_t)(rnd(&r) * (i + 1)); if (j > i) j = i; size_t q = shuffled[i]; shuffled[i] = shuffled[j]; shuffled[j] = q; }
	for (size_t j = 0; j < all && n < cap; j++) { size_t i = shuffled[j]; v3 o = probe(i % N[0], i / N[0] % N[1], i / N[0] / N[1]);
		// Inside a wall every near thing turns its back.
		int back = 0, seen = 0; v3 p[32], q[32]; int got = 0; float turn = 6.2831853f * rnd(&r);
		for (int k = 0; k < per && got < 32; k++) { v3 d = on_ball(k, per, turn); float t = 2.5f; int h = hit(o, d, &t, 0, &r); if (h < 0) continue; seen++; if (t < 0.12f) back++; if (T[h].open > 0) continue; v3 m = T[h].n; if (dot(m, d) > 0) m = mul(m, -1); v3 at = add(add(o, mul(d, t)), mul(m, 2e-3f)); if (at.x < LOW.x || at.y < LOW.y || at.z < LOW.z || at.x > LOW.x + WIDE[0] || at.y > LOW.y + WIDE[1] || at.z > LOW.z + WIDE[2]) continue; p[got] = at; q[got++] = m; }
		if (seen == per && back * 3 > per) continue; for (int k = 0; k < got && n < cap; k++) { P[n] = p[k]; Q[n++] = q[k]; } }
	free(shuffled); float *R = malloc(4 * (size_t)n * (suns + 1));
	#pragma omp parallel for schedule(dynamic, 256)
	for (int i = 0; i < n; i++) { rng q = {i * 6151ull + 11}; next(&q); v3 m = Q[i], a = unit(fabsf(m.y) < 0.9f ? cross(m, V(0, 1, 0)) : cross(m, V(1, 0, 0))), b = cross(m, a), in[SUNS + 1]; float sum[SUNS + 1] = {0}, turn = rnd(&q);
		for (int k = 0; k < rays; k++) { float u = (k + rnd(&q)) / rays, v = fmodf(k * 0.61803399f + turn, 1.0f) * 6.2831853f, s = sqrtf(u); v3 d = unit(add(add(mul(a, s * cosf(v)), mul(b, s * sinf(v))), mul(m, sqrtf(fmaxf(0, 1 - u))))); float t; int bk; arriving(P[i], d, field, suns, in, &q, &t, &bk); for (int f = 0; f <= suns; f++) sum[f] += in[f].x * 0.35f + in[f].y * 0.45f + in[f].z * 0.20f; }
		for (int f = 0; f <= suns; f++) R[(size_t)i * (suns + 1) + f] = sqrtf(sum[f] / rays); }
	fprintf(stderr, "%d points of surfaces, %d rays each, %.1f s\n", n, rays, omp_get_wtime() - began); began = omp_get_wtime();
	size_t *at = malloc(8 * (size_t)n); float *w = malloc(12 * (size_t)n);
	for (int i = 0; i < n; i++) { v3 a = add(P[i], mul(Q[i], OFFSET)); float g[3] = {(a.x - LOW.x) / H - 0.5f, (a.y - LOW.y) / H - 0.5f, (a.z - LOW.z) / H - 0.5f}; int c[3]; for (int k = 0; k < 3; k++) { g[k] = fminf(fmaxf(g[k], 0), N[k] - 1.001f); c[k] = (int)g[k]; w[3 * (size_t)i + k] = g[k] - c[k]; } at[i] = c[0] + N[0] * (c[1] + (size_t)N[1] * c[2]); }
	#pragma omp parallel for schedule(dynamic, 1)
	for (int f = 0; f <= suns; f++) { float *root = malloc(4 * all), *x = calloc(3 * all, 4), *m1 = calloc(3 * all, 4), *m2 = calloc(3 * all, 4), *g = malloc(12 * all), top = 0; for (size_t i = 0; i < all; i++) { root[i] = sqrtf(field[f][6 * i] * 0.35f + field[f][6 * i + 1] * 0.45f + field[f][6 * i + 2] * 0.20f); top = fmaxf(top, root[i]); }
		// Bounced light is a small number; everything is compared on its own scale. x: log of the root's factor, own[0] - 1, own[1] - 1.
		float scale = 0; for (int i = 0; i < n; i++) scale += R[(size_t)i * (suns + 1) + f]; scale = n / fmaxf(scale, 1e-6f); double before = 0, after = 0;
		for (int step = 1; step <= rounds; step++) { memset(g, 0, 12 * all); double loss = 0; const float hold = 0.10f;
			for (int i = 0; i < n; i++) { float *wi = w + 3 * (size_t)i, ny = Q[i].y, dn = ny < 0 ? ny * ny : 0, hz = 1 - ny * ny, ro = 0, e0 = 0, e1 = 0, dir[3] = {0}, ww[8]; size_t it[8];
				for (int c = 0; c < 8; c++) { it[c] = at[i] + (c & 1) + N[0] * ((size_t)(c >> 1 & 1) + N[1] * (size_t)(c >> 2)); ww[c] = (c & 1 ? wi[0] : 1 - wi[0]) * (c & 2 ? wi[1] : 1 - wi[1]) * (c & 4 ? wi[2] : 1 - wi[2]); size_t j = it[c]; ro += ww[c] * root[j] * expf(x[3 * j]); e0 += ww[c] * x[3 * j + 1]; e1 += ww[c] * x[3 * j + 2]; for (int k = 0; k < 3; k++) dir[k] += ww[c] * field[f][6 * j + 3 + k]; }
				float bent = bend(V(dir[0], dir[1], dir[2]), Q[i]), sh = fmaxf(1 + dn * e0 + hz * e1, 0.02f), q = sqrtf(bent * sh), miss = (ro * q - R[(size_t)i * (suns + 1) + f]) * scale; loss += miss * miss; float by = ro * sqrtf(bent) / (2 * sqrtf(sh)) * scale;
				for (int c = 0; c < 8; c++) { size_t j = 3 * it[c]; g[j] += miss * ww[c] * root[it[c]] * expf(x[j]) * q * scale; g[j + 1] += miss * ww[c] * by * dn; g[j + 2] += miss * ww[c] * by * hz; } }
			if (step == 1) before = loss; after = loss; float rate = 0.05f * (step < rounds / 2 ? 1 : 0.3f), c1 = 1 - powf(0.9f, step), c2 = 1 - powf(0.99f, step);
			for (size_t j = 0; j < 3 * all; j++) { g[j] += hold * x[j]; m1[j] = 0.9f * m1[j] + 0.1f * g[j]; m2[j] = 0.99f * m2[j] + 0.01f * g[j] * g[j]; x[j] -= rate * (m1[j] / c1) / (sqrtf(m2[j] / c2) + 1e-4f); x[j] = j % 3 ? fminf(fmaxf(x[j], -0.98f), 1.0f) : fminf(fmaxf(x[j], -1.2f), 0.45f); } }
		for (size_t i = 0; i < all; i++) { float k = expf(2 * x[3 * i]); for (int c = 0; c < 3; c++) field[f][6 * i + c] *= k; own[f][2 * i] = 1 + x[3 * i + 1]; own[f][2 * i + 1] = 1 + x[3 * i + 2]; }
		fprintf(stderr, "  %s %d: off by %.4f of its mean before, %.4f after (roots)\n", f ? "sun" : "sky", f, sqrt(before / n), sqrt(after / n)); free(root); free(x); free(m1); free(m2); free(g); }
	fprintf(stderr, "fitted in %.1f s\n", omp_get_wtime() - began); free(P); free(Q); free(R); free(at); free(w);
}

// The truth, as far as this world goes: paths of up to six bounces, with no volume anywhere.
static void truth(v3 p, v3 n, int paths, v3 *out, rng *r) {
	for (int s = 0; s <= suns; s++) out[s] = V(0, 0, 0); v3 a = unit(fabsf(n.y) < 0.9f ? cross(n, V(0, 1, 0)) : cross(n, V(1, 0, 0))), b = cross(n, a);
	for (int i = 0; i < paths; i++) { v3 o = p, m = n, ta = a, tb = b, w = V(1, 1, 1); float u0 = (i + rnd(r)) / paths, v0 = fmodf(i * 0.61803399f + rnd(r) / paths, 1.0f);
		for (int k = 0; k < 7; k++) { float u = k ? rnd(r) : u0, v = (k ? rnd(r) : v0) * 6.2831853f, q = sqrtf(u); v3 d = unit(add(add(mul(ta, q * cosf(v)), mul(tb, q * sinf(v))), mul(m, sqrtf(fmaxf(0, 1 - u))))); float t = 400; int h = hit(o, d, &t, 0, r);
			if (h < 0) { out[0] = add(out[0], d.y > 0 ? w : had(w, V(0.27f, 0.20f, 0.14f))); break; }
			tri *c = &T[h]; m = c->n; if (dot(m, d) > 0) m = mul(m, -1); o = add(add(o, mul(d, t)), mul(m, 2e-3f)); w = had(w, c->rho);
			for (int s = 0; s < suns; s++) { float g = dot(m, sun[s]); if (g > 0) { float far = 400; if (hit(o, sun[s], &far, 1, r) < 0) out[1 + s] = add(out[1 + s], mul(w, g)); } }
			ta = unit(fabsf(m.y) < 0.9f ? cross(m, V(0, 1, 0)) : cross(m, V(1, 0, 0))); tb = cross(m, ta); } }
	for (int s = 0; s <= suns; s++) out[s] = mul(out[s], 1.0f / paths);
}

static float grey(v3 c) { return c.x * 0.35f + c.y * 0.45f + c.z * 0.20f; }
static int up(const void *a, const void *b) { float x = *(const float *)a, y = *(const float *)b; return (x > y) - (x < y); }

static void judge(const char *marks, int points, int paths) {
	// Marks: eye x y z, target x y z, one to a line. Points are where rays through a 62 degree picture land.
	FILE *f = fopen(marks, "r"); float m[64][6]; int many = 0; while (many < 64 && fscanf(f, "%f %f %f %f %f %f", m[many], m[many] + 1, m[many] + 2, m[many] + 3, m[many] + 4, m[many] + 5) == 6) many++; fclose(f);
	v3 *P = malloc(12 * points), *Q = malloc(12 * points), *R = malloc(sizeof(v3) * points * (suns + 1)); int n = 0; rng r = {4711};
	for (int tries = 0; n < points && tries < points * 60; tries++) { float *k = m[n % many]; v3 o = V(k[0], k[1], k[2]), fw = unit(sub(V(k[3], k[4], k[5]), o)), rt = unit(cross(fw, V(0, 1, 0))), top = cross(rt, fw); float h = tanf(31 * (float)M_PI / 180); v3 d = unit(add(fw, add(mul(rt, (rnd(&r) * 2 - 1) * h * 16 / 9), mul(top, (rnd(&r) * 2 - 1) * h)))); float t = 60; int i = hit(o, d, &t, 0, &r); if (i < 0 || T[i].open > 0) continue; v3 a = T[i].n; if (dot(a, d) > 0) a = mul(a, -1); v3 p = add(add(o, mul(d, t)), mul(a, 2e-3f)); if (p.x < LOW.x || p.y < LOW.y || p.z < LOW.z || p.x > LOW.x + WIDE[0] || p.y > LOW.y + WIDE[1] || p.z > LOW.z + WIDE[2]) continue; P[n] = p; Q[n++] = a; }
	#pragma omp parallel for schedule(dynamic, 16)
	for (int i = 0; i < n; i++) { rng q = {i * 9176ull + 5}; next(&q); truth(P[i], Q[i], paths, R + (size_t)i * (suns + 1), &q); }
	// Against what the old game does: the same light everywhere, at its best possible level.
	float *e = malloc(4 * n); printf("%d points seen from %d marks, %d paths each\n", n, many, paths);
	for (int s = 0; s <= suns; s++) { double mean = 0; for (int i = 0; i < n; i++) mean += grey(R[i * (suns + 1) + s]); mean /= n; double var = 0; for (int i = 0; i < n; i++) var += pow(grey(R[i * (suns + 1) + s]) - mean, 2);
		printf("%s  mean %.4f  even light: rmse %.4f\n", s ? "sun" : "sky", mean, sqrt(var / n));
		for (int curved = 0; curved < 2; curved++) for (int o = 0; o < 4; o++) { CURVED = curved; OFFSET = (float[]){0.0f, 0.2f, 0.35f, 0.5f}[o]; double sq = 0, bias = 0; for (int i = 0; i < n; i++) { float d = grey(look_up(field[s], own[s], P[i], Q[i])) - grey(R[i * (suns + 1) + s]); sq += d * d; bias += d; e[i] = fabsf(d); } qsort(e, n, 4, up);
			printf("  %s, %.2f m off the wall: rmse %.4f  bias %+.4f  half within %.4f  95%% within %.4f  explains %.1f%%\n", curved ? "curved  " : "straight", OFFSET, sqrt(sq / n), bias / n, e[n / 2], e[(int)(n * 0.95)], 100 * (1 - sq / var)); } }
	CURVED = 1; OFFSET = 0.35f;
	static const char *KIND[5] = {"turned down", "upright, over 3.2 m", "upright, below", "level ground and roofs", "slanting"};
	for (int s = 0; s <= suns; s++) for (int k = 0; k < 5; k++) { double sq = 0, bias = 0, mean = 0, var = 0; int c = 0; for (int pass = 0; pass < 2; pass++) for (int i = 0; i < n; i++) { float y = Q[i].y; int kind = y < -0.5f ? 0 : fabsf(y) < 0.3f ? (P[i].y > 3.2f ? 1 : 2) : y > 0.8f ? 3 : 4; if (kind != k) continue; double t = grey(R[i * (suns + 1) + s]); if (!pass) { mean += t; c++; } else { double d = grey(look_up(field[s], own[s], P[i], Q[i])) - t; sq += d * d; bias += d; var += (t - mean / c) * (t - mean / c); } }
		if (c > 20) printf("%s %d  %-24s %5d points, mean %.4f: rmse %.4f  bias %+.4f  explains %.1f%%\n", s ? "sun" : "sky", s, KIND[k], c, mean / c, sqrt(sq / c), bias / c, 100 * (1 - sq / var)); }
	FILE *g = fopen("points.csv", "w"); fprintf(g, "x,y,z,nx,ny,nz"); for (int s = 0; s <= suns; s++) fprintf(g, ",true%d,ours%d", s, s); fprintf(g, "\n");
	for (int i = 0; i < n; i++) { fprintf(g, "%.3f,%.3f,%.3f,%.3f,%.3f,%.3f", P[i].x, P[i].y, P[i].z, Q[i].x, Q[i].y, Q[i].z); for (int s = 0; s <= suns; s++) fprintf(g, ",%.5f,%.5f", grey(R[i * (suns + 1) + s]), grey(look_up(field[s], own[s], P[i], Q[i]))); fprintf(g, "\n"); } fclose(g);
}

// ---------------------------------------------------------------- for the game
// Eight neighbours become one. Only to measure with: for the bounce this loses too much.
static void coarser(int f) {
	int M[3] = {N[0] / 2, N[1] / 2, N[2] / 2}; float *out = calloc((size_t)M[0] * M[1] * M[2] * 6, 4);
	for (int z = 0; z < M[2]; z++) for (int y = 0; y < M[1]; y++) for (int x = 0; x < M[0]; x++) { float *o = out + 6 * (x + M[0] * (y + (size_t)M[1] * z)); float way[3] = {0}, sum = 0; for (int c = 0; c < 8; c++) { const float *p = field[f] + 6 * ((size_t)(2 * x + (c & 1)) + N[0] * ((size_t)(2 * y + (c >> 1 & 1)) + N[1] * (size_t)(2 * z + (c >> 2)))); float g = p[0] * 0.35f + p[1] * 0.45f + p[2] * 0.20f; sum += g; for (int k = 0; k < 3; k++) { o[k] += p[k] / 8; way[k] += g * p[3 + k]; } } for (int k = 0; k < 3; k++) o[3 + k] = sum > 1e-9f ? way[k] / sum : 0; }
	free(field[f]); field[f] = out;
}
static uint8_t byte(float x) { return (uint8_t)(fminf(fmaxf(x, 0), 1) * 255 + 0.5f); }
// What the game keeps of a field: roots of the mean as eight bits each, and the direction as eight bits each.
static void eight_bits(int f, const int *M, float top, FILE *to) {
	size_t all = (size_t)M[0] * M[1] * M[2]; for (int half = 0; half < 2; half++) for (size_t i = 0; i < all; i++) { float *p = field[f] + 6 * i; uint8_t b[4] = {0, 0, 0, byte(own[f][2 * i + half] * 0.5f)}; for (int k = 0; k < 3; k++) b[k] = half ? byte(p[3 + k] * 0.5f + 0.5f) : byte(sqrtf(p[k] / top)); if (to) fwrite(b, 1, 4, to); if (half) for (int k = 0; k < 3; k++) p[3 + k] = (byte(p[3 + k] * 0.5f + 0.5f) / 255.0f - 0.5f) * 2; }
	for (size_t i = 0; i < all; i++) for (int k = 0; k < 3; k++) { float q = byte(sqrtf(field[f][6 * i + k] / top)) / 255.0f; field[f][6 * i + k] = q * q * top; }
}
static float plain(v3 n) { return 0.5f * (1 + n.y) + 0.105f * (1 - n.y); }  // An open field of trodden earth.

static void pack(const char *name, const char *which) {
	int keys = 0; for (const char *w = which; *w; w++) { int from = *w - '0'; if (from <= keys || from > suns) { fprintf(stderr, "suns to keep must rise, and be among the %d that were followed\n", suns); exit(2); } keys++; float *f = field[keys]; field[keys] = field[from]; field[from] = f; f = own[keys]; own[keys] = own[from]; own[from] = f; sun[keys - 1] = sun[from - 1]; }  // In rising order.
	// Eyes: what a child sees from here, on the average, of openness and of each sun's bounce, in three colours.
	// A place from which no ray gets out is inside a house, where nobody looks from. Every 2 m, standing in the street and on a roof.
	enum { EY = 2 }; const int EX = (int)(WIDE[0] / 2 + 0.5f), EZ = (int)(WIDE[2] / 2 + 0.5f); float (*eyes)[3 * (1 + SUNS)] = calloc(EY * EX * EZ, sizeof *eyes); const float HIGH[EY] = {LOW.y + 1.85f, LOW.y + 5.25f};
	#pragma omp parallel for collapse(2) schedule(dynamic, 4)
	for (int y = 0; y < EY; y++) for (int z = 0; z < EZ; z++) for (int x = 0; x < EX; x++) { rng r = {x + 100ull * z + 77777 * y}; next(&r); float sum[3 * (1 + SUNS)] = {0}, w = 0; int air = 0; v3 o = V(LOW.x + 2 * x + 1, HIGH[y], LOW.z + 2 * z + 1);
		for (int i = 0; i < 600; i++) { v3 d = on_ball(i, 600, 0); if (fabsf(d.y) > 0.62f) continue; float t = 45; int h = hit(o, d, &t, 0, &r); if (h < 0) { air++; continue; } if (t < 0.15f) continue; v3 n = T[h].n; if (dot(n, d) > 0) n = mul(n, -1); v3 p = add(o, mul(d, t)); w++; for (int f = 0; f <= keys; f++) { v3 e = look_up(field[f], own[f], p, n); float *q = &e.x; for (int k = 0; k < 3; k++) sum[3 * f + k] += f ? q[k] : logf(fmaxf(q[k] / plain(n), 0.02f)); } }
		for (int k = 0; k < 3 * (1 + keys); k++) eyes[x + EX * (z + EZ * y)][k] = w <= 30 || air < 4 ? (k < 3 ? -1 : 0) : k < 3 ? expf(sum[k] / w) : sum[k] / w; }
	int M[3] = {N[0], N[1], N[2]}; int32_t head[12] = {N[0], N[1], N[2], M[0], M[1], M[2], keys, EX, EY, EZ, 0, 0}; FILE *f = fopen(name, "wb"); fwrite("PJG2", 1, 4, f); fwrite(head, 4, 12, f); fwrite(&LOW, 4, 3, f); fwrite(WIDE, 4, 3, f); float tops[1 + SUNS];
	for (int k = 0; k <= keys; k++) { size_t all = k ? (size_t)M[0] * M[1] * M[2] : (size_t)N[0] * N[1] * N[2]; float top = 0; for (size_t i = 0; i < all; i++) for (int q = 0; q < 3; q++) top = fmaxf(top, field[k][6 * i + q]); tops[k] = top; }
	fwrite(tops, 4, 1 + keys, f); fwrite(sun, 12, keys, f);
	for (int y = 0; y < EY; y++) for (int z = 0; z < EZ; z++) for (int x = 0; x < EX; x++) fwrite(eyes[x + EX * (z + EZ * y)], 4, 3 * (1 + keys), f);
	for (int k = 0; k <= keys; k++) eight_bits(k, k ? M : N, tops[k], f);
	printf("packed %d suns, %ld bytes\n", keys, ftell(f)); fclose(f);
}

// What is lost on the way into the game: fewer points, eight bits, and the sun between two keys.
static void losses(const char *marks, int points, int paths, int keys) {
	FILE *f = fopen(marks, "r"); float m[64][6]; int many = 0; while (many < 64 && fscanf(f, "%f %f %f %f %f %f", m[many], m[many] + 1, m[many] + 2, m[many] + 3, m[many] + 4, m[many] + 5) == 6) many++; fclose(f);
	v3 *P = malloc(12 * points), *Q = malloc(12 * points), *R = malloc(sizeof(v3) * points * (suns + 1)); int n = 0; rng r = {90125};
	for (int tries = 0; n < points && tries < points * 60; tries++) { float *k = m[n % many]; v3 o = V(k[0], k[1], k[2]), fw = unit(sub(V(k[3], k[4], k[5]), o)), rt = unit(cross(fw, V(0, 1, 0))), top = cross(rt, fw); float h = tanf(31 * (float)M_PI / 180); v3 d = unit(add(fw, add(mul(rt, (rnd(&r) * 2 - 1) * h * 16 / 9), mul(top, (rnd(&r) * 2 - 1) * h)))); float t = 60; int i = hit(o, d, &t, 0, &r); if (i < 0 || T[i].open > 0) continue; v3 a = T[i].n; if (dot(a, d) > 0) a = mul(a, -1); v3 p = add(add(o, mul(d, t)), mul(a, 2e-3f)); if (p.x < LOW.x || p.y < LOW.y || p.z < LOW.z || p.x > LOW.x + WIDE[0] || p.y > LOW.y + WIDE[1] || p.z > LOW.z + WIDE[2]) continue; P[n] = p; Q[n++] = a; }
	#pragma omp parallel for schedule(dynamic, 16)
	for (int i = 0; i < n; i++) { rng q = {i * 9176ull + 5}; next(&q); truth(P[i], Q[i], paths, R + (size_t)i * (suns + 1), &q); }
	float h = H; int full[3] = {N[0], N[1], N[2]}, M[3] = {N[0] / 2, N[1] / 2, N[2] / 2}; size_t all = (size_t)N[0] * N[1] * N[2];
	static const char *NAMES[3] = {"as baked", "at half the points", "in eight bits, as the game reads it"};
	for (int stage = 0; stage < 3; stage++) { printf("%s\n", NAMES[stage]);
		for (int s = 0; s <= suns; s++) { float *mine = field[s]; field[s] = malloc(all * 24); memcpy(field[s], mine, all * 24); H = h; memcpy(N, full, 12);
			float *bent = own[s]; if (stage == 1) { coarser(s); own[s] = NULL; H = 2 * h; memcpy(N, M, 12); }
			if (stage == 2) { float top = 0; for (size_t i = 0; i < all; i++) for (int q = 0; q < 3; q++) top = fmaxf(top, field[s][6 * i + q]); eight_bits(s, full, top, NULL); }
			double mean = 0, var = 0, sq = 0, bias = 0; for (int i = 0; i < n; i++) mean += grey(R[i * (suns + 1) + s]); mean /= n; for (int i = 0; i < n; i++) { double t = grey(R[i * (suns + 1) + s]), d = grey(look_up(field[s], own[s], P[i], Q[i])) - t; var += (t - mean) * (t - mean); sq += d * d; bias += d; }
			printf("  %-4s %2d  mean %.4f  bias %+.4f  rmse %.4f  explains %.1f%%\n", s ? "sun" : "sky", s, mean, bias / n, sqrt(sq / n), 100 * (1 - sq / var)); free(field[s]); field[s] = mine; own[s] = bent; } }
	H = h; memcpy(N, full, 12);
	int mid[2][3] = {{4, 5, keys + 1}, {5, 6, keys + 2}}; for (int k = 0; k < 2 && keys + 2 <= suns; k++) { double sq = 0, self = 0, mean = 0, var = 0; int a = mid[k][0], b = mid[k][1], c = mid[k][2]; for (int i = 0; i < n; i++) mean += grey(R[i * (suns + 1) + c]); mean /= n; for (int i = 0; i < n; i++) { double t = grey(R[i * (suns + 1) + c]), l = 0.5 * (grey(look_up(field[a], own[a], P[i], Q[i])) + grey(look_up(field[b], own[b], P[i], Q[i]))), o = grey(look_up(field[c], own[c], P[i], Q[i])); sq += (l - t) * (l - t); self += (o - t) * (o - t); var += (t - mean) * (t - mean); }
		printf("half way between suns %d and %d: mean %.4f, mixed rmse %.4f explains %.1f%%, a key of its own %.4f explains %.1f%%\n", a, b, mean, sqrt(sq / n), 100 * (1 - sq / var), sqrt(self / n), 100 * (1 - self / var)); }
}

int main(int c, char **v) {
	if (c < 4) { fprintf(stderr, "see the head of bake.c\n"); return 2; } double began = omp_get_wtime(); load(v[1]); fprintf(stderr, "ready after %.1f s\n", omp_get_wtime() - began);
	if (getenv("BOX") && sscanf(getenv("BOX"), "%f %f %f %f %f %f", &LOW.x, &LOW.y, &LOW.z, WIDE, WIDE + 1, WIDE + 2) != 6) return 2;
	if (getenv("CELL")) H = atof(getenv("CELL")); int rays = getenv("RAYS") ? atoi(getenv("RAYS")) : 256;
	if (!strcmp(v[2], "above")) { int w = 960, h = 1180; uint8_t *p = malloc(w * h); 
		#pragma omp parallel for
		for (int j = 0; j < h; j++) for (int i = 0; i < w; i++) { rng r = {i * 31ull + j}; v3 o = V(-48 + (i + 0.5f) * 0.1f, 30, -52 + (j + 0.5f) * 0.1f); float t = 40; int k = hit(o, V(1e-6f, -1, 1e-6f), &t, 0, &r); float y = k < 0 ? 0 : 30 - t; p[j * w + i] = (uint8_t)fminf(255, fmaxf(0, (y + 0.5f) * 22)); }
		FILE *f = fopen(v[3], "wb"); fprintf(f, "P5 %d %d 255\n", w, h); fwrite(p, 1, w * h, f); fclose(f); return 0; }
	if (!strcmp(v[2], "volume")) { for (int i = 4; i < c && suns < SUNS; i++) { float el, az; if (sscanf(v[i], "%f,%f", &el, &az) == 2) sun[suns++] = toward(el, az); } size_up(); bake(rays, 4); keep(v[3]); }
	if (!strcmp(v[2], "fit")) { fetch(v[3]); fit(getenv("PER") ? atoi(getenv("PER")) : 14, getenv("GATHER") ? atoi(getenv("GATHER")) : 64, 160); keep(v[4]); }
	if (!strcmp(v[2], "judge")) { fetch(v[3]); judge(v[4], c > 5 ? atoi(v[5]) : 4000, c > 6 ? atoi(v[6]) : 512); }
	if (!strcmp(v[2], "pack")) { fetch(v[3]); pack(v[4], v[5]); }
	if (!strcmp(v[2], "losses")) { fetch(v[3]); losses(v[4], atoi(v[5]), atoi(v[6]), atoi(v[7])); }
	fprintf(stderr, "done after %.1f s\n", omp_get_wtime() - began); return 0;
}
