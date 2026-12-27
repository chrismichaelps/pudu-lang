---
type: module
path: "@root/website/src/Service/Lessons/Storing.pudu"
fidelity: Active
tags: [website, service, lessons, storage]
aliases: [website Service Lessons Storing]
---
# Website Service Lessons Storing

Sends a prepared recording to the storage service, which the site serves recordings from. `LessonUpload` calls `open` once to
make or find the bucket, and `store` once for each lesson.

`open` makes a public bucket that accepts only the media types of a recording, so no other kind of file can be stored in it.

`store` first asks whether the master playlist of the recording's directory is already served. If it is, nothing is sent and
the answer is zero. Otherwise it reads every file below the recording's directory in the prepared output, and refuses when
the master playlist is missing, because the output then needs preparing again. The other files are sent in parallel, up to
`Constants.Supabase` `SENDERS` at a time. The master playlist is sent last, once all the others have been accepted. After
that the store checks that the playlist can be read through the public address, and answers the number of files it sent.

A file already stored at its address answers as present and is not replaced, so a stopped upload can be run again and it
goes on past what is there.

`mediaTypeOf` gives the media type of a file from its extension through `Constants.Media`. A file of any other kind is
refused before anything is sent.

## Interface

| Item | Kind | Purpose |
| --- | --- | --- |
| `open` | function | makes the public bucket, or finds it |
| `store` | function | sends one recording, playlist last, and answers the files sent |
| `mediaTypeOf` | function | the media type of a file by its extension |

## Invariants

- The master playlist is sent after every other file of its recording.
- A recording whose master playlist is served is never sent again.
- Only the media types of a recording are accepted, by the bucket and by `mediaTypeOf`.
- A store that cannot read the playlist back through the public address reports that the bucket must be public.

## Grill Log

- **Q:** Why send the playlist last? **A:** A player finds a recording through its playlist. If the playlist arrived first, a reader could open a lesson whose segments were still uploading. Sending it last means a lesson is found only when all of it is there.
- **Q:** Why does a store skip a recording that is already served? **A:** Each address holds a version, so what is stored there never changes. Sending it again would only repeat the transfer and cost the same bytes.
- **Q:** Why are the files sent in parallel? **A:** A recording has many small segments. Sending them one at a time would make the upload wait on each round trip, and a bounded number at once keeps the connection from being flooded.

Resolved Grill Log: a recording is stored as one unit: every file first, the playlist last, nothing re-sent once served, and the bucket accepts only the media a recording has.

## Referenced by

[[website LessonUpload]] · [[website Service Lessons Preparing]] · [[website Api Storage]] · [[website Api Supabase Carriage]] · [[website Constants Supabase]] · [[website Constants Media]] · [[website lessons suite]] · [[src/website/_MOC|Website source]]
