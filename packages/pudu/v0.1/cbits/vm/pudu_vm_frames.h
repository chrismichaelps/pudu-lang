/*
 * Layer 2: pudu_vm_frames.h — Fixed-capacity register-window call stack for
 * OP_CALL, OP_TAILCALL, and OP_RET with zero heap allocation.
 *
 * Dependencies: Layer 0 (pudu_vm_isa.h), Layer 1 (pudu_vm_value.h).
 */

#ifndef PUDU_VM_FRAMES_H
#define PUDU_VM_FRAMES_H

#include "pudu_vm_isa.h"
#include "pudu_vm_value.h"

#define PUDU_VM_MAX_FRAMES 4100U

typedef struct {
  const uint64_t *return_pc;
  uint32_t        base_reg;
  uint16_t        dst_reg;
} pudu_vm_frame_t;

typedef struct {
  pudu_vm_frame_t frames[PUDU_VM_MAX_FRAMES];
  uint32_t        depth;
} pudu_vm_stack_t;

static inline void pudu_vm_stack_init(pudu_vm_stack_t *s) {
  s->depth = 0;
}

static inline pudu_vm_fault_t pudu_vm_stack_push(
    pudu_vm_stack_t *s, const uint64_t *ret_pc, uint32_t base_reg, uint16_t dst_reg)
{
  if (PUDU_UNLIKELY(s->depth >= PUDU_VM_MAX_FRAMES)) {
    return PUDU_VM_STACK_OVERFLOW;
  }
  pudu_vm_frame_t *f = &s->frames[s->depth++];
  f->return_pc = ret_pc;
  f->base_reg  = base_reg;
  f->dst_reg   = dst_reg;
  return PUDU_VM_OK;
}

static inline int pudu_vm_stack_pop(pudu_vm_stack_t *s, pudu_vm_frame_t *out) {
  if (s->depth == 0) return 0;
  *out = s->frames[--s->depth];
  return 1;
}

#endif /* PUDU_VM_FRAMES_H */
