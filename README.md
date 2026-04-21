# ptkw

An iOS app for learning European / Brazilian Portuguese pronunciation through
typed input and photo-based OCR, powered by Microsoft Azure Cognitive Services.

## Goal

Help a learner quickly hear how any Portuguese word or phrase should sound and
see its phonetic form — whether typed in by hand or captured from a real-world
sign, book, or menu photo.

## Features

### 1. Text input mode

- User types a Portuguese word or phrase into a text field.
- App displays:
  - the input text,
  - the IPA (or SAPI) phonetic transcription,
  - a playback control that speaks the text aloud.
- User can pick the Portuguese variant (Portugal `pt-PT` vs. Brazil `pt-BR`)
  and, optionally, a specific neural voice.
- Playback speed can be adjusted (e.g. 0.75×, 1.0×).
- Recent queries are kept in a local history for quick replay.

### 2. Photo / OCR mode

- User takes a new photo with the camera or picks an image from the library.
- App runs OCR on the image and overlays detected word bounding boxes on top
  of the photo.
- User can tap a single word, drag to select multiple adjacent words, or tap a
  whole line to select all of its words.
- For the current selection the app shows:
  - the recognized text,
  - its phonetic transcription,
  - a play button that speaks it aloud.
- Selections and their audio are cached so re-tapping the same word does not
  re-request the network.

### 3. Shared behavior

- Works offline for anything already cached (playback of previously spoken
  words, previously OCR'd images).
- Errors (no network, Azure quota exceeded, OCR failure) surface as inline
  messages, not modal alerts.
- All Azure requests go through a thin service layer so the TTS / OCR
  providers can be swapped later without touching the UI.

## Tech stack

- **Platform**: iOS 17+, Swift 5.9+, SwiftUI, Swift Concurrency (`async/await`).
- **Architecture**: feature modules (TextMode, PhotoMode) over a shared
  `AzureClient` layer; view models expose `@Observable` state.
- **Azure Cognitive Services**
  - **Speech** — Text-to-Speech with neural `pt-PT` / `pt-BR` voices; request
    SSML with `<mstts:viseme>` / phoneme output to obtain transcription.
  - **Computer Vision Read** (or **Document Intelligence**) — OCR with word-
    level bounding boxes.
- **Storage**: Core Data or SwiftData for history and cached audio/OCR blobs;
  audio files cached on disk keyed by `(text, voice, rate)` hash.
- **Secrets**: Azure keys are kept out of the repo (loaded from a local
  `Secrets.xcconfig` that is gitignored, and ultimately a token-exchange
  service for production).

## Out of scope (for v1)

- Translation to other languages.
- Grammar analysis / dictionary lookup.
- User accounts / cloud sync across devices.
- Android or web client.

## Status

Early planning.
