---
type: module
path: "@root/lib/Std/Http/Server/Upload.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
tags: [module, stdlib, http, server, upload, multipart]
aliases: [Std Http Server Upload]
---
# Std Http Server Upload
## Purpose
Keep an uploaded body on disk as it arrives, whether it is one file or a multipart form, so that a large upload is never
held whole in memory and a refused upload leaves nothing behind.
## Interface
`UploadError` names `Unread(ArrivalError)`, `Unkept(why)` and `Unformed(MultipartError)`. `Kept` describes one file of a form:
its field, the name the sender gave, its declared type, its size and the path it was kept at. `Form` holds the form's text
fields and its files. `refusal(error)` gives the response. `source(request)` gives the body reader. `each(request, action)`
passes a body to an action as it arrives. `save(request, path)` keeps a body as one file. `form(request, folder, limits)`
keeps the files of a multipart form in a folder. `discard`, `fileOf` and `fieldOf` handle what was kept.
## Governance and algorithm
A route made with a receiver is asked before its body arrives, so the steps around it can refuse a request without reading
the rest. A request that arrived whole is read through the same functions, so a handler does not need two paths.

**A body is written to a temporary file first.** `save` writes into a temporary file in the target's folder, and renames it
over the target only when the whole body has arrived. A failed write removes the temporary file, so a partial body never
appears at the target path.

**Each file of a form is bounded by the form's limits.** A file is written as its parts arrive, and a part larger than the
file limit is refused as `PartTooLarge`. The form's count of parts and its whole size are checked by the reader.

**Text fields are held in memory, with one shared budget.** A field that is not a file is held in memory. The fields of a form
share a budget of one mebibyte, and a field that does not fit is refused.

**A form that fails part way is cleared.** `form` removes every file it has kept when any later part fails, so a refused
form leaves no files. `discard` removes the files of a form the program does not want, and `fileOf` and `fieldOf` find the
first file or field of a name.

**A form that ends before its last boundary is malformed.** A body that stops while the reader still needs bytes is refused
as `Malformed`.

**Refusals keep their status.** An unread body answers with the status its arrival problem gives. A kept-file failure answers
500. A form error answers 413 for a part, a whole body, or a count of parts that is too large, and 400 for any other error.

## Grill Log
- **Q:** Write the upload to its final path as it arrives? **A:** No. It is written to a temporary file and renamed only when
  whole, so a partial upload never appears at the target.
- **Q:** Hold uploaded files in memory? **A:** No. Files are written to disk as they arrive. Only text fields are held.
- **Q:** Keep the files of a form that fails part way? **A:** No. Every kept file is removed.
- **Q:** Use the sender's file name as the path? **A:** No. The name is what the sender called it, and the path is a name the
  program chooses.

## Referenced by
[[src/Std/_MOC]] · [[Std Http Server]] · [[Std Http Server Intake]] · [[Std Http Multipart]] · [[Std Http Multipart Reader]] · [[Std Fs]] · [[Std Io]]
