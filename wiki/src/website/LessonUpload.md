---
type: module
path: "@root/website/src/LessonUpload.pudu"
fidelity: Active
tags: [website, entry, lessons, storage, secrets]
aliases: [website LessonUpload]
---
# Website LessonUpload

The program that stores the prepared recordings where the site serves them from. It is run by hand as
`lesson-upload <output>`, where `<output>` is the directory that [[website LessonPrepare]] wrote. Only the lessons listed in
`website/data/lessons.json` are stored.

The program is the only place that reads the storage's secret key. It reads `SUPABASE_URL`, `SUPABASE_SECRET_KEY` and
`SUPABASE_BUCKET` from the environment, and for any that the environment does not set it reads them from `website/.env`.
That file is git-ignored, and `website/.env.example` shows the names. A missing URL or key stops the program and names the
setting and the file. The bucket defaults to `lessons`.

The program makes or finds the bucket, then stores each recording through [[website Service Lessons Storing]], and prints
how many files each one sent or that it was already stored. Last, it prints the line `PUDU_MEDIA_URL=` followed by the
public address of the bucket. That is the value the site needs in its own environment to show the videos.

The site itself never reads the key. `website/scripts/dev.sh` copies only the `PUDU_` settings from `website/.env` into the
site's environment, and it does not copy the storage's secret.

## Interface

| Item | Kind | Purpose |
| --- | --- | --- |
| `main` | function | stores every lesson the site shows and prints the media address |
| `setting` | function | reads a setting from the environment, then from the settings file |

## Invariants

- The secret key is held in a secret value and is read by no other site module.
- A stored recording is never replaced, so a stopped run can be started again.
- The program stops at the first recording that cannot be stored, and the recordings after it are not sent.

## Grill Log

- **Q:** Why is the key read here and not by the site? **A:** The site serves pages to every reader. A key that can write to the storage must not be in the server's environment or in its code, so only this program holds it.
- **Q:** Why does the environment take priority over the file? **A:** A developer can override one setting for one run without editing the file, and the file is never the only source.
- **Q:** Why print the media address? **A:** The site needs one value to point at the bucket. Printing it saves a step and the value matches exactly what the upload used.

Resolved Grill Log: the upload program is the only holder of the storage key, reads it from the environment or the git-ignored file, and prints the one value the site needs.

## Referenced by

[[website Api Supabase Carriage]] · [[website Service Lessons Storing]] · [[website Constants Supabase]] · [[website Api Storage]] · [[Website Dev Script]] · [[website Config]] · [[website lessons suite]] · [[src/website/_MOC|Website source]]
