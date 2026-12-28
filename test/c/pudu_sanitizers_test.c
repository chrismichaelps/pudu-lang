/* ASan + UBSan stress harness covering cbits/pudu_sys.c and cbits/vm/. */
#if defined(__linux__) && !defined(_GNU_SOURCE)
#define _GNU_SOURCE
#endif

#include <assert.h>
#include <errno.h>
#include <pthread.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>

#include "pudu_sys.c"
#include "vm/pudu_vm_isa.h"
#include "vm/pudu_vm_verify.h"

/* External VM kernel entry points linked from cbits/vm translation units. */
static inline uint64_t enc_insn(uint8_t op, uint16_t dst, uint16_t s1, uint16_t s2) {
  return (uint64_t)op | ((uint64_t)dst << 8) | ((uint64_t)s1 << 24) | ((uint64_t)s2 << 40);
}
extern int32_t pudu_vm_exec(const uint64_t *code, int64_t *regs, int64_t limit, const int32_t *running, int32_t *fault_pc);
extern int64_t pudu_vm_html_escape(const uint8_t *src, int64_t src_len, uint8_t *dst, int64_t dst_cap);
extern int64_t pudu_vm_json_escape(const uint8_t *src, int64_t src_len, uint8_t *dst, int64_t dst_cap);
extern void pudu_vm_sort_i64(int64_t *arr, int64_t len, int32_t descending);
extern uint64_t pudu_vm_checksum_update(int32_t kind, uint64_t previous, const uint8_t *data, int64_t len);

typedef struct {
  int tid;
  uint64_t counter_addr;
} worker_arg_t;

static void *sys_worker(void *arg) {
  worker_arg_t *w = (worker_arg_t *)arg;
  for (int i = 0; i < 10000; ++i) {
    pudu_sys_atomic_fetch_add_i64(w->counter_addr, 1, 4);
  }
  int code = (w->tid % 2 == 0) ? ENOENT : EINVAL;
  pudu_sys_errno_set(code);
  assert(pudu_sys_errno_get() == code);
  const char *msg = NULL;
  assert(pudu_sys_strerror(code, &msg) == 0 && msg != NULL && msg[0] != '\0');

  uint8_t sample[64];
  for (int i = 0; i < 64; ++i) sample[i] = (uint8_t)(i + w->tid);
  const char *hex = NULL;
  assert(pudu_sys_ptr_read_hex((uint64_t)(uintptr_t)sample, 64, &hex) == 0);
  assert(strlen(hex) == 128);

  /* Exercise concurrent CRC32 table initialization. */
  uint64_t c = pudu_vm_checksum_update(0, 0ULL, sample, 64);
  assert(c != 0ULL);
  return NULL;
}

static void test_sys_shim(void) {
  const size_t n = sizeof(pudu_sys_table) / sizeof(pudu_sys_table[0]);
  for (size_t i = 0; i < n; ++i) {
    if (i > 0) assert(strcmp(pudu_sys_table[i - 1].name, pudu_sys_table[i].name) < 0);
    assert(pudu_sys_symbol(pudu_sys_table[i].name) == pudu_sys_table[i].fn);
  }
  assert(pudu_sys_symbol("nonexistent_symbol") == NULL);
  assert(pudu_sys_symbol(NULL) == NULL);

  /* MMIO null and alignment guards must never trigger UB. */
  pudu_sys_errno_set(0);
  assert(pudu_sys_mmio_read_u32(0) == 0 && pudu_sys_errno_get() == EINVAL);
  uint64_t buf = pudu_sys_c_aligned_alloc(16, 32);
  assert(buf != 0);
  pudu_sys_errno_set(0);
  assert(pudu_sys_mmio_read_u32(buf + 1) == 0 && pudu_sys_errno_get() == EINVAL);
  pudu_sys_errno_set(0);
  assert(pudu_sys_mmio_read_u64(buf + 4) == 0 && pudu_sys_errno_get() == EINVAL);
  pudu_sys_mmio_write_u32(buf, 0xCAFEBABEU);
  assert(pudu_sys_mmio_read_u32(buf) == 0xCAFEBABEU);
  pudu_sys_c_aligned_free(buf);

  /* Multi-threaded atomics, errno isolation, and zero-leak thread exit. */
  uint64_t counter = pudu_sys_c_aligned_alloc(8, 8);
  assert(counter != 0);
  pudu_sys_atomic_store_i64(counter, 0, 4);
  pthread_t threads[8];
  worker_arg_t args[8];
  for (int i = 0; i < 8; ++i) {
    args[i].tid = i;
    args[i].counter_addr = counter;
    assert(pthread_create(&threads[i], NULL, sys_worker, &args[i]) == 0);
  }
  for (int i = 0; i < 8; ++i) assert(pthread_join(threads[i], NULL) == 0);
  assert(pudu_sys_atomic_load_i64(counter, 4) == 80000);
  pudu_sys_c_aligned_free(counter);
}

static void test_vm_kernels(void) {
  /* 1. Verify simple VM program executes cleanly without UB. */
  uint64_t code[6];
  code[0] = enc_insn(PUDU_OP_LOAD_IMM, 0, 0, 0);
  code[1] = 40ULL;
  code[2] = enc_insn(PUDU_OP_LOAD_IMM, 1, 0, 0);
  code[3] = 2ULL;
  code[4] = enc_insn(PUDU_OP_ADD, 0, 0, 1);
  code[5] = enc_insn(PUDU_OP_HALT, 0, 0, 0);
  int64_t regs[8] = {0};
  int32_t fault_pc = -1;
  assert(pudu_vm_verify(code, 6, 8, PUDU_OP_COUNT - 1U) == PUDU_VERIFY_OK);
  assert(pudu_vm_exec(code, regs, 1000, NULL, &fault_pc) == PUDU_VM_OK);
  assert(regs[0] == 42);

  /* 2. Verify HTML and JSON escapers never write past destination capacity. */
  const uint8_t html_in[] = "<script>\"&'</script>";
  uint8_t small_dst[8];
  assert(pudu_vm_html_escape(html_in, (int64_t)(sizeof(html_in) - 1), small_dst, 8) == -2);
  assert(pudu_vm_json_escape(html_in, (int64_t)(sizeof(html_in) - 1), small_dst, 8) == -2);

  uint8_t big_dst[256];
  int64_t hlen = pudu_vm_html_escape(html_in, (int64_t)(sizeof(html_in) - 1), big_dst, 256);
  assert(hlen > 0 && hlen < 256);
  int64_t jlen = pudu_vm_json_escape(html_in, (int64_t)(sizeof(html_in) - 1), big_dst, 256);
  assert(jlen > 0 && jlen < 256);

  /* 3. Verify hybrid sort on reversed array. */
  int64_t arr[512];
  for (int i = 0; i < 512; ++i) arr[i] = 512 - i;
  pudu_vm_sort_i64(arr, 512, 0);
  for (int i = 1; i < 512; ++i) assert(arr[i - 1] <= arr[i]);

  /* 4. Verify checksum consistency. */
  const uint8_t msg[] = "pudu-sanitizer-suite";
  assert(pudu_vm_checksum_update(0, 0ULL, msg, (int64_t)(sizeof(msg) - 1)) != 0ULL);
}

int main(void) {
  test_sys_shim();
  test_vm_kernels();
  printf("PUDU_SANITIZERS_ALL_OK\n");
  return 0;
}
