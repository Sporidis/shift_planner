# Shift planner

A shift planning app for a fictional bakery chain, **Bakkerij De Korenaar** (one bakehouse and three shops).
The manager plans the week on a laptop; employees check their own shifts on their phone.

> Portfolio project, work in progress.

## Features (V1)

- Week timeline per location, with lead and student badges and hours vs. contract hours
- Add, edit and delete shifts with live rule checks
- Planning rules: blocking (shift length, overlap) and warnings (rest time, students, coverage, absences, contract hours)
- Issues panel that lists every warning in the week
- Employee management with archiving
- Read-only "My shifts" view on phone
- Light and dark theme

## Tech stack

|                   |                                      |
| ----------------- | ------------------------------------ |
| Framework         | Flutter (web, Windows, Android, iOS) |
| State management  | Riverpod                             |
| Routing           | go_router                            |
| Local data        | drift (SQLite)                       |
| Component catalog | Widgetbook                           |
| CI                | GitHub Actions                       |

## Architecture

Feature-first folders:

```text
lib/
  app/        app setup, router, app shell
  core/       theme, database, errors, utils
  shared/     widgets used by 2+ features
  features/   schedule, employees, locations, auth
              each with domain/ data/ presentation/
```

- `domain/` is pure Dart: models and the rules engine, no Flutter imports, fully unit tested.
- Screens read colors from the theme only, so new themes need no screen changes.
- New widgets start in their feature's `presentation/widgets/` and move to `shared/` only when a second feature needs them.
- Dependencies point one way: `features` → `shared` + `core`, never back.

## Getting started

Requirements: Flutter (stable channel).

```bash
git clone git@github.com:Sporidis/shift_planner.git
cd shift_planner
flutter pub get
flutter run -d chrome
```

Run the checks:

```bash
flutter analyze
flutter test
```

## Screenshots

Coming soon.

## Roadmap

- **V1 – MVP:** see the [milestone](https://github.com/Sporidis/shift_planner/milestones)
- **V2:** real accounts, location management, absences, week copy, drag and drop, glass theme
