---
type: module
path: "@root/website/src/Constants/Supabase.pudu"
fidelity: Active
tags: [website, constants, lessons, storage]
aliases: [website Constants Supabase]
---
# Website Constants Supabase

The settings and limits of the storage service that holds the lesson recordings. The name of the service is the only
outside name this site writes for its storage. The module names the environment settings the upload reads, the paths of the
storage's bucket and object interfaces, and the limits the upload keeps to.

The settings are `SUPABASE_URL`, `SUPABASE_SECRET_KEY` and `SUPABASE_BUCKET`. The bucket defaults to `lessons`. The settings
are read from the environment, or from `website/.env` when the environment does not set them. That file is git-ignored.

The path constants build the requests: the bucket interface, the object interface, and the public object address. A secret
key that starts with `sb_secret_` is sent in the `apikey` header alone. An older service key is also sent as a bearer
token. `KEPT` is the cache header of a stored file, one year in seconds, which is safe because every address holds a version.

`FILE_LIMIT_BYTES` is the largest file the free plan stores. `CALL_TIMEOUT_MILLIS` bounds each request. `SENDERS` is the
number of files sent at once. `CONFLICT` is the status that says a file is already there.

## Interface

| Item | Kind | Purpose |
| --- | --- | --- |
| `URL_SETTING`, `SECRET_SETTING`, `BUCKET_SETTING` | const | the names of the settings the upload reads |
| `SETTINGS_PATH` | const | the file the settings may be written in, `website/.env` |
| `DEFAULT_BUCKET` | const | the bucket name used when none is set |
| `BUCKETS_PATH`, `OBJECT_PATH`, `PUBLIC_PATH` | const | the paths of the storage interfaces |
| `API_KEY_HEADER`, `SECRET_KEY_PREFIX` | const | how a key is sent and how a secret key is told apart |
| `FILE_LIMIT_BYTES` | const | the largest stored file |
| `KEPT` | const | the cache header of a stored file |
| `CONFLICT` | const | the status that says a file is already stored |
| `CALL_TIMEOUT_MILLIS` | const | the time one request may take |
| `SENDERS` | const | the number of files sent at once |

## Invariants

- The secret key is read only by the upload program. The site server never receives it.
- A stored file's cache header is one year, so a stored file is never fetched again within that year.
- The settings file is ignored by git, so a key written there is not committed.

## Grill Log

- **Q:** Why is the key read from the environment and not from a configuration of the site? **A:** The site serves pages and must not hold a key that can write to the storage. Only the upload program reads it.
- **Q:** Why a one-year cache header? **A:** Every address holds a version, and a changed recording gets a new address. A file that never changes can be kept for a year without a stale copy being served.
- **Q:** Why does the key prefix decide the headers? **A:** A new secret key is accepted as an API key alone. An older service key must also be sent as a bearer token, so the prefix tells the two apart.

Resolved Grill Log: the storage settings are named in one module, the key is read only by the upload program, and the one-year cache is safe because addresses hold versions.

## Referenced by

[[website LessonUpload]] · [[website Api Supabase Carriage]] · [[website Service Lessons Storing]] · [[website Api Storage]] · [[website lessons suite]] · [[src/website/_MOC|Website source]]
