# HealthMonitor

**A Flutter app and a Laravel REST API for tracking vital signs.** A patient can record a reading, review its history and see an alert when a configured threshold is crossed. The project also includes clinician and family views, messaging and monthly reports. The interface and API field names are in French.

[Guide en français](docs/guide-fr.md) · [Architecture and API](docs/architecture.md) · [Local setup and tests](docs/setup.md) · [Data handling](SECURITY.md)

> Academic software for local demonstrations with fictional records. The alert rules have no clinical validation. Do not use this application to make care decisions, handle emergencies or store real health information.

## Follow a reading

1. The patient signs up, follows a time-limited verification link and signs in. The app sends the Sanctum bearer token with protected requests.
2. The patient records a heart rate, blood pressure, oxygen saturation, temperature or blood glucose reading. The API validates the input and checks access to the selected patient.
3. Laravel stores the measurement in PostgreSQL. The alert service evaluates its level. The history view can filter readings by type and date.
4. A doctor with an active assignment can consult the patient's history. The API tests cover revoking this assignment. Family access uses separate routes.

## Project map

| Directory | Start here | What it contains |
| --- | --- | --- |
| [mobile](mobile/) | [Application entry point](mobile/lib/main.dart) | Flutter, Dart, BLoC, GetIt, Dio, secure token storage, platform projects and tests |
| [api](api/) | [API routes](api/routes/api.php) | Laravel 12, PHP 8.3, Sanctum, Eloquent, PostgreSQL migrations, PDF and Excel reports |
| [docs](docs/) | [Setup](docs/setup.md) | Local environment, checks, optional integrations and architecture |

## Run locally

Use PHP 8.3 with Composer 2, PostgreSQL 17, Flutter 3.41.9 with Dart 3.11.5 and an Android emulator. Create empty databases named `healthmonitor` and `healthmonitor_test` with a local role that owns them. Start a local SMTP catcher on port 1025 for registration. See [setup](docs/setup.md) for extensions, environment settings and platform details.

```sh
git clone https://github.com/Ramisarivelo/healthmonitor-app.git
cd healthmonitor-app/api
cp .env.example .env
```

On Windows CMD use `copy .env.example .env`. Set `DB_USERNAME` and `DB_PASSWORD` in `api/.env`, then run the following from `api/`.

```sh
composer install
php artisan key:generate
php artisan migrate
php artisan serve --host=127.0.0.1 --port=8000
```

Open [the local service](http://127.0.0.1:8000/) and check [its health endpoint](http://127.0.0.1:8000/up). From the repository root in a second terminal, run the client.

```sh
cd mobile
flutter pub get --enforce-lockfile
flutter devices
flutter run --dart-define=API_URL=http://10.0.2.2:8000/api/
```

Choose an Android emulator. `10.0.2.2` reaches the host from the emulator. Open the verification email in the local mail catcher on the host. No default user, hosted database, Firebase project or private key is supplied.

## Verification and limits

| Check | Local evidence |
| --- | --- |
| Database | 40 migrations on an empty PostgreSQL 17 database |
| API | 8 PHPUnit tests, including the signed activation link, token revocation, access to readings, alert retrieval and audit metadata |
| Mobile | 6 Flutter tests, Dart static analysis and a debug Flutter asset bundle |
| Code quality | Composer validation, optimized PSR-4 autoload, Laravel Pint and Dart formatting |

The tests use disposable fixtures. Testing that route handlers exist does not establish that every screen works end to end. Native releases, a real device, remote PostgreSQL, SMTP delivery and Firebase delivery still need separate checks. SMS delivery is unavailable. The original project used Supabase for PostgreSQL. Local development requires no Supabase account.

Read the [security notes](SECURITY.md) before enabling integrations. The public repository starts with a clean history and contains source code and schema migrations only, alongside tests, documentation and app assets.
