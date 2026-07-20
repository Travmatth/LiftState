# LiftState

LiftState is a native iPhone and Apple Watch strength-training execution app. The current exercise, set, prescription, next action, and rest timer stay glanceable on Apple Watch and through an iPhone Live Activity.

## What is implemented

- Editable plans, days, ordered straight-set/superset/timed blocks, and exercises
- Deterministic, persistent workout state machine
- Correct superset sequencing: rest begins after the complete round
- One-tap set completion with automatic weight/repetition logging
- Absolute end-date rest and timed-exercise timers
- Workout history, volume, and previous-performance context
- Apple Watch workout controller with completion, skip, add-time, overview, and haptics
- WatchConnectivity snapshot/command bridge
- Lock Screen and Dynamic Island Live Activity
- Local-first atomic JSON persistence and interrupted-session resume
- Unit tests for sequencing and timer behavior

## Open and run

1. Open `LiftState.xcodeproj` in Xcode 26 or newer.
2. Select the **LiftState** target and replace `com.example.LiftState` with your bundle identifier.
3. Select your Apple Developer team for the iPhone, Watch, and widget targets.
4. Keep the companion bundle IDs nested under the iPhone bundle ID.
5. Enable HealthKit for the app identifier in the Developer portal if you want HealthKit recording.
6. Choose an iPhone paired with an Apple Watch, then Run.

The repository ships with sample Push/Pull/Legs data so the primary flow is immediately testable.

## Verification

Core tests run through the shared Xcode scheme:

```sh
xcodebuild -project LiftState.xcodeproj -scheme LiftState \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro Max' test
```

Device-SDK compile checks:

```sh
xcodebuild -project LiftState.xcodeproj -target LiftStateWidgets -sdk iphoneos CODE_SIGNING_ALLOWED=NO build
xcodebuild -project LiftState.xcodeproj -target LiftStateWatch -sdk watchos CODE_SIGNING_ALLOWED=NO build
```

The full combined scheme requires installed iOS Simulator or device platform support plus local signing.

## Architecture

`WorkoutSession` owns all workout progression. Views submit commands but do not choose the next exercise. `SessionSnapshot` is Codable and is the synchronization/persistence boundary. Timers store `timerEndDate`; no persisted decrementing counter is used.

The app database is currently an atomic local Codable store. This keeps the MVP portable between the phone, Watch, widget, and tests. A later SwiftData migration can preserve these Codable transfer models while moving plan/history storage behind a repository protocol.

## Intentional MVP gaps

- HealthKit capability and permission strings are configured, but completed-workout writes are not yet implemented.
- Live Activity buttons/App Intents and a watch-face complication are follow-on work; the Live Activity itself is implemented.
- CloudKit, circuits, substitutions, advanced analytics, and media are outside the requested v1 boundary.
- Watch workouts presently depend on the iPhone session as source of truth. Adding `HKWorkoutSession` is the next step for extended runtime and workout metrics.
