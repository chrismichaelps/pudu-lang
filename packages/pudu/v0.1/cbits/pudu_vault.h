#ifndef PUDU_VAULT_H
#define PUDU_VAULT_H

#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

/* Status codes returned by pudu_vault_* functions. */
enum {
  PUDU_VAULT_OK = 0,
  PUDU_VAULT_NOT_FOUND = -1,
  PUDU_VAULT_UNAVAILABLE = -2,
  PUDU_VAULT_FAILED = -3
};

/* Returns 1 when an in-process OS credential store is available, else 0. */
int32_t pudu_vault_available(void);

/* Stores or replaces `secret` under `(service, account)`. */
int32_t pudu_vault_store(const char *service, const char *account, const uint8_t *secret, size_t secret_len);

/* Reads the secret for `(service, account)`. Returns byte length >= 0, or a
   negative PUDU_VAULT_* code. Pass out == NULL to measure required bytes. */
int64_t pudu_vault_read(const char *service, const char *account, uint8_t *out, size_t capacity);

/* Deletes the secret for `(service, account)`. */
int32_t pudu_vault_delete(const char *service, const char *account);

#ifdef __cplusplus
}
#endif

#endif
