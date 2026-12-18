# Development setup

[Overview](../README.md) · [Architecture](architecture.md) · [Guide français](guide-fr.md)

## 1. Prepare the tools

| Component | Local verification environment |
| --- | --- |
| API | PHP 8.3, Composer 2, dependencies pinned in [composer.lock](../api/composer.lock) |
| Database | PostgreSQL 17.12 on loopback |
| Client | Flutter 3.41.9 with Dart 3.11.5, [pubspec.lock](../mobile/pubspec.lock) |
| Android development | Android SDK, emulator or device, Java 17 and the Flutter Android toolchain |

Check `php -m`, `composer --version` and `flutter doctor -v`. Enable PostgreSQL PDO, cURL, OpenSSL, mbstring, XML/DOM, ZIP, GD, fileinfo, sodium and the extensions required by Composer. Inspect the result of `composer check-platform-reqs`. No Node build or hosted API is needed for the Laravel service.

## 2. Prepare a local database and mail catcher

Use a local PostgreSQL role dedicated to development. Its only required databases are the ones it owns. A database administrator can create the databases with the following SQL, replacing `healthmonitor_dev` with that local role.

```sql
CREATE DATABASE healthmonitor OWNER healthmonitor_dev;
CREATE DATABASE healthmonitor_test OWNER healthmonitor_dev;
```

Start a development SMTP catcher such as Mailpit on loopback port 1025. Keep all messages local. The server sends verification emails synchronously. Start the catcher before signing up so a failed SMTP connection does not leave an unverified account.

## 3. Run Laravel

From `api/`, copy [.env.example](../api/.env.example) to `.env`. Enter the local database username and password in that file. Confirm the database name and loopback address before running migrations.

| Variable | Development value |
| --- | --- |
| `APP_URL` | `http://127.0.0.1:8000`. Signed verification links must use the same host and port when opened |
| `DB_CONNECTION`, `DB_HOST`, `DB_PORT` | `pgsql`, `127.0.0.1`, `5432` or your local port |
| `DB_DATABASE` | `healthmonitor` |
| `MAIL_MAILER`, `MAIL_HOST`, `MAIL_PORT` | `smtp`, `127.0.0.1`, `1025` |
| `FIREBASE_CREDENTIALS` | Leave blank for local use |

```sh
composer install
composer check-platform-reqs
php artisan key:generate
php artisan config:clear
php artisan migrate
php artisan migrate:status
php artisan route:list --path=api
php artisan serve --host=127.0.0.1 --port=8000
```

Generate the application key once per new environment. Do not run the setup against an existing deployment. This snapshot targets a fresh schema. Default notification preferences are configured during migration. The seeder creates no user accounts.

Verify `GET /` returns a JSON object identifying HealthMonitor and `GET /up` responds successfully. Registration requires a first name, last name, email and matching `mot_de_passe` and `mot_de_passe_confirmation`. Use a fictional account with an email domain that resolves in DNS. The local catcher must intercept delivery. Use at least eight characters with mixed case, a number and a symbol. Open the signed link in the captured message, then sign in. Patient and family roles are allowed at public registration. Privileged users require separate administrative provisioning.

## 4. Run Flutter

From `mobile/`, start the emulator and choose the Android device listed by Flutter.

```sh
flutter pub get --enforce-lockfile
flutter devices
flutter run --dart-define=API_URL=http://10.0.2.2:8000/api/
```

The debug default is `10.0.2.2` for Android and `127.0.0.1` elsewhere. Only an emulator maps that Android address to the development host. On a physical device use a reachable HTTPS development endpoint. Release builds require an explicit HTTPS URL ending in `/api/`. Credentials, query strings and fragments in this URL are rejected. Restart the client after changing compile-time options.

The checked-in Android project includes Gradle settings and wrapper properties. Launch it through the Flutter CLI so generated files are prepared. A real release also needs an application ID, platform signing and a deployment-specific backend.

## 5. Optional notifications

Leave `ENABLE_FCM` unset for the simplest setup. For an isolated Firebase project, supply all client settings required by [PushConfig](../mobile/lib/core/notifications/push_config.dart) through Flutter build definitions.

| Client option | Purpose |
| --- | --- |
| `ENABLE_FCM=true` | Request Firebase initialization |
| `FIREBASE_API_KEY`, `FIREBASE_APP_ID` | Client SDK settings for this platform |
| `FIREBASE_PROJECT_ID`, `FIREBASE_SENDER_ID` | Project and messaging configuration |
| `FCM_VAPID_KEY` | Web public key. The web messaging service worker must also be provisioned separately |

Register the platform app, match its identifier, configure permissions and install any required platform configuration locally. The Android Google Services plugin is applied only when its local configuration exists. Apple devices require separate push capabilities and APNs configuration. These integrations have not been tested against live services.

On the server, `FIREBASE_CREDENTIALS` points to a readable service account file outside this checkout and the web root. Never pass that credential to Flutter. The client options are embedded in compiled apps and cannot hold server secrets. SMS is unavailable and no Twilio credentials are required.

## 6. Reproduce the checks

Use a separate local `healthmonitor_test` database. Inside `api/`, copy `.env` to `.env.testing` and set `APP_ENV=testing`, `DB_DATABASE=healthmonitor_test`, `MAIL_MAILER=array` and a blank `FIREBASE_CREDENTIALS`. Keep `DB_HOST=127.0.0.1`, remove any `DB_URL` override and verify the configured port. Both files are ignored by Git.

```sh
composer validate --strict
composer audit --locked
php artisan config:clear
php artisan migrate --env=testing
php vendor/bin/phpunit
php vendor/bin/pint --test app config routes database tests bootstrap/app.php
```

The [API tests](../api/tests/Feature/ApiTest.php) run in transactions. They exercise a signed verification link from a captured notification, check the session and inspect access to fictional readings. The tests substitute notifications and bypass the registration DNS lookup in the testing environment. They never require a production mailbox.

From `mobile/`, run the following checks.

```sh
flutter pub get --enforce-lockfile
dart format --output=none --set-exit-if-changed lib test
dart analyze
flutter test --no-pub
flutter build bundle --debug --no-pub
```

The bundle checks Flutter compilation and packages assets. Run `flutter run` on a target device to check native plugin wiring. The Windows validation used the debug bundle target `windows-x64` and an isolated PHP CLI environment with filesystem probes for sandbox permission checks.

## Troubleshooting

| Observation | Check |
| --- | --- |
| Registration reports an email error | Confirm the SMTP catcher is running and the domain resolves. Avoid repeated submissions of a registered email. |
| Verification fails | Use the original signed URL on the host before expiry. Check the clock, host, port and application key. |
| API returns 401 or 403 | Verify account activation, bearer token, role and active patient assignment. |
| Emulator cannot reach the API | Verify `/up` on the host, emulator address and `/api/` suffix. Check the debug network policy. |
| A table is missing during tests | Check `.env.testing`, clear cached config and run migrations in the test environment. |
| Notifications do not arrive | Confirm platform registration and device permission, then check the server configuration without printing credentials or device tokens. |
