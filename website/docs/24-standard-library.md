# Standard library

The standard library ships with the compiler. Every module lives under `Std`, nothing is imported implicitly, and a program imports exactly what it uses. This page is a map; the [API reference](/modules) documents every public declaration.

## Core values

| Module | For |
| --- | --- |
| [Std.Option](/module/Std.Option) | working with values that may be absent |
| [Std.Result](/module/Std.Result) | working with work that may fail |
| [Std.Text](/module/Std.Text) | text: searching, splitting, numbers from text |
| [Std.Char](/module/Std.Char) | single characters |
| [Std.Math](/module/Std.Math) | numeric functions |
| [Std.Decimal](/module/Std.Decimal) | exact decimal arithmetic and rounding |
| [Std.Num](/module/Std.Num), [Std.Bits](/module/Std.Bits) | numeric traits, conversion through `BigInt`, and bitwise work |
| [Std.Random](/module/Std.Random) | seeded and clock-driven random numbers |
| [Std.Fmt](/module/Std.Fmt) | formatting values as text |
| [Std.Types](https://github.com/chrismichaelps/pudu-lang/blob/dev/packages/pudu/v0.1/lib/Std/Types.pudu) | computing record, sum and function types from other types; see [Types from types](/docs/type-templates) |

## Collections

| Module | For |
| --- | --- |
| [Std.List](/module/Std.List) | operations on arrays: sorting, grouping, searching |
| [Std.Map](/module/Std.Map) | ordered maps |
| [Std.Set](/module/Std.Set) | ordered sets |
| [Std.Iter](/module/Std.Iter) | sequences a `for` loop can walk |
| [Std.Deque](/module/Std.Deque), [Std.Heap](/module/Std.Heap) | queues and priority queues |

## Input, output, and the system

| Module | For |
| --- | --- |
| [Std.Io](/module/Std.Io) | standard input and output, files, streaming readers |
| [Std.Fs](/module/Std.Fs) | atomic writes, temporary files, permissions, metadata |
| [Std.Path](/module/Std.Path) | building and taking apart file paths |
| [Std.Env](/module/Std.Env) | arguments, environment variables, the clock |
| [Std.Process](/module/Std.Process) | starting other programs and talking to them |
| [Std.Time](/module/Std.Time) | dates, times, and durations |

## Data formats

| Module | For |
| --- | --- |
| [Std.Json](/module/Std.Json) | JSON documents and JSON Lines |
| [Std.Csv](/module/Std.Csv) | CSV, read one record at a time |
| [Std.Toml](/module/Std.Toml), [Std.Yaml](/module/Std.Yaml), [Std.Xml](/module/Std.Xml) | configuration and document formats |
| [Std.Regex](/module/Std.Regex) | regular expressions with a step limit |
| [Std.Bytes](/module/Std.Bytes) | binary data, hex, and base64 |

## Networking and the web

| Module | For |
| --- | --- |
| [Std.Http.Server](/module/Std.Http.Server) | an HTTP server with routing, limits, and graceful shutdown |
| [Std.Http.Client](/module/Std.Http.Client) | an HTTP client with verified TLS, redirects, and deadlines |
| [Std.Html](/module/Std.Html) | HTML built as values, escaped by construction |
| [Std.Url](/module/Std.Url) | parsing and building URLs |
| [Std.Net](/module/Std.Net), [Std.Tls](/module/Std.Tls) | sockets and verified TLS connections |

## Applications and databases

| Module | For |
| --- | --- |
| [Std.App](/module/Std.App) | an application as a value: settings, stages, health checks |
| [Std.App.Database](/module/Std.App.Database) | a database resource for SQLite or PostgreSQL |
| [Std.Db.Sqlite](/module/Std.Db.Sqlite) | embedded SQLite queries, transactions, and WAL mode |
| [Std.Db.Migrate](/module/Std.Db.Migrate) | numbered schema migrations that run once |
| [Std.Db.Store](/module/Std.Db.Store) | keeping a program's own values in a table |
| [Std.Crypto](/module/Std.Crypto) | hashes, message authentication, and encryption |
| [Std.Site](/module/Std.Site) | static site rendering and host routing rules |
| [Std.Lanes](/module/Std.Lanes) | data-parallel numeric lanes for vectorized kernels |

## Mobile (iOS and Android)

Mobile modules live under `Std.Mobile` (opt in via `[unstable] features = ["mobile"]` in `pudu.toml`) and compile directly to native UIKit on iOS and native Android Views/JNI on Android.

| Area | Modules |
| --- | --- |
| UI, layout, and styling | [Std.Mobile.View](/module/Std.Mobile.View), [Std.Mobile.Style](/module/Std.Mobile.Style), [Std.Mobile.Theme](/module/Std.Mobile.Theme), [Std.Mobile.Adaptive](/module/Std.Mobile.Adaptive), [Std.Mobile.Control](/module/Std.Mobile.Control), [Std.Mobile.Input](/module/Std.Mobile.Input), [Std.Mobile.Gradient](/module/Std.Mobile.Gradient), [Std.Mobile.Canvas](/module/Std.Mobile.Canvas), [Std.Mobile.Sections](/module/Std.Mobile.Sections), [Std.Mobile.Scroll](/module/Std.Mobile.Scroll), [Std.Mobile.Paging](/module/Std.Mobile.Paging), [Std.Mobile.Spring](/module/Std.Mobile.Spring), [Std.Mobile.Memo](/module/Std.Mobile.Memo) |
| Navigation, lifecycle, and events | [Std.Mobile.App](/module/Std.Mobile.App), [Std.Mobile.Host](/module/Std.Mobile.Host), [Std.Mobile.Events](/module/Std.Mobile.Events), [Std.Mobile.Navigation](/module/Std.Mobile.Navigation), [Std.Mobile.Route](/module/Std.Mobile.Route), [Std.Mobile.Scene](/module/Std.Mobile.Scene), [Std.Mobile.Splash](/module/Std.Mobile.Splash), [Std.Mobile.SystemUi](/module/Std.Mobile.SystemUi), [Std.Mobile.QuickActions](/module/Std.Mobile.QuickActions), [Std.Mobile.KeepAwake](/module/Std.Mobile.KeepAwake) |
| Data, networking, and storage | [Std.Mobile.Database](/module/Std.Mobile.Database), [Std.Mobile.Storage](/module/Std.Mobile.Storage), [Std.Mobile.Secure](/module/Std.Mobile.Secure), [Std.Mobile.FileSystem](/module/Std.Mobile.FileSystem), [Std.Mobile.FileTransfer](/module/Std.Mobile.FileTransfer), [Std.Mobile.Network](/module/Std.Mobile.Network), [Std.Mobile.Request](/module/Std.Mobile.Request), [Std.Mobile.Resource](/module/Std.Mobile.Resource), [Std.Mobile.Updates](/module/Std.Mobile.Updates) |
| Hardware, sensors, and media | [Std.Mobile.Media](/module/Std.Mobile.Media), [Std.Mobile.MediaLibrary](/module/Std.Mobile.MediaLibrary), [Std.Mobile.Image](/module/Std.Mobile.Image), [Std.Mobile.ImageManipulator](/module/Std.Mobile.ImageManipulator), [Std.Mobile.VideoThumbnail](/module/Std.Mobile.VideoThumbnail), [Std.Mobile.AudioRecorder](/module/Std.Mobile.AudioRecorder), [Std.Mobile.Scan](/module/Std.Mobile.Scan), [Std.Mobile.Sensors](/module/Std.Mobile.Sensors), [Std.Mobile.Location](/module/Std.Mobile.Location), [Std.Mobile.Geocoding](/module/Std.Mobile.Geocoding), [Std.Mobile.Geofence](/module/Std.Mobile.Geofence), [Std.Mobile.Map](/module/Std.Mobile.Map), [Std.Mobile.Bluetooth](/module/Std.Mobile.Bluetooth), [Std.Mobile.Nfc](/module/Std.Mobile.Nfc), [Std.Mobile.Torch](/module/Std.Mobile.Torch), [Std.Mobile.Haptics](/module/Std.Mobile.Haptics), [Std.Mobile.Feedback](/module/Std.Mobile.Feedback), [Std.Mobile.SpeechRecognition](/module/Std.Mobile.SpeechRecognition) |
| System services, permissions, and plugins | [Std.Mobile.Permission](/module/Std.Mobile.Permission), [Std.Mobile.Auth](/module/Std.Mobile.Auth), [Std.Mobile.AuthSession](/module/Std.Mobile.AuthSession), [Std.Mobile.AppleAuth](/module/Std.Mobile.AppleAuth), [Std.Mobile.Contacts](/module/Std.Mobile.Contacts), [Std.Mobile.Calendar](/module/Std.Mobile.Calendar), [Std.Mobile.Reminders](/module/Std.Mobile.Reminders), [Std.Mobile.Notify](/module/Std.Mobile.Notify), [Std.Mobile.Push](/module/Std.Mobile.Push), [Std.Mobile.LiveProgress](/module/Std.Mobile.LiveProgress), [Std.Mobile.BackgroundTask](/module/Std.Mobile.BackgroundTask), [Std.Mobile.Purchases](/module/Std.Mobile.Purchases), [Std.Mobile.Clipboard](/module/Std.Mobile.Clipboard), [Std.Mobile.Compose](/module/Std.Mobile.Compose), [Std.Mobile.Pick](/module/Std.Mobile.Pick), [Std.Mobile.Intent](/module/Std.Mobile.Intent), [Std.Mobile.Device](/module/Std.Mobile.Device), [Std.Mobile.Cellular](/module/Std.Mobile.Cellular), [Std.Mobile.Application](/module/Std.Mobile.Application), [Std.Mobile.Diagnostics](/module/Std.Mobile.Diagnostics), [Std.Mobile.Localization](/module/Std.Mobile.Localization), [Std.Mobile.Font](/module/Std.Mobile.Font), [Std.Mobile.ScreenCapture](/module/Std.Mobile.ScreenCapture), [Std.Mobile.Access](/module/Std.Mobile.Access), [Std.Mobile.System](/module/Std.Mobile.System), [Std.Mobile.Platform](/module/Std.Mobile.Platform), [Std.Mobile.Plugin](/module/Std.Mobile.Plugin) |

## Testing

| Module | For |
| --- | --- |
| [Std.Test](/module/Std.Test) | test suites that `pudu test` discovers and runs |
| [Std.Bench](/module/Std.Bench) | measuring how long code takes |

## Reading the reference

Every declaration in the [API reference](/modules) shows its signature and its documentation. You can also search by type shape from the home page: searching `Str -> UInt32` finds functions that take text and return a 32-bit number.
