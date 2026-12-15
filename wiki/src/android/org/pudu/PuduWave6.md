---
type: module
path: "@root/packages/pudu/v0.1/android/org/pudu/PuduWave6.java"
fidelity: Active
domain: "[[Android Host]]"
subsystem: "[[Android Host]]"
tags: [module, android, contacts, calendar, locale]
aliases: [Android Wave Six Services]
---

# Android Wave Six Services

## Purpose and interface

A group of native services for a Pudu app on Android: keeping the screen awake, contacts, calendar
events, haptic feedback, the device locale, and loading a font from a file.

Events used: `EVENT_COMPLETED` (47), `EVENT_CONTACTS_LIST` (102), `EVENT_CALENDAR_EVENTS` (103),
`EVENT_LOCALE_INFO` (104) and `EVENT_FONT_LOADED` (105).

Entry points: `keepAwake`, `contactsQuery` (with a limit and a text query), `contactsAdd`,
`contactsDelete`, `calendarQuery` (over a start and end time in whole seconds), `calendarDelete`,
`hapticPlay` (by kind), `localeQuery` and `fontLoad` (by family name and path).

## Grill Log

- **Q:** Why are the query results separate events instead of one reply? **A:** Each query returns a list of a different shape, so each has its own event code the Pudu side can decode.

## Referenced by

[[Android Host]]
