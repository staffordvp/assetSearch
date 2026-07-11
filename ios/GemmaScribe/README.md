# GemmaScribe

Record your voice, transcribe it fully on-device with a local Gemma 4 E2B
model via MediaPipe, and copy the transcript into any other app.

This project was written without access to Xcode or a Mac, so **it has not
been built or run**. Treat it as a working starting point that needs to be
opened, generated, and verified on your machine before you trust it.

## How it works

- **Recording**: `AVAudioRecorder` captures mono 16kHz PCM WAV audio, the
  format Gemma's audio encoder expects (`Sources/Services/AudioRecorder.swift`).
- **Transcription**: `GemmaTranscriptionService` wraps MediaPipe's
  `LlmInference` API, feeding it the recorded audio plus a "transcribe
  verbatim" prompt (`Sources/Services/TranscriptionService.swift`).
- **Model loading**: Gemma model files are multi-GB and licensed under
  Google's Gemma Terms of Use, so they are not bundled in the app or this
  repo. `ModelStore` lets you import a `.task` file you've downloaded
  yourself via the Files picker; it's copied into the app's Documents
  directory and reused across launches.
- **UI**: `ContentView` is a single screen — a record button, a transcript
  view, and a copy-to-clipboard button.

## Requirements

- Xcode 15 or later
- [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`)
- [CocoaPods](https://cocoapods.org) (`brew install cocoapods` or `gem install cocoapods`)
- A physical iPhone for real testing — on-device LLM inference is not
  well supported in the Simulator, and you'll want to record real audio
  from the microphone.

## Setup

```sh
cd ios/GemmaScribe
xcodegen generate      # generates GemmaScribe.xcodeproj from project.yml
pod install             # pulls in MediaPipeTasksGenAI / MediaPipeTasksGenAIC
open GemmaScribe.xcworkspace
```

Build and run on a real device (Signing & Capabilities → pick your team).

## Getting the Gemma 4 E2B model

> **Note on this section:** my training data ends January 2026, and it's now
> mid-2026. I don't have verified, first-hand details on Gemma 4's release —
> its exact model card, download URL, license terms, or whether MediaPipe's
> iOS SDK supports its audio modality the same way it did for Gemma 3n E2B/E4B.
> The steps below are my best inference from the Gemma 3n naming/workflow
> (`E2B` = the smaller "effective 2B parameter" on-device variant), **not a
> confirmed Gemma 4 source**. Please verify against whatever model card you
> have for Gemma 4 E2B, and paste me the exact download URL or docs page if
> you'd like me to tailor this further.

1. Accept the Gemma license and download the E2B `.task` model file
   (`int4` quantized, to keep size/RAM down) from Google's model hub —
   search Kaggle/Hugging Face/ai.google.dev for "Gemma 4 E2B" to find the
   current canonical listing, since I can't confirm the exact URL myself.
2. Read the current MediaPipe LLM Inference docs for the exact model
   variant/quantization the iOS SDK supports for Gemma 4 E2B — confirm the
   audio-modality support story hasn't changed from what's assumed below.
3. Copy the `.task` file onto your iPhone (AirDrop, Files app, iCloud
   Drive, etc.), then in the app tap **Import Model** and pick it.

## Known risks / things to verify on your Mac

- **Audio-modality API surface.** MediaPipe's iOS GenAI SDK's support for
  feeding audio into `LlmInference.Session` is newer and less proven than
  on Android. The method names used in `TranscriptionService.swift`
  (`addAudio`, `generateResponse`) reflect the documented pattern at
  time of writing but **must be checked against whatever
  `MediaPipeTasksGenAI` pod version `pod install` actually pulls in** —
  Google has been iterating on this API. If `addAudio` doesn't exist on
  your installed version, check the pod's public headers/docs for the
  current equivalent.
- **Model size vs. app/device constraints.** Even int4-quantized E2B-class
  models are commonly 2-4GB+ (verify Gemma 4 E2B's actual footprint).
  Loading one takes noticeable time and RAM;
  older/lower-RAM iPhones may struggle or get jettisoned by the OS.
  `ContentView` shows a "Loading Gemma model…" state for this reason —
  expect it to take real time on first load.
- **No App Store icon.** `AppIcon.appiconset` is an empty stub; add real
  icon images before distributing.
- **MVP scope.** This is intentionally just record → transcribe → copy.
  No recording history, no share sheet, no settings beyond model import.

## Project layout

```
ios/GemmaScribe/
├── project.yml                  # XcodeGen spec (source of truth for the Xcode project)
├── Podfile                      # CocoaPods deps (MediaPipe)
└── GemmaScribe/
    ├── Info.plist
    └── Sources/
        ├── App/GemmaScribeApp.swift
        ├── Views/ContentView.swift
        ├── Services/AudioRecorder.swift
        ├── Services/TranscriptionService.swift
        ├── Services/ModelStore.swift
        └── Assets.xcassets/
```

The generated `.xcodeproj` and `.xcworkspace` are gitignored — re-run
`xcodegen generate && pod install` after pulling changes.
