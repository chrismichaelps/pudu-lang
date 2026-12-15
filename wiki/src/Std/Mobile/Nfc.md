# Std.Mobile.Nfc

- Mirror: `packages/pudu/v0.1/lib/Std/Mobile/Nfc.pudu`
- Layer: Mobile Hardware Services (depends on `Std.Mobile.Stream`)

## Purpose

Reads NFC NDEF tags using `CoreNFC` (`NFCNDEFReaderSession`) on iOS and `NfcAdapter.enableReaderMode` on Android over `NFC_SCAN = 186` / `View.NfcRead = 97`.

## Grill Log

- **Q:** What happens on devices or simulators without NFC hardware?
  **A:** Resolved. Both hosts immediately deliver `View.NfcRead(reported, false, "")`.

## Referenced by

[[src/Std/_MOC]]
