#include "pudu_vault.h"

#include <stdlib.h>
#include <string.h>

#if defined(__APPLE__)

#include <CoreFoundation/CoreFoundation.h>
#include <Security/Security.h>

static CFStringRef pudu_cf_str(const char *utf8) {
  return CFStringCreateWithCString(kCFAllocatorDefault, utf8, kCFStringEncodingUTF8);
}

static CFDictionaryRef pudu_keychain_query(const char *service, const char *account, int want_data) {
  CFStringRef svc = pudu_cf_str(service);
  CFStringRef acct = pudu_cf_str(account);
  if (svc == NULL || acct == NULL) {
    if (svc != NULL) CFRelease(svc);
    if (acct != NULL) CFRelease(acct);
    return NULL;
  }
  const void *keys[5];
  const void *vals[5];
  CFIndex count = 0;
  keys[count] = kSecClass; vals[count] = kSecClassGenericPassword; count++;
  keys[count] = kSecAttrService; vals[count] = svc; count++;
  keys[count] = kSecAttrAccount; vals[count] = acct; count++;
  if (want_data) {
    keys[count] = kSecReturnData; vals[count] = kCFBooleanTrue; count++;
    keys[count] = kSecMatchLimit; vals[count] = kSecMatchLimitOne; count++;
  }
  CFDictionaryRef dict = CFDictionaryCreate(
      kCFAllocatorDefault, keys, vals, count,
      &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
  CFRelease(svc);
  CFRelease(acct);
  return dict;
}

int32_t pudu_vault_available(void) { return 1; }

int32_t pudu_vault_store(const char *service, const char *account, const uint8_t *secret, size_t secret_len) {
  if (service == NULL || account == NULL || (secret == NULL && secret_len > 0)) return PUDU_VAULT_FAILED;
  CFStringRef svc = pudu_cf_str(service);
  CFStringRef acct = pudu_cf_str(account);
  CFDataRef data = CFDataCreate(kCFAllocatorDefault, secret != NULL ? secret : (const uint8_t *)"", (CFIndex)secret_len);
  if (svc == NULL || acct == NULL || data == NULL) {
    if (svc != NULL) CFRelease(svc);
    if (acct != NULL) CFRelease(acct);
    if (data != NULL) CFRelease(data);
    return PUDU_VAULT_FAILED;
  }
  const void *add_keys[4] = { kSecClass, kSecAttrService, kSecAttrAccount, kSecValueData };
  const void *add_vals[4] = { kSecClassGenericPassword, svc, acct, data };
  CFDictionaryRef add_dict = CFDictionaryCreate(
      kCFAllocatorDefault, add_keys, add_vals, 4,
      &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
  OSStatus status = SecItemAdd(add_dict, NULL);
  CFRelease(add_dict);
  if (status == errSecDuplicateItem) {
    const void *q_keys[3] = { kSecClass, kSecAttrService, kSecAttrAccount };
    const void *q_vals[3] = { kSecClassGenericPassword, svc, acct };
    CFDictionaryRef query = CFDictionaryCreate(
        kCFAllocatorDefault, q_keys, q_vals, 3,
        &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
    const void *u_keys[1] = { kSecValueData };
    const void *u_vals[1] = { data };
    CFDictionaryRef attrs = CFDictionaryCreate(
        kCFAllocatorDefault, u_keys, u_vals, 1,
        &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
    status = SecItemUpdate(query, attrs);
    CFRelease(query);
    CFRelease(attrs);
  }
  CFRelease(svc);
  CFRelease(acct);
  CFRelease(data);
  return status == errSecSuccess ? PUDU_VAULT_OK : PUDU_VAULT_FAILED;
}

int64_t pudu_vault_read(const char *service, const char *account, uint8_t *out, size_t capacity) {
  if (service == NULL || account == NULL) return PUDU_VAULT_FAILED;
  CFDictionaryRef query = pudu_keychain_query(service, account, 1);
  if (query == NULL) return PUDU_VAULT_FAILED;
  CFTypeRef result = NULL;
  OSStatus status = SecItemCopyMatching(query, &result);
  CFRelease(query);
  if (status == errSecItemNotFound) return PUDU_VAULT_NOT_FOUND;
  if (status != errSecSuccess || result == NULL || CFGetTypeID(result) != CFDataGetTypeID()) {
    if (result != NULL) CFRelease(result);
    return PUDU_VAULT_FAILED;
  }
  CFDataRef data = (CFDataRef)result;
  CFIndex len = CFDataGetLength(data);
  if (out != NULL && len > 0 && (size_t)len <= capacity) {
    memcpy(out, CFDataGetBytePtr(data), (size_t)len);
  }
  CFRelease(result);
  return (int64_t)len;
}

int32_t pudu_vault_delete(const char *service, const char *account) {
  if (service == NULL || account == NULL) return PUDU_VAULT_FAILED;
  CFDictionaryRef query = pudu_keychain_query(service, account, 0);
  if (query == NULL) return PUDU_VAULT_FAILED;
  OSStatus status = SecItemDelete(query);
  CFRelease(query);
  if (status == errSecItemNotFound) return PUDU_VAULT_NOT_FOUND;
  return status == errSecSuccess ? PUDU_VAULT_OK : PUDU_VAULT_FAILED;
}

#elif defined(_WIN32)

#include <windows.h>
#include <wincred.h>

static wchar_t *pudu_win_utf16(const char *utf8) {
  int needed = MultiByteToWideChar(CP_UTF8, 0, utf8, -1, NULL, 0);
  if (needed <= 0) return NULL;
  wchar_t *buf = (wchar_t *)malloc((size_t)needed * sizeof(wchar_t));
  if (buf == NULL) return NULL;
  if (MultiByteToWideChar(CP_UTF8, 0, utf8, -1, buf, needed) <= 0) {
    free(buf);
    return NULL;
  }
  return buf;
}

static wchar_t *pudu_win_target(const char *service, const char *account) {
  size_t s_len = strlen(service);
  size_t a_len = strlen(account);
  size_t total = 5 + s_len + 1 + a_len + 1;
  char *combined = (char *)malloc(total);
  if (combined == NULL) return NULL;
  memcpy(combined, "pudu:", 5);
  memcpy(combined + 5, service, s_len);
  combined[5 + s_len] = ':';
  memcpy(combined + 6 + s_len, account, a_len + 1);
  wchar_t *wide = pudu_win_utf16(combined);
  free(combined);
  return wide;
}

int32_t pudu_vault_available(void) { return 1; }

int32_t pudu_vault_store(const char *service, const char *account, const uint8_t *secret, size_t secret_len) {
  if (service == NULL || account == NULL || (secret == NULL && secret_len > 0) || secret_len > CRED_MAX_CREDENTIAL_BLOB_SIZE)
    return PUDU_VAULT_FAILED;
  wchar_t *target = pudu_win_target(service, account);
  wchar_t *user = pudu_win_utf16(account);
  if (target == NULL || user == NULL) {
    free(target);
    free(user);
    return PUDU_VAULT_FAILED;
  }
  CREDENTIALW cred;
  memset(&cred, 0, sizeof cred);
  cred.Type = CRED_TYPE_GENERIC;
  cred.TargetName = target;
  cred.UserName = user;
  cred.CredentialBlobSize = (DWORD)secret_len;
  cred.CredentialBlob = (LPBYTE)secret;
  cred.Persist = CRED_PERSIST_LOCAL_MACHINE;
  BOOL ok = CredWriteW(&cred, 0);
  free(target);
  free(user);
  return ok ? PUDU_VAULT_OK : PUDU_VAULT_FAILED;
}

int64_t pudu_vault_read(const char *service, const char *account, uint8_t *out, size_t capacity) {
  if (service == NULL || account == NULL) return PUDU_VAULT_FAILED;
  wchar_t *target = pudu_win_target(service, account);
  if (target == NULL) return PUDU_VAULT_FAILED;
  PCREDENTIALW cred = NULL;
  BOOL ok = CredReadW(target, CRED_TYPE_GENERIC, 0, &cred);
  DWORD err = ok ? 0 : GetLastError();
  free(target);
  if (!ok) return err == ERROR_NOT_FOUND ? PUDU_VAULT_NOT_FOUND : PUDU_VAULT_FAILED;
  int64_t len = (int64_t)cred->CredentialBlobSize;
  if (out != NULL && len > 0 && (size_t)len <= capacity && cred->CredentialBlob != NULL) {
    memcpy(out, cred->CredentialBlob, (size_t)len);
  }
  CredFree(cred);
  return len;
}

int32_t pudu_vault_delete(const char *service, const char *account) {
  if (service == NULL || account == NULL) return PUDU_VAULT_FAILED;
  wchar_t *target = pudu_win_target(service, account);
  if (target == NULL) return PUDU_VAULT_FAILED;
  BOOL ok = CredDeleteW(target, CRED_TYPE_GENERIC, 0);
  DWORD err = ok ? 0 : GetLastError();
  free(target);
  if (!ok) return err == ERROR_NOT_FOUND ? PUDU_VAULT_NOT_FOUND : PUDU_VAULT_FAILED;
  return PUDU_VAULT_OK;
}

#elif defined(__linux__)

#include <dlfcn.h>

typedef struct {
  const char *name;
  int type;
} PuduSecretAttr;

typedef struct {
  const char *name;
  int flags;
  PuduSecretAttr attributes[32];
  int reserved;
  void *reserved1;
  void *reserved2;
  void *reserved3;
  void *reserved4;
  void *reserved5;
  void *reserved6;
  void *reserved7;
} PuduSecretSchema;

typedef int (*PuduSecretStoreFn)(const PuduSecretSchema *, const char *, const char *, const char *, void *, void **, ...);
typedef char *(*PuduSecretLookupFn)(const PuduSecretSchema *, void *, void **, ...);
typedef int (*PuduSecretClearFn)(const PuduSecretSchema *, void *, void **, ...);
typedef void (*PuduSecretFreeFn)(char *);
typedef void (*PuduGErrorFreeFn)(void *);

static const PuduSecretSchema PUDU_SECRET_SCHEMA = {
  "dev.pudu.desktop.vault",
  0,
  { { "service", 0 }, { "account", 0 }, { NULL, 0 } },
  0, NULL, NULL, NULL, NULL, NULL, NULL, NULL
};

static int pudu_libsecret_loaded = 0;
static PuduSecretStoreFn pudu_secret_store_fn = NULL;
static PuduSecretLookupFn pudu_secret_lookup_fn = NULL;
static PuduSecretClearFn pudu_secret_clear_fn = NULL;
static PuduSecretFreeFn pudu_secret_free_fn = NULL;
static PuduGErrorFreeFn pudu_gerror_free_fn = NULL;

static int pudu_load_libsecret(void) {
  if (pudu_libsecret_loaded) return pudu_secret_store_fn != NULL;
  pudu_libsecret_loaded = 1;
  void *handle = dlopen("libsecret-1.so.0", RTLD_LAZY | RTLD_LOCAL);
  if (handle == NULL) return 0;
  pudu_secret_store_fn = (PuduSecretStoreFn)dlsym(handle, "secret_password_store_sync");
  pudu_secret_lookup_fn = (PuduSecretLookupFn)dlsym(handle, "secret_password_lookup_sync");
  pudu_secret_clear_fn = (PuduSecretClearFn)dlsym(handle, "secret_password_clear_sync");
  pudu_secret_free_fn = (PuduSecretFreeFn)dlsym(handle, "secret_password_free");
  pudu_gerror_free_fn = (PuduGErrorFreeFn)dlsym(handle, "g_error_free");
  if (pudu_secret_store_fn == NULL || pudu_secret_lookup_fn == NULL ||
      pudu_secret_clear_fn == NULL || pudu_secret_free_fn == NULL) {
    pudu_secret_store_fn = NULL;
    return 0;
  }
  return 1;
}

int32_t pudu_vault_available(void) { return pudu_load_libsecret() ? 1 : 0; }

int32_t pudu_vault_store(const char *service, const char *account, const uint8_t *secret, size_t secret_len) {
  if (!pudu_load_libsecret()) return PUDU_VAULT_UNAVAILABLE;
  if (service == NULL || account == NULL || (secret == NULL && secret_len > 0)) return PUDU_VAULT_FAILED;
  char *copy = (char *)malloc(secret_len + 1);
  if (copy == NULL) return PUDU_VAULT_FAILED;
  if (secret_len > 0) memcpy(copy, secret, secret_len);
  copy[secret_len] = '\0';
  void *err = NULL;
  int ok = pudu_secret_store_fn(&PUDU_SECRET_SCHEMA, "default", service, copy, NULL, &err,
                                "service", service, "account", account, (const char *)NULL);
  memset(copy, 0, secret_len);
  free(copy);
  if (err != NULL) {
    if (pudu_gerror_free_fn != NULL) pudu_gerror_free_fn(err);
    return PUDU_VAULT_FAILED;
  }
  return ok ? PUDU_VAULT_OK : PUDU_VAULT_FAILED;
}

int64_t pudu_vault_read(const char *service, const char *account, uint8_t *out, size_t capacity) {
  if (!pudu_load_libsecret()) return PUDU_VAULT_UNAVAILABLE;
  if (service == NULL || account == NULL) return PUDU_VAULT_FAILED;
  void *err = NULL;
  char *found = pudu_secret_lookup_fn(&PUDU_SECRET_SCHEMA, NULL, &err,
                                      "service", service, "account", account, (const char *)NULL);
  if (err != NULL) {
    if (pudu_gerror_free_fn != NULL) pudu_gerror_free_fn(err);
    return PUDU_VAULT_FAILED;
  }
  if (found == NULL) return PUDU_VAULT_NOT_FOUND;
  size_t len = strlen(found);
  if (out != NULL && len > 0 && len <= capacity) {
    memcpy(out, found, len);
  }
  pudu_secret_free_fn(found);
  return (int64_t)len;
}

int32_t pudu_vault_delete(const char *service, const char *account) {
  if (!pudu_load_libsecret()) return PUDU_VAULT_UNAVAILABLE;
  if (service == NULL || account == NULL) return PUDU_VAULT_FAILED;
  void *err = NULL;
  int cleared = pudu_secret_clear_fn(&PUDU_SECRET_SCHEMA, NULL, &err,
                                     "service", service, "account", account, (const char *)NULL);
  if (err != NULL) {
    if (pudu_gerror_free_fn != NULL) pudu_gerror_free_fn(err);
    return PUDU_VAULT_FAILED;
  }
  return cleared ? PUDU_VAULT_OK : PUDU_VAULT_NOT_FOUND;
}

#else

int32_t pudu_vault_available(void) { return 0; }
int32_t pudu_vault_store(const char *s, const char *a, const uint8_t *b, size_t n) { (void)s; (void)a; (void)b; (void)n; return PUDU_VAULT_UNAVAILABLE; }
int64_t pudu_vault_read(const char *s, const char *a, uint8_t *o, size_t c) { (void)s; (void)a; (void)o; (void)c; return PUDU_VAULT_UNAVAILABLE; }
int32_t pudu_vault_delete(const char *s, const char *a) { (void)s; (void)a; return PUDU_VAULT_UNAVAILABLE; }

#endif
