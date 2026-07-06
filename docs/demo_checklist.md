# StudyFlow AI demo checklist

Use this sequence for the final project walkthrough.

## Setup

1. Run the app.
2. Create an account, then sign in with its registered credentials.
3. Open **Settings**.
4. Press **Load sample data**.

## Presentation route

1. **Dashboard** — show live metrics, today's plan, and the explainable study
   recommendation.
2. **Subjects** — show the seeded Data Structures and Database Systems subjects.
3. **Learning path** — show topics and prerequisite relationships.
4. **Tasks** — show pending/completed work, min-heap recommendation, merge-sort
   ordering, and undo/redo support.
5. **Calendar** — show task deadlines and exam dates merged into one academic
   timeline.
6. **Focus** — start the timer and point out configurable focus/break settings.
7. **Analytics** — show completion, confidence, workload, and priority views.
8. **Settings** — show theme, focus routine, cloud synchronization, and demo data.

## Algorithm talking points

- Custom min heap powers the next-task queue.
- Stable merge sort orders task and calendar views.
- Directed graph models topic prerequisites and prevents cycles.
- BFS, DFS, and topological ordering explain learning paths.
- Custom stack powers task undo/redo.
- Custom hash map is included in the data-structure foundation tests.

## Final quality commands

```sh
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter build web --release
```
