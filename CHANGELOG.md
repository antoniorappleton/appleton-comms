# Changelog

Appleton Comms has two apps: a Garmin watch app and an Android companion app.
Each release has one version number, tagged `vX.Y.Z` in git. The two apps keep
their own version numbers, because an app that did not change in a release
keeps its last version.

| Release | Date | Watch app | Android app | Tag |
|---|---|---|---|---|
| 1.5.0 | 2026-12-06 | 1.5.0 | 1.3.0 | `v1.5.0` |
| 1.3.1 | 2026-11-27 | 1.3.1 | 1.3.0 | `v1.3.1` |
| 1.2.0 | 2026-11-23 | 1.2.0 | 1.1.0 | `v1.2.0` |
| 1.1.0 | 2026-11-23 | 1.1.0 | 1.1.0 | `v1.1.0` |
| 1.0.0 | 2026-11-23 | 1.0.0 | 1.0.0 | `v1.0.0` |

The Android version is set in `AndroidApp/app/version.properties`. The watch
version appears only in the names of the exported files
(`AppletonComms-X.Y.Z.iq`), because Connect IQ manifests have no version field.

## 1.5.0: fewer clicks, and a polished Portuguese UI (watch only)

- **Repetir:** the contact menu offers the last message sent to that contact
  first, so a repeat takes two clicks. It also retries a message that failed.
- The contact menu opens on the action last used with that contact.
- Quick messages are listed most sent first.
- The whole watch UI is in Portuguese. The names of Android settings stay in
  English ("Text messages"...) so that they match the phone app.
- The confirmation, status and location screens keep their text out of the
  Instinct's cut bottom corners. SMS error reasons fit on one line.
- Unit tests for the new logic (`monkeydo -t`).
- 1.4.0 was an internal test build. Its changes are part of 1.5.0.

## 1.3.1: real SMS result and faster typing

- Android 1.3.0: the phone reports whether the SMS was actually sent, or why
  not (no service, SMS turned off, no permission...).
- Watch 1.3.1: the watch shows that result. The keyboard gets shortcuts, smart
  focus, word suggestions and next-word suggestions.

## 1.2.0: send location (watch only)

- Send the watch's GPS position by SMS, as a map link.

## 1.1.0: contact search

- Search all phone contacts from the watch, and send them messages.

## 1.0.0: first release

- Fork of Handsfree, renamed Appleton Comms, with its own store listing.
- Send SMS from the watch: quick messages, edited on the phone, and a keyboard.
- Signed release build of the Android app.
