#include <stdint.h>
#include "blst/bindings/blst.h"
#include <string.h>

static int g1_load(blst_p1 *out, const unsigned char in[48]) {
  blst_p1_affine a;
  if (blst_p1_uncompress(&a, in) != BLST_SUCCESS) return 1;
  blst_p1_from_affine(out, &a);
  return 0;
}
static int g2_load(blst_p2 *out, const unsigned char in[96]) {
  blst_p2_affine a;
  if (blst_p2_uncompress(&a, in) != BLST_SUCCESS) return 1;
  blst_p2_from_affine(out, &a);
  return 0;
}
static int g1_store(blst_p1 *p, unsigned char out[48]) {
  blst_p1_affine a;
  blst_p1_to_affine(&a, p);
  blst_p1_compress(out, p);
  return 0;
}
static int g2_store(blst_p2 *p, unsigned char out[96]) {
  blst_p2_affine a;
  blst_p2_to_affine(&a, p);
  blst_p2_compress(out, p);
  return 0;
}
static void scalar_load(blst_scalar *s, const unsigned char in[32]) {
  blst_scalar_from_bendian(s, in);
}

int mb_bls_g1_add(const unsigned char *a, const unsigned char *b, unsigned char *out) {
  blst_p1 x, y;
  if (g1_load(&x, a) || g1_load(&y, b)) return 1;
  blst_p1_add_or_double(&x, &x, &y);
  return g1_store(&x, out);
}
int mb_bls_g1_neg(const unsigned char *a, unsigned char *out) {
  blst_p1 x;
  if (g1_load(&x, a)) return 1;
  blst_p1_cneg(&x, true);
  return g1_store(&x, out);
}
int mb_bls_g1_mul(const unsigned char *a, const unsigned char *s, unsigned char *out) {
  blst_p1 x;
  blst_scalar k;
  if (g1_load(&x, a)) return 1;
  scalar_load(&k, s);
  blst_p1_mult(&x, &x, k.b, 256);
  return g1_store(&x, out);
}
int mb_bls_g1_equal(const unsigned char *a, const unsigned char *b) {
  blst_p1 x, y;
  if (g1_load(&x, a) || g1_load(&y, b)) return -1;
  return blst_p1_is_equal(&x, &y) ? 1 : 0;
}
int mb_bls_g1_hash(const unsigned char *msg, int32_t mlen, const unsigned char *dst, int32_t dlen, unsigned char *out) {
  blst_p1 x;
  blst_hash_to_g1(&x, msg, mlen, dst, dlen, NULL, 0);
  return g1_store(&x, out);
}
int mb_bls_g1_msm(const unsigned char *data, int32_t n, unsigned char *out) {
  blst_p1 acc;
  int have = 0;
  for (size_t i = 0; i < n; i++) {
    const unsigned char *p = data + i * 80;
    const unsigned char *s = p + 48;
    blst_p1 x;
    blst_scalar k;
    if (g1_load(&x, p)) return 1;
    scalar_load(&k, s);
    blst_p1_mult(&x, &x, k.b, 256);
    if (!have) { acc = x; have = 1; }
    else blst_p1_add_or_double(&acc, &acc, &x);
  }
  if (!have) {
    blst_p1_affine inf;
    memset(&inf, 0, sizeof(inf));
    blst_p1_from_affine(&acc, &inf);
  }
  return g1_store(&acc, out);
}

int mb_bls_g1_canon(const unsigned char *a, unsigned char *out) {
  blst_p1 x;
  if (g1_load(&x, a)) return 1;
  return g1_store(&x, out);
}
int mb_bls_g2_canon(const unsigned char *a, unsigned char *out) {
  blst_p2 x;
  if (g2_load(&x, a)) return 1;
  return g2_store(&x, out);
}

int mb_bls_g2_add(const unsigned char *a, const unsigned char *b, unsigned char *out) {
  blst_p2 x, y;
  if (g2_load(&x, a) || g2_load(&y, b)) return 1;
  blst_p2_add_or_double(&x, &x, &y);
  return g2_store(&x, out);
}
int mb_bls_g2_neg(const unsigned char *a, unsigned char *out) {
  blst_p2 x;
  if (g2_load(&x, a)) return 1;
  blst_p2_cneg(&x, true);
  return g2_store(&x, out);
}
int mb_bls_g2_mul(const unsigned char *a, const unsigned char *s, unsigned char *out) {
  blst_p2 x;
  blst_scalar k;
  if (g2_load(&x, a)) return 1;
  scalar_load(&k, s);
  blst_p2_mult(&x, &x, k.b, 256);
  return g2_store(&x, out);
}
int mb_bls_g2_equal(const unsigned char *a, const unsigned char *b) {
  blst_p2 x, y;
  if (g2_load(&x, a) || g2_load(&y, b)) return -1;
  return blst_p2_is_equal(&x, &y) ? 1 : 0;
}
int mb_bls_g2_hash(const unsigned char *msg, int32_t mlen, const unsigned char *dst, int32_t dlen, unsigned char *out) {
  blst_p2 x;
  blst_hash_to_g2(&x, msg, mlen, dst, dlen, NULL, 0);
  return g2_store(&x, out);
}
int mb_bls_g2_msm(const unsigned char *data, int32_t n, unsigned char *out) {
  blst_p2 acc;
  int have = 0;
  for (size_t i = 0; i < n; i++) {
    const unsigned char *p = data + i * 128;
    const unsigned char *s = p + 96;
    blst_p2 x;
    blst_scalar k;
    if (g2_load(&x, p)) return 1;
    scalar_load(&k, s);
    blst_p2_mult(&x, &x, k.b, 256);
    if (!have) { acc = x; have = 1; }
    else blst_p2_add_or_double(&acc, &acc, &x);
  }
  if (!have) {
    blst_p2_affine inf;
    memset(&inf, 0, sizeof(inf));
    blst_p2_from_affine(&acc, &inf);
  }
  return g2_store(&acc, out);
}

int mb_bls_miller(const unsigned char *g1, const unsigned char *g2, unsigned char *out) {
  blst_p1_affine p;
  blst_p2_affine q;
  blst_fp12 r;
  if (blst_p1_uncompress(&p, g1) != BLST_SUCCESS) return 1;
  if (blst_p2_uncompress(&q, g2) != BLST_SUCCESS) return 1;
  blst_miller_loop(&r, &q, &p);
  memcpy(out, &r, sizeof(r));
  return 0;
}
int mb_bls_mul_ml(const unsigned char *a, const unsigned char *b, unsigned char *out) {
  blst_fp12 x, y;
  memcpy(&x, a, sizeof(x));
  memcpy(&y, b, sizeof(y));
  blst_fp12_mul(&x, &x, &y);
  memcpy(out, &x, sizeof(x));
  return 0;
}
int mb_bls_final_verify(const unsigned char *a, const unsigned char *b) {
  blst_fp12 x, y;
  memcpy(&x, a, sizeof(x));
  memcpy(&y, b, sizeof(y));
  return blst_fp12_finalverify(&x, &y) ? 1 : 0;
}
