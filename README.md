# StepUp Mobile

Flutter mobile client for the StepUp Laravel REST API.

## Current implementation

- Register and login through Laravel Sanctum.
- Store the access token using secure device storage.
- Restore the session with `GET /api/me` when the app starts.
- Revoke the current token through `POST /api/logout`.
- Navigate to the StepUp home screen after successful authentication.

## Requirements

- Flutter SDK compatible with the Dart constraint in `pubspec.yaml`.
- Laravel API running and reachable from the device/emulator.

Install dependencies:

```bash
flutter pub get
```

## API base URL

The default API URL is configured for the Android emulator:

```
http://10.0.2.2:8000/api
```

If Laravel uses another port, pass the URL when running Flutter:

```bash
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api
```

For a physical Android device, replace `10.0.2.2` with the computer's LAN IP address, and make sure both devices are on the same network and the firewall allows the Laravel port.

For web or desktop, use a URL reachable from that platform, for example `http://127.0.0.1:8000/api`.

The Android manifest currently allows cleartext HTTP for local development. Use HTTPS and disable cleartext traffic before a production release.

## Authentication API contract

| Method | Endpoint | Purpose |
|---|---|---|
| POST | `/register` | Create account and return token + user |
| POST | `/login` | Authenticate and return token + user |
| GET | `/me` | Restore/validate authenticated session |
| POST | `/logout` | Revoke current Sanctum token |

Authenticated requests send `Authorization: Bearer <token>`.

Registration sends `password_confirmation`, as required by Laravel's `confirmed` validation rule.
