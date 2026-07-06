# StudyFlow AI

An intelligent, responsive study planner that demonstrates practical data
structures and algorithms through a production-oriented Flutter application.

## Current milestone

Phase 13 provides the cross-platform Flutter scaffold, Material 3 design system,
Riverpod application state, declarative routing, adaptive navigation, and a
responsive Firebase authentication flow, a premium responsive dashboard,
Hive-persisted subjects, and a custom adjacency-list topic graph with BFS, DFS,
cycle validation, and topological learning paths. Persistent tasks integrate
the custom min heap, explainable priority scoring, stable Merge Sort, and
custom-stack undo/redo. A replaceable rule-based recommendation engine now
combines prerequisite readiness, confidence, exam weight, completion, and
recent study history into explainable sessions.
Analytics now derives completion, confidence, deadline load, priority bands, and
subject workload from persisted data with responsive `fl_chart` visualizations.
The product-completion milestone adds a unified deadline and exam calendar, a
configurable focus/break timer with daily session counts, and durable offline
appearance and study-routine settings.
The workflow-polish milestone converts the dashboard from static preview content
into a live local command centre derived from persisted subjects, tasks, and
focus sessions, with clearer empty states and cross-screen quick actions.
The final demo-readiness milestone adds a Settings-based sample-data loader and
a presentation checklist so the full Subjects → Topics → Tasks → Dashboard →
Calendar → Focus → Analytics workflow can be demonstrated quickly.

## Demo mode

1. Create an account, then sign in with the registered email and password.
2. Open **Settings**.
3. Press **Load sample data** in the **Demo readiness** card.
4. Return to **Dashboard** and walk through the live recommendation, today's
   plan, subject progress, calendar deadlines, focus timer, and analytics.

Firebase Authentication protects accounts, while Firestore synchronizes each
student's subjects, topics, tasks, learning paths, progress, and preferences.
Hive remains the offline cache and migrates existing local data on first cloud
sign-in.

See [docs/demo_checklist.md](docs/demo_checklist.md) for a presentation script.

## Run locally

```sh
flutter pub get
flutter run
```

## Quality checks

```sh
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter build web --release
```
