# Std.Mobile.BackgroundTask

- Mirror: `packages/pudu/v0.1/lib/Std/Mobile/BackgroundTask.pudu`
- Layer: Mobile System Services (depends on `Std.Mobile.Stream`)

## Purpose

Schedules and cancels periodic OS-managed background tasks (`BGTaskScheduler` on iOS, `JobScheduler` on Android) over `BG_TASK = 177` / `View.BgTaskFired`.

## Android host

The Android side is [[PuduJob]], a job service declared in the manifest with the job-binding permission. A refusal is sent with the request's own tag and the task's identifier as the subject. `Unsupported` answers a schedule on a device with no job scheduler. `Declined` answers a schedule the system does not accept, including one with arguments it rejects. Both are decoded by [[Std Mobile Unavailable]]. A cancel (a period of 0) is never refused. A fire is reported as BG_TASK_FIRED through [[PuduLater]], and the job then ends at once.

The flags word has two bits. Bit 0 (value 1) requires a network connection of any kind. Bit 1 (value 2) requires the device to be charging. A flags word of 0 sets neither constraint.

## Grill Log

- **Q:** What minimum interval is enforced?
  **A:** Resolved. `schedule` clamps `minIntervalSec` to at least `900u32` (15 minutes, matching iOS `BGAppRefreshTaskRequest` and Android `JobInfo` minimums), while `cancel` sends `0u32`.

## Referenced by

[[src/Std/_MOC]]
