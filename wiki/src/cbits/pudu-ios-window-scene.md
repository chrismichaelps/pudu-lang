---
type: module
path: "@root/packages/pudu/v0.1/cbits/pudu_ios_window_scene.h"
fidelity: Active
domain: "[[Pudu Native]]"
subsystem: "[[Native Mobile Targets]]"
tags: [module, host, ios, native, scene, objective-c]
aliases: [iOS Window Scene, pudu-ios-window-scene]
---

# pudu-ios-window-scene

## Purpose and interface

The window scene of the iOS host: the window the program is shown in, and the way the system opens the application with links, universal links, quick actions and kept state. Included once by [[iOS Host Adapter]] after the application delegate's dependencies. The compiler stages it with the other private headers ([[Native Toolchain Host Sources]]). The scene is declared in the application's `Info.plist` by [[Backend Toolchain App]].

```text
static void pudu_open_link(NSURL *url)
static BOOL pudu_open_activity(NSUserActivity *activity)
static void pudu_open_shortcut(UIApplicationShortcutItem *item)
@interface PuduSceneDelegate : UIResponder <UIWindowSceneDelegate>
```

Its reports are LINKED (30), QUICK_ACTION and RESTORED (76) of [[Std Mobile Events]], queued through [[iOS Host Events]].

## Behavior

- `pudu_open_link` ignores a nil URL. It dispatches the URL's text to the plugins and queues LINKED with the text. Links at launch and links received while running both take this one path.
- `pudu_open_activity` answers YES and opens the page only for a web-browsing activity that carries a `webpageURL`, which is a universal link. Any other activity answers NO, so the system handles it.
- `pudu_open_shortcut` queues QUICK_ACTION with the item's type as its text. A nil item is ignored.
- `PuduSceneDelegate` connects one window scene. On the first connection it makes a window for the scene, sets the application's one root controller as that window's root, makes the window key and visible, and then:
  1. starts the program once through `pudu_program_start`;
  2. queues RESTORED with the kept text, when the session's restoration activity carries one as a string;
  3. delivers the URLs the scene was opened with, the universal-link activities it carries, and the quick action it carries.
- A later connection of the scene, after the system disconnected it, makes a window and attaches the running program's root controller to it. It does not start the program again and does not queue RESTORED. Any links or actions the connection carries are delivered as above.
- While running, `scene:openURLContexts:` passes each URL to `pudu_open_link`, `scene:continueUserActivity:` passes the activity to `pudu_open_activity`, and `windowScene:performActionForShortcutItem:completionHandler:` passes the item to `pudu_open_shortcut` and completes with YES.
- `stateRestorationActivityForScene:` returns an activity of type `org.pudu.kept` whose user info holds the KEEP text under the key `kept`. It returns nil when no text is kept. The system keeps this activity when it ends the application, and discards it when a person closes the application.
- `PuduAppDelegate` in [[pudu-ios-host]] creates the root controller and the observers in its launch callback. It does not own a window and does not implement the link, activity, shortcut or coder restoration methods; those belong to this scene.

## Invariants

- The program starts at most once per process.
- RESTORED is queued only from the first connection, and only with a string value.
- Each URL the system delivers queues one LINKED event.
- The restoration activity is returned only while text is kept.

## Negative Logic

- No second scene. The manifest declares multiple scenes off and one session role configuration, so the program has one root view and one event queue to address.
- No restart on a later connection. The program's wait loop is one run; a second start would replay the program from its initial state.
- No restoration through the application delegate's coder callbacks. The system does not call them for scenes, so kept state is offered only through the scene's activity.
- No link from an activity other than web browsing.
- No stored state beyond the kept text. The scene carries no program state of its own.

## Dependencies and consumers

Depends on UIKit for the window scene, the window, the scene session, the shortcut item and the user activity; on [[iOS Host Events]] for the queue; on `pudu_kept`, the text stored by [[pudu-ios-system]]; and on `pudu_program_start` and the application delegate of [[pudu-ios-host]]. The `Info.plist` scene manifest is written by [[Backend Toolchain App]].

## Resolved Grill Log

- **Q:** Why one window scene only? **A:** The program has one root view and one event queue. A second scene would need its own root and its own event stream, and the program has no means to address it. The manifest declares multiple scenes off. _Rejected:_ one program per scene.
- **Q:** Why does a later connection not restart the program? **A:** The program runs once for the process. A second start would replay it from its initial state and lose the screen the person is on. The new window only shows the running root controller. _Rejected:_ restarting on each connection.
- **Q:** Why did restored state move from the coder to the scene's activity? **A:** With a scene manifest the system does not call the application delegate's coder callbacks. It offers the kept activity through `stateRestorationActivityForScene:` and returns it on the next connection's session.
- **Q:** Why ignore activities other than web browsing? **A:** Only a web page under an associated domain is a link. Other activities answer NO so the system can handle them.
- **Q:** Why deliver launch links on every connection? **A:** The connection's options carry what the system opened the scene with. Delivering them once per connection keeps one path for links, and each is a new open by the system.

## Referenced by

[[src/cbits/_MOC]] · [[iOS Host Adapter]] · [[pudu-ios-scene]] · [[pudu-ios-system]] · [[Backend Toolchain App]] · [[Native Toolchain Host Sources]]
