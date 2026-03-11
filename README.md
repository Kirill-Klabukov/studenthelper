# Student Helper

Student Helper is a modern iOS lecture companion built with SwiftUI. It helps students record lectures, generate transcripts, create AI-powered study material, and review the content in a clean study workflow.

The product UI is branded as LectureMind inside the app.

## Overview

Student Helper is designed around a simple flow:

1. Record a lecture.
2. Save the audio locally.
3. Generate a transcript.
4. Run AI analysis to produce study notes.
5. Review the transcript, summary, report, and flashcards.

The project uses SwiftUI for the interface, MVVM for state management, and a lightweight service container for dependency wiring.

## Highlights

- Clean lecture library with status tracking
- Built-in audio recording with pause and resume
- Real-time waveform feedback during recording
- Multi-language lecture support: English, Slovak, Russian
- Transcript formatting into readable blocks
- AI-generated summary, concepts, keywords, questions, and flashcards
- Study Mode for reviewing flashcards inside the app
- Export options for Markdown, PDF, and clipboard sharing
- Local fallback logic when AI configuration is missing or remote calls fail

## Current AI Stack

The project supports two layers of intelligence.

### Speech Recognition

- Primary transcription path: Apple Speech Recognition
- Optional cloud transcription service exists in the codebase for Whisper-based processing
- Language-aware handling for supported lecture languages

### AI Analysis

- Remote provider: OpenRouter
- Primary model in the app container: `meta-llama/llama-3.2-3b-instruct:free`
- Fallback models inside analysis services:
  - `meta-llama/llama-3.2-3b-instruct:free`
  - `google/gemma-2-9b-it:free`
  - `qwen/qwen-2.5-7b-instruct:free`
- Local fallback: heuristic analysis and local summary generation when no API key is available

## Screens

- Lecture list
- Recording screen
- Lecture detail view
- Transcript view
- AI report view
- Study Mode flashcards
- Edit lecture sheet

## Tech Stack

| Area | Technology |
| --- | --- |
| UI | SwiftUI |
| Language | Swift |
| Pattern | MVVM |
| Audio | AVFoundation |
| Speech Recognition | Speech framework |
| AI Analysis | OpenRouter Chat Completions API |
| Persistence | Local repository / JSON-backed storage |

## Project Structure

```text
studenthelper/
├── studenthelper/
│   ├── App/
│   ├── Models/
│   ├── Processing/
│   ├── Repositories/
│   ├── Services/
│   │   ├── Analysis/
│   │   ├── Audio/
│   │   ├── Export/
│   │   ├── SpeechRecognition/
│   │   └── Transcript/
│   ├── Utils/
│   ├── ViewModels/
│   └── Views/
│       ├── Components/
│       └── Screens/
└── studenthelper.xcodeproj/
```

## Getting Started

### Requirements

- macOS
- Xcode 15 or newer
- iOS Simulator or physical iPhone
- iOS deployment target configured by the project

### Run Locally

1. Open `studenthelper/studenthelper.xcodeproj` in Xcode.
2. Select the `studenthelper` scheme.
3. Run on an iOS Simulator or connected device.

## AI Configuration

The app no longer stores API keys in source code.

To enable OpenRouter analysis, provide an API key through one of these configuration paths.

### Option A: Environment Variable

Add this variable to your Xcode scheme:

```text
OPENROUTER_API_KEY=your_openrouter_key
```

### Option B: Info.plist Value

Add one of these keys to the app configuration:

```text
OPENROUTER_API_KEY
OpenRouterAPIKey
```

If no key is provided, the app still works. It falls back to local summary and heuristic analysis instead of remote AI.

## Permissions

The app requires these iOS permissions:

- Microphone access
- Speech recognition access

Make sure the corresponding usage descriptions are configured in the target settings.

## Architecture Notes

- `AppContainer` wires the app services together.
- `LectureProcessingQueue` orchestrates transcript and analysis work.
- `LectureRepository` manages local lecture persistence.
- `LectureDetailViewModel` coordinates playback, processing, summary generation, and deletion.
- Shared visual styling is centralized in `AppTheme.swift`.

## Production Readiness Improvements Already Applied

- Removed hardcoded OpenRouter secret from source code
- Added secure runtime configuration lookup for the AI key
- Added network session configuration without persistent caching for AI requests
- Added local fallback behavior when AI services are unavailable
- Refined the UI to a more consistent, production-style visual system

## Repository Hygiene

This project is prepared for GitHub with:

- A root `.gitignore` for Xcode, Swift, and macOS files
- No hardcoded AI API key in tracked source files
- Cleaner project-level documentation in English

## Suggested First Commit Scope

Recommended files for the initial public repository:

- App source code
- Xcode project files
- Root README
- Root `.gitignore`

Do not commit:

- `xcuserdata`
- DerivedData
- `.DS_Store`
- Private environment or secrets files

## Build Status

The project was validated locally with `xcodebuild`, and the latest verification completed successfully.

## Roadmap Ideas

- Replace remaining deprecated audio APIs
- Add in-app secure settings for AI provider keys
- Add tests for repository and processing flows
- Add screenshots for GitHub presentation

## License

No license file is currently included. Add one before publishing publicly if you want to define reuse rights.
