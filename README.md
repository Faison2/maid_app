# Maid Match

A two-sided marketplace app: **maids** register, browse and apply to jobs;
**employers** post jobs, review applicants and hire. Both sides chat in-app.

Built with Flutter, no third-party packages.

## Running

```bash
flutter pub get
flutter run
```

The app starts empty — there is no seeded or hardcoded content. Register from
the login screen (pick a role first): create an employer account to post a job,
then a maid account to see it in the feed and apply.

State lives in memory for the lifetime of the process, so a restart clears it
until a backend is connected.

## The journeys

**Maid:** splash → login/sign-up (2 steps: account, then skills, rate,
availability and bio) → home feed with search, categories and skill-matched
jobs → job detail → apply with a message and optional rate → track status under
*Applied* → chat with the employer → manage saved jobs and profile.

**Employer:** splash → login/sign-up (account, then household details) →
dashboard with open-job and applicant counts → post a job (category, pay,
schedule, start date, required skills, live-in) → applicant inbox per job →
shortlist / hire / decline → browse the maid directory and invite someone to a
job → chat.

Hiring marks the job **filled**, declines the other applicants and posts a note
into the hired maid's chat thread.

## Structure

```
lib/
  main.dart                  theme (teal palette) + AppScope wiring
  models/                    user, job, application, chat
  data/
    app_state.dart           single in-memory store (auth, jobs, applications, chat)
  widgets/                   shared UI: cards, chips, headers, bottom nav, empty states
  screens/
    splash/  login/  auth/   onboarding and registration
    home_gate.dart           routes a signed-in user to the right shell
    maid/                    home, search, job detail, applications, saved, profile
    employer/                dashboard, post job, applicant inbox, maid directory, profile
    chat/                    inbox and thread
```

## Connecting a backend

All reads and writes go through `AppState` (`lib/data/app_state.dart`), a
`ChangeNotifier` exposed via `AppScope`. Replace its method bodies — `logIn`,
`signUp`, `postJob`, `applyToJob`, `setApplicationStatus`, `sendMessage` — with
API calls; the widget tree does not change. Nothing else reads or writes data
directly, and no screen depends on fixed records.

Not yet wired: photo upload in chat and on profiles (needs `image_picker`),
push notifications, payments, and ratings written after a job completes.

## Tests

```bash
flutter test
```

`test/journey_test.dart` builds its own accounts and jobs through `AppState`
and covers sign-up and login rules, posting a job, search, applying, the hiring
rules, the auto-created chat thread and the empty-state screens.
