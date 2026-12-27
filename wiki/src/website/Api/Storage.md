---
type: module
path: "@root/website/src/Api/Storage.pudu"
fidelity: Active
tags: [website, api, lessons, storage]
aliases: [website Api Storage]
---
# Website Api Storage

The calls the upload makes to the storage service: making a bucket, storing a file, and asking whether a file is served.
Every call goes through a gateway from [[website Api Supabase Gateway]], so the calls can be tested without a network.

`openBucket` posts a bucket definition that is public, has the file size limit of `Constants.Supabase`, and accepts only the
media types it is given. A bucket that already exists answers as present.

`store` posts one file to its object address with its media type, a one-year cache header, and `x-upsert` set to false. A
file already at that address is not replaced. It answers as present, so the upload can go on.

`isServed` sends a HEAD request for the file through the public address and answers whether the response succeeds. No body is
read, so asking whether a recording is complete costs a round trip and nothing more.

`made` reads the outcome of a post. A success is created. A conflict, whether it is the HTTP status or a status named in the
answer body, is present. Any other answer is an error that names what was being stored, the status, and the reason the
storage gave, or says that none was given.

## Interface

| Item | Kind | Purpose |
| --- | --- | --- |
| `Made` | type | the outcome of making something: created or present |
| `openBucket` | function | makes a public bucket, or finds the one there |
| `store` | function | stores a file where none is, and answers its outcome |
| `isServed` | function | whether anyone can read a file at its public address |

## Invariants

- A store never replaces a file that is already at its address.
- A conflict is never reported as an error, because a second run of the upload must be able to go on.
- `isServed` asks through the public address only, so it checks what a reader would get.
- `isServed` never fetches a body, so its answer does not depend on the size of the file.

## Grill Log

- **Q:** Why not replace a file that is already stored? **A:** Its address holds its version, so the file there is the same recording. Replacing it would change nothing and would invite a partial overwrite.
- **Q:** Why is a conflict success? **A:** A stopped upload leaves some files stored. The next run must treat them as done and carry on, not fail on the first one.
- **Q:** Why check the public address after sending? **A:** A bucket that is not public stores files that no reader can fetch. The check finds that case before the site points at the bucket.
- **Q:** Why a HEAD request and not a read? **A:** The question is whether the file is served, and a read would move a whole recording to answer it. The HEAD answer carries the same status a reader would get.

Resolved Grill Log: the storage calls create or find, never overwrite, and treat a conflict as done so a stopped upload can continue.

## Referenced by

[[website Service Lessons Storing]] · [[website Api Supabase Gateway]] · [[website Api Supabase Carriage]] · [[website Constants Supabase]] · [[website LessonUpload]] · [[website lessons suite]] · [[src/website/_MOC|Website source]]
