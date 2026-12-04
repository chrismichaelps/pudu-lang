---
type: handoff
status: ACTIVE
issue: 1096
aliases: [Modal Presentation Styles]
---

# Modal Presentation Styles

Implementer owns the presentation styles of the mobile sheet: the style codes in NAVIGATE 36 and TABS 54, the `Presenting` type and `PRESENTING` table in [[Std Mobile Navigation]], the styled writers in [[Std Mobile Stream]], the iOS presentation through `pudu_sheet_styled`, the Android geometry through `PuduNavigator.styled`, and the fixtures and examples that set a style. Role transition: the Language Architect's contract for the style codes (0 none, 1 page sheet, 2 full screen, 3 form sheet, 4 half sheet) is taken as fixed for this slice. Independent Language Architect review and Forensic Guardian wiki-parity review are pending.

## Scope

Marker word of NAVIGATE and TABS carries the style code; a word above 4 is a stream defect. `Sheet` gains `style`; `Shown.sheet` and `TabsShown.sheet` carry the style code. The present step re-presents when the id or the style changes, and the body is kept when only the style changes. Popover is out of scope: it needs an anchor view the model does not name.

## Owned files

- `wiki/src/Std/Mobile/Navigation.md`, `wiki/src/Std/Mobile/Stream.md`
- `wiki/src/cbits/pudu-ios-navigation.md`, `wiki/src/cbits/pudu-ios-tabs.md`, `wiki/src/cbits/pudu-android-routes.md`
- `wiki/src/android/org/pudu/PuduNavigator.md`, `PuduTabs.md`, `PuduBridge.md`
- `wiki/src/test-fixtures/stdlib/UsesMobileNavigation.md`, `UsesMobileTabs.md`
- `wiki/src/examples/mobile/Pages.md`, `Tabs.md`
- `wiki/architecture/NATIVE-IOS-NAVIGATION.md`, `NATIVE-MOBILE.md`, `NATIVE-IOS-UI.md`
- `wiki/handoffs/1096-modal-styles.md`, `wiki/handoffs/_MOC.md`, `wiki/CHANGELOG.md`

## Known limits

- The style codes are verified on a simulator and a device only after the next action below. The wiki records the design, not a run.
- The fixture counts change: [[Uses Mobile Navigation]] answers 20 and [[Uses Mobile Tabs]] answers 11. The data spec that asserts those counts is not in this owned set and must be updated by its owner.
- The full screen sheet on iOS has no swipe dismissal, so it is closed only by the program. The other styles report one DISMISSED.

## Next action

Show each style in the Pages example on an iPhone simulator and an Android device, and record that a full screen sheet closes only by the program while the others report one DISMISSED.

## Referenced by

[[Std Mobile Navigation]] · [[Std Mobile Stream]] · [[pudu-ios-navigation]] · [[pudu-ios-tabs]] · [[PuduNavigator]] · [[PuduTabs]] · [[NATIVE-IOS-NAVIGATION]] · [[NATIVE-MOBILE]] · [[handoffs/_MOC]]
