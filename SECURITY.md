# Data handling and responsible reporting

HealthMonitor is an academic application. Use fictional data in a dedicated local environment. The code has not been qualified for clinical use, emergency alerting or production processing of patient information.

## What stays private

- Application keys, database URLs and passwords, SMTP credentials, server account JSON, device tokens, mobile signing keys and platform configuration.
- Account data, health records, messages, photos, database dumps, backups, exported reports, mail captures and runtime logs.
- The local files `api/.env` and `api/.env.testing`. Only [the example environment](api/.env.example) belongs in Git.

Do not place user uploads or reports in web-accessible source folders. Restrict access to server storage and local mail capture. Use a dedicated database and a separate test database. Do not connect demonstration builds to a real patient service.

## Controls and limitations

- Registration limits role selection and requires email activation. Sanctum authenticates protected API requests.
- The readings controller checks patient ownership or a current doctor assignment. Tests also cover revocation. These checks do not certify every module or role.
- The request monitor records the route template, status, timings and size. The generic audit trait records affected record identifiers and changed field names instead of entire rows. Audit records and server logs can still contain identifying metadata. Restrict access and define retention limits.
- The readings repository does not reuse a shared offline history. The client discards the obsolete shared cache on startup. Use a separate test device or profile and clear local app data after demonstrations.
- Before a deployment, review every access path, file download, export, backup, logging destination and notification payload. Verify TLS, rate limits, role provisioning, isolation and deletion procedures in the target environment.

## Before sharing changes

Review `git status --short`, `git diff --cached --name-only` and the actual staged changes. Check new binary files manually. Ignoring a file does not remove a previously committed version from history. If a credential has been committed anywhere, replace or revoke it with the provider and review access logs.

Report concerns privately to the repository owner. Include the affected component, version and a reproduction using fictional records. Never attach credentials, real exports, patient screenshots or unredacted logs to a public issue.
