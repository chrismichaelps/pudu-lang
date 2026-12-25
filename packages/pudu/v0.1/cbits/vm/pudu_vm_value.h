/*
 * Layer 1: pudu_vm_value.h — Compact 16-byte tagged register value and
 * PuduValKind Factory.
 *
 * Dependencies: Layer 0 (pudu_vm_isa.h).
 */

#ifndef PUDU_VM_VALUE_H
#define PUDU_VM_VALUE_H

#include "pudu_vm_isa.h"

typedef enum {
  PUDU_VAL_UNIT    = 0,
  PUDU_VAL_BOOL    = 1,
  PUDU_VAL_INT     = 2,
  PUDU_VAL_FLOAT   = 3,
  PUDU_VAL_STR     = 4,
  PUDU_VAL_BYTES   = 5,
  PUDU_VAL_ARRAY   = 6,
  PUDU_VAL_RECORD  = 7,
  PUDU_VAL_VARIANT = 8,
  PUDU_VAL_CLOSURE = 9,
  PUDU_VAL_MAP     = 10
} pudu_val_kind_t;

/* Set in the kind of an array's or record's slot: nothing else points at the
   storage the slot points at. A register's kind never carries it. */
#define PUDU_VAL_SOLE 0x80000000U

typedef struct pudu_val pudu_val_t;

typedef union {
  int64_t        i;
  double         f;
  const uint8_t *bytes;
  pudu_val_t    *items;
  struct pudu_map *map;
  uint32_t       pc;
} pudu_val_payload_t;

struct pudu_val {
  uint32_t           kind;
  uint32_t           len; /* byte length, element count, field count, or variant tag */
  pudu_val_payload_t as;
};

/* Factory pattern for constructing tagged values by PuduValKind. */
static inline pudu_val_t pudu_val_make(pudu_val_kind_t kind, uint32_t len, pudu_val_payload_t payload) {
  pudu_val_t v;
  v.kind = (uint32_t)kind;
  v.len  = len;
  v.as   = payload;
  return v;
}

static inline pudu_val_t pudu_val_unit(void) {
  pudu_val_payload_t p; p.i = 0;
  return pudu_val_make(PUDU_VAL_UNIT, 0, p);
}

static inline pudu_val_t pudu_val_bool(int b) {
  pudu_val_payload_t p; p.i = b ? 1 : 0;
  return pudu_val_make(PUDU_VAL_BOOL, 0, p);
}

static inline pudu_val_t pudu_val_int(int64_t x) {
  pudu_val_payload_t p; p.i = x;
  return pudu_val_make(PUDU_VAL_INT, 0, p);
}

static inline pudu_val_t pudu_val_float(double x) {
  pudu_val_payload_t p; p.f = x;
  return pudu_val_make(PUDU_VAL_FLOAT, 0, p);
}

static inline pudu_val_t pudu_val_str(const uint8_t *ptr, uint32_t len) {
  pudu_val_payload_t p; p.bytes = ptr;
  return pudu_val_make(PUDU_VAL_STR, len, p);
}

static inline pudu_val_t pudu_val_bytes(const uint8_t *ptr, uint32_t len) {
  pudu_val_payload_t p; p.bytes = ptr;
  return pudu_val_make(PUDU_VAL_BYTES, len, p);
}

static inline pudu_val_t pudu_val_array(pudu_val_t *items, uint32_t len) {
  pudu_val_payload_t p; p.items = items;
  return pudu_val_make(PUDU_VAL_ARRAY, len, p);
}

static inline pudu_val_t pudu_val_record(pudu_val_t *fields, uint32_t count) {
  pudu_val_payload_t p; p.items = fields;
  return pudu_val_make(PUDU_VAL_RECORD, count, p);
}

#endif /* PUDU_VM_VALUE_H */
