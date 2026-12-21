# FinXL Calling - Flutter App

Web dashboard for the **FinXL Calling** platform. Operations staff use it to call students, track every call, listen to recordings and message students and trainers.

It talks to the REST API in [finxl-call-backend](https://github.com/sakshibadhe6/finxl-call-backend).

The initial Flutter project was created by [Piyanshi8](https://github.com/Piyanshi8/FinXL-Calling). The backend connection and the screens below were built on top of it.

## Screens

- **Login** with role-based accounts
- **Dashboard**: live call statistics (total, completed, missed, pending) and recent calls
- **Calling**: search students, add or edit them, and start a click-to-call; shows whether the backend is in test or live mode
- **Call History**: every call with status, duration and date, with search
- **Recordings**: calls that have a recording, with a link to listen
- **Messages**: one-to-one chat with unread badges and live updates
- **Settings** and **Help & Support**: placeholders

## Tech stack

- Flutter (web)
- `http` for the API, `url_launcher` for opening recordings
- Backend: Node.js, Express, SQLite, Exotel

## Getting started

### 1. Start the backend

Follow the steps in the [backend repo](https://github.com/sakshibadhe6/finxl-call-backend). It should be running at `http://localhost:3001`.

### 2. Run the app

You need Flutter with Dart 3.14.2 or newer.

```bash
flutter pub get
flutter run -d chrome
```

On Windows, plugins such as `url_launcher` need **Developer Mode** turned on (Settings, then For developers).

### 3. Sign in

Use any of the test logins (password `finxl123`):

- `operations@finxl.com`
- `admin@finxl.com`
- `trainer@finxl.com`
- `placement@finxl.com`
- `student@finxl.com`

To chat, open a second browser window (for example Incognito) and sign in as another user.

## Configuration

The backend address is set in `lib/features/auth/auth_service.dart`:

```dart
static const String baseUrl = 'http://localhost:3001/api';
```

`useMockLogin` in the same file lets the app sign in without a backend. Keep it `false` when the backend is running.

## Project structure

```
lib/
  features/
    auth/        Login and AuthService
    dashboard/   Main layout, sidebar and statistics
    calls/       Calling, call history, recordings and CallService
    chat/        Messages screen and ChatService
```

## Roadmap

- User management for admins
- Call notes, outcomes and follow-up reminders
- Reports and export
- Settings screen
- Hosted deployment