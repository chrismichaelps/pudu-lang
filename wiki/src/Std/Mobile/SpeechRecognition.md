# Std.Mobile.SpeechRecognition

- Mirror: `packages/pudu/v0.1/lib/Std/Mobile/SpeechRecognition.pudu`
- Layer: Mobile Audio Services (depends on `Std.Mobile.Stream`)

## Purpose

Streams live speech-to-text transcription using `SFSpeechRecognizer` + `AVAudioEngine` (iOS) and `android.speech.SpeechRecognizer` (Android) over `SPEECH_LISTEN = 183` / `View.SpeechResult = 94`.

## Grill Log

- **Q:** How are partial and final transcripts distinguished?
  **A:** Resolved. `View.SpeechResult(reported, isFinal, transcript)` sets `isFinal = false` for interim results and `isFinal = true` on completion.

## Referenced by

[[src/Std/_MOC]]
