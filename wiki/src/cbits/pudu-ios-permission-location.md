---
type: module
path: "@root/packages/pudu/v0.1/cbits/pudu_ios_permission_location.h"
fidelity: Active
domain: "[[Pudu Native]]"
subsystem: "[[Native Mobile Targets]]"
tags: [module, host, ios, native, permission, location, objective-c]
aliases: [iOS Host Location Permission, pudu-ios-permission-location]
---

# pudu-ios-permission-location

## Purpose and interface

The Location and Location Always permission kinds of the iOS host. Split out of [[pudu-ios-permission]] so that the location manager, its delegate and the request loops live in one place. [[pudu-ios-permission]] includes this header after the shared kind and state codes and the `pudu_answer` type, and before its table of kinds. The header has no independent include; it is private to the permission header and is staged with the other private headers ([[Native Toolchain Host Sources]]).

The whole header compiles only when the application declares a location kind: `#if PUDU_PERMISSION_LOCATION || PUDU_PERMISSION_LOCATION_ALWAYS` guards the delegate and the shared helpers. Each kind's status and request functions compile under its own flag: `PUDU_PERMISSION_LOCATION` and `PUDU_PERMISSION_LOCATION_ALWAYS`.

```text
@interface PuduLocation : NSObject <CLLocationManagerDelegate>
  properties: manager, waiting, settled, unsettled
  methods: settle, locationManagerDidChangeAuthorization:
static CLLocationManager *pudu_location_manager(void)
static void pudu_location_when_settled(void (^then)(void))
static uint32_t pudu_location_state(BOOL always)
static void pudu_location_settle(void (^watched)(void), int tries)
static void pudu_location_ask_in_use(void (^then)(void))
static void pudu_location_status(pudu_answer answer)        // PUDU_PERMISSION_LOCATION
static void pudu_location_request(pudu_answer answer)       // PUDU_PERMISSION_LOCATION
static void pudu_location_always_status(pudu_answer answer) // PUDU_PERMISSION_LOCATION_ALWAYS
static void pudu_location_always_request(pudu_answer answer) // PUDU_PERMISSION_LOCATION_ALWAYS
```

`pudu_location` is the single shared `PuduLocation` instance, created on first use by `pudu_location_manager`. The delegate is the instance itself.

## Behavior

- `PuduLocation` keeps two pieces of request state. `waiting` is the answer installed by the request now on screen; the delegate's authorization report calls it once and clears it. `settled` becomes true at the first authorization report, and `unsettled` holds the callbacks that were waiting for it.
- `pudu_location_when_settled` runs its callback at once when the manager is settled. Otherwise it queues the callback and settles the manager after 0.5 s, so a manager that never reports still answers. Status is read only through this path.
- `pudu_location_state` maps the platform status: not-determined to NotAsked, restricted to Unavailable, denied to Blocked. Authorized while using reads Limited with reduced accuracy and Granted otherwise. For the always kind, authorized while using reads Denied before the always ask is remembered, and Blocked after it.
- `pudu_location_settle` checks every 100 ms, for at most 100 checks (10 s). It answers the request only when the status has left not-determined. It answers only the request that started it: the loop stops if `waiting` no longer holds the callback it was given.
- `pudu_location_ask_in_use` installs the answer as `waiting`, asks for while-using access, and starts the check loop for that answer.
- The location kind's request is answered at once when the status is already decided. Otherwise it asks for while-using access and answers with the resulting state.
- The always kind's request first settles the manager. A while-using grant is then upgraded to always; a decided always state is answered without a prompt. The always ask is remembered in user defaults under `org.pudu.permission.always-asked` the first time it is made.
- Past ten seconds the prompt is still on screen. The check loop stops, and the delegate answers when the person decides.

## Invariants

- A kind already decided (granted, denied, blocked, limited or unavailable) is reported at once, whatever the application state. Only an undecided kind waits its turn to be asked, and asks only while the application is active. The rule holds here as in [[pudu-ios-permission]].
- A fresh manager's status is trusted only after its first authorization report, or 0.5 s after creation, whichever comes first. Before either, its status can read not-determined for a decision already made.
- A waiting request is answered exactly once. Either the delegate or the check loop answers it, whichever comes first; the other finds `waiting` cleared and does nothing.
- Each check loop answers only the request that started it. A later request replaces `waiting`, so an older loop that wakes up finds a different callback and stops.
- Location operations run on the main thread, where the manager's delegate callbacks arrive.

## Negative Logic

- No status read for a fresh manager before it is settled. A not-determined reading before settlement is not a true answer.
- No second prompt while one is on screen. A request made while `waiting` holds a callback does not install another.
- No check loop past ten seconds. The delegate alone answers a prompt that stays on screen.
- No always prompt before while-using access is granted. The platform does not offer the upgrade until then.
- No retry of a declined always upgrade. The remembered ask flag makes the state read Blocked, and the request is answered without a prompt.

## Dependencies and consumers

Depends on CoreLocation, for `CLLocationManager`, its delegate protocol and the authorization and accuracy states, and on the answer and state codes that [[pudu-ios-permission]] defines before including this header. Included only by [[pudu-ios-permission]]. The location kinds' table entries live there. Program side: [[Std Mobile Permission]]. Build side: [[Pudu Backend Permissions]], which sets the compile flags and the CoreLocation framework for each kind.

## Resolved Grill Log

- **Q:** Why does a fresh location manager's status wait for its first report or half a second? **A:** A new manager can read not-determined for a decision the person already made, until the location service loads its record. Reading the status earlier reports a prompt that will never appear, and the screen stays at checking. Waiting for the first report, with a half-second bound for a manager that never reports, gives an answer in both cases. _Rejected:_ reading the status at once, which gave the stale not-determined state.
- **Q:** Why does a decided kind report at once, even when the application is not active? **A:** A system prompt left over from an earlier application can keep this application inactive. A request for a kind already decided never needs a prompt, so holding it for the active period left the request unanswered and the screen at checking. Only an undecided kind needs the prompt, so only it waits for the active period.
- **Q:** Why do the check loop and the delegate both answer a waiting request, and why is the loop bounded? **A:** The delegate reports a change, but a grant the location service loads after the request is made is not reported as a change. The loop catches that case by watching the status leave not-determined. It is bounded at ten seconds because the prompt can stay on screen longer than that; past the bound the loop stops and the delegate answers when the person decides. Each loop checks that its request is still the waiting one, so a loop from an earlier request cannot answer a later one.
- **Q:** Why does the always kind's first step use the same path as while-using? **A:** The platform offers the upgrade only after while-using access is granted, so the always request must first obtain while-using access by the same route. Using one path keeps the settle, the wait and the answer in one place, and a decided while-using state answers the first step without a second prompt.

## Referenced by

[[src/cbits/_MOC]] · [[pudu-ios-permission]] · [[Native Toolchain Host Sources]] · [[Std Mobile Permission]] · [[Pudu Backend Permissions]] · [[NATIVE-MOBILE]]
