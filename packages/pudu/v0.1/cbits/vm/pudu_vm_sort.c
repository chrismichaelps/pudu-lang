/*
 * Layer 4: pudu_vm_sort.c — In-place C11 introsort for unboxed int64_t arrays.
 *
 * Combines median-of-three quicksort, heapsort depth guard, and insertion sort
 * for small partitions. Zero heap allocations and deterministic worst-case
 * bounds without relying on platform qsort variance.
 *
 * Dependencies: Layer 0 (pudu_vm_isa.h).
 */

#include "pudu_vm_isa.h"

#include <stdlib.h>
#include <string.h>

static inline int less_i64(int64_t a, int64_t b, int desc) {
  return desc ? (a > b) : (a < b);
}

static inline void swap_i64(int64_t *a, int64_t *b) {
  int64_t t = *a; *a = *b; *b = t;
}

static void insertion_sort_i64(int64_t *arr, size_t n, int desc) {
  for (size_t i = 1; i < n; i++) {
    int64_t key = arr[i];
    size_t j = i;
    while (j > 0 && less_i64(key, arr[j - 1], desc)) {
      arr[j] = arr[j - 1];
      j--;
    }
    arr[j] = key;
  }
}

static void sift_down_i64(int64_t *arr, size_t root, size_t n, int desc) {
  for (;;) {
    size_t left = root * 2 + 1;
    if (left >= n) break;
    size_t best = root;
    if (less_i64(arr[best], arr[left], desc)) best = left;
    size_t right = left + 1;
    if (right < n && less_i64(arr[best], arr[right], desc)) best = right;
    if (best == root) break;
    swap_i64(&arr[root], &arr[best]);
    root = best;
  }
}

static void heapsort_i64(int64_t *arr, size_t n, int desc) {
  if (n < 2) return;
  for (size_t i = n / 2; i > 0; i--) {
    sift_down_i64(arr, i - 1, n, desc);
  }
  for (size_t end = n - 1; end > 0; end--) {
    swap_i64(&arr[0], &arr[end]);
    sift_down_i64(arr, 0, end, desc);
  }
}

static void introsort_i64(int64_t *arr, size_t n, int depth_limit, int desc) {
  while (n > 24) {
    if (depth_limit == 0) {
      heapsort_i64(arr, n, desc);
      return;
    }
    depth_limit--;

    /* Median-of-three pivot selection. */
    size_t mid = n >> 1;
    if (less_i64(arr[mid], arr[0], desc)) swap_i64(&arr[mid], &arr[0]);
    if (less_i64(arr[n - 1], arr[0], desc)) swap_i64(&arr[n - 1], &arr[0]);
    if (less_i64(arr[n - 1], arr[mid], desc)) swap_i64(&arr[n - 1], &arr[mid]);
    int64_t pivot = arr[mid];

    size_t i = 0;
    size_t j = n - 1;
    for (;;) {
      while (less_i64(arr[i], pivot, desc)) i++;
      while (less_i64(pivot, arr[j], desc)) j--;
      if (i >= j) break;
      swap_i64(&arr[i], &arr[j]);
      i++;
      j--;
    }

    size_t left_n = j + 1;
    size_t right_n = n - left_n;
    if (left_n < right_n) {
      introsort_i64(arr, left_n, depth_limit, desc);
      arr += left_n;
      n = right_n;
    } else {
      introsort_i64(arr + left_n, right_n, depth_limit, desc);
      n = left_n;
    }
  }
  if (n > 1) insertion_sort_i64(arr, n, desc);
}

/* Adaptive 8-bit LSD radix sort over signed 64-bit integers.
 * Uses the order-preserving sign-bit XOR transform and builds all 8 byte
 * histograms in a single pass, skipping any byte lane that is uniform across
 * the input array. Returns 1 on success, 0 if scratch allocation fails. */
static int radix_sort_i64(int64_t * restrict arr, size_t n, int desc) {
  uint64_t *tmp = (uint64_t *)malloc(n * sizeof(uint64_t));
  if (!tmp) return 0;

  const uint64_t mask = desc ? 0x7FFFFFFFFFFFFFFFULL : 0x8000000000000000ULL;
  uint32_t counts[8][256];
  memset(counts, 0, sizeof(counts));

  uint64_t *src = (uint64_t *)arr;
  for (size_t i = 0; i < n; i++) {
    uint64_t k = src[i] ^ mask;
    src[i] = k;
    counts[0][(k >>  0) & 0xFFU]++;
    counts[1][(k >>  8) & 0xFFU]++;
    counts[2][(k >> 16) & 0xFFU]++;
    counts[3][(k >> 24) & 0xFFU]++;
    counts[4][(k >> 32) & 0xFFU]++;
    counts[5][(k >> 40) & 0xFFU]++;
    counts[6][(k >> 48) & 0xFFU]++;
    counts[7][(k >> 56) & 0xFFU]++;
  }

  uint64_t *cur = src;
  uint64_t *dst = tmp;
  for (int pass = 0; pass < 8; pass++) {
    uint32_t *c = counts[pass];
    uint32_t first_byte = (uint32_t)((cur[0] >> (pass * 8)) & 0xFFU);
    if (c[first_byte] == (uint32_t)n) continue;

    uint32_t sum = 0;
    for (int b = 0; b < 256; b++) {
      uint32_t v = c[b];
      c[b] = sum;
      sum += v;
    }
    int shift = pass * 8;
    for (size_t i = 0; i < n; i++) {
      uint64_t k = cur[i];
      dst[c[(k >> shift) & 0xFFU]++] = k;
    }
    uint64_t *swap_p = cur;
    cur = dst;
    dst = swap_p;
  }

  if (cur == src) {
    for (size_t i = 0; i < n; i++) src[i] ^= mask;
  } else {
    for (size_t i = 0; i < n; i++) src[i] = cur[i] ^ mask;
  }

  free(tmp);
  return 1;
}

void pudu_vm_sort_i64(int64_t * restrict arr, int64_t len, int32_t descending) {
  if (!arr || len <= 1) return;
  size_t n = (size_t)len;
  int desc = descending ? 1 : 0;
  if (n >= 256 && n <= 0x7FFFFFFFU && radix_sort_i64(arr, n, desc)) return;
  int depth = 0;
  for (size_t k = n; k > 1; k >>= 1) depth += 2;
  introsort_i64(arr, n, depth, desc);
}
