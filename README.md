# Flodo AI Take-Home - Task Management App

This project is a Task Management Flutter app built for the Flodo assignment.

## Chosen Scope

- Track: **B - Mobile Specialist**
- Stretch Goal: **Recurring Tasks Logic**

## Features Implemented

- CRUD for tasks (Create, Read, Update, Delete)
- Task data model fields:
  - Title
  - Description
  - Due Date
  - Status (`To-Do`, `In Progress`, `Done`)
  - Blocked By (optional, links to one existing task)
- Search by title on main screen
- Status filter dropdown on main screen
- Sort dropdown + quick status counts
- Optional "Clear Done" action
- Visual blocked state:
  - If task B is blocked by task A and A is not done, task B is shown in a muted/disabled visual style
- Draft persistence for task creation:
  - If user exits creation accidentally, typed values are restored when opening create form again
- Simulated delay:
  - 2-second delay on every **create** and **update**
  - Save button shows loading and is disabled to prevent duplicate taps
- Recurring tasks (stretch):
  - Recurrence options: None, Daily, Weekly
  - When a recurring task is marked `Done`, a new duplicate task is auto-created with due date moved to next cycle
- Light/Dark mode + multiple selectable color themes (soft UI styling)

## Tech Stack

- Flutter + Dart
- Local persistence:
  - `sqflite` for task storage
  - `shared_preferences` for creation-draft persistence

## Run Instructions

1. Install Flutter SDK (stable).
2. In project root, install packages:

   ```bash
   flutter pub get
   ```

3. Run app:

   ```bash
   flutter run
   ```

## Project Structure

- `lib/main.dart` - main UI, list view, search/filter, blocked visuals, status updates
- `lib/models/task_item.dart` - task model, status and recurrence enums
- `lib/data/task_repository.dart` - local DB repository, 2-second create/update delay, recurring duplication logic, draft store
- `lib/widgets/task_form_sheet.dart` - create/edit form, validation, save loading state, draft restore/save
- `lib/theme/app_themes.dart` - theme presets (light/dark + color seeds)

## AI Usage Report

### Most Helpful Prompts

- "Build a polished Flutter task app with CRUD, local database persistence, and status-based filtering."
- "Implement draft persistence for a Flutter form so text survives accidental close/reopen."
- "Implement recurring task logic: on marking done, create next occurrence with shifted due date."

### AI Hallucination Example and Fix

- Issue: AI suggested a Dart SDK version constraint that did not match the local installed SDK, causing `flutter pub get` to fail.
- Fix: Updated `pubspec.yaml` SDK constraint to match local Dart version and re-ran dependency resolution.
