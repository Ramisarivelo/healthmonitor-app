# Architecture and request flow

[Overview](../README.md) · [Setup](setup.md) · [Data handling](../SECURITY.md)

## Component boundaries

```mermaid
flowchart LR
    subgraph Mobile["Flutter client"]
        Pages["Pages and widgets"] --> State["BLoC"]
        State --> Repos["Feature repositories"]
        Repos --> HTTP["Dio / HTTP"]
        HTTP --> Tokens["Secure token storage"]
    end
    subgraph Server["Laravel API"]
        Auth["Routing and Sanctum"] --> Policy["Validation and authorization"]
        Policy --> Svc["Services"]
        Svc --> ORM["Repositories and Eloquent"]
        Svc --> Output["PDF and Excel exports"]
    end
    HTTP -->|JSON| Auth
    ORM --> DB[("PostgreSQL")]
    Svc -.-> SMTP["Configured mail transport"]
    Svc -.-> Push["Optional Firebase Cloud Messaging"]
```

The Flutter [composition root](../mobile/lib/injection_container.dart) registers dependencies. Shared networking, theming, constants and notification setup live under [core](../mobile/lib/core/). Feature folders under [features](../mobile/lib/features/) group models, repositories, state and pages. The API separates [HTTP handling](../api/app/Http/), [services](../api/app/Services/), [repositories](../api/app/Repositories/) and [models](../api/app/Models/). The [migrations](../api/database/migrations/) define the schema.

## Reading lifecycle

```mermaid
sequenceDiagram
    participant UI as Flutter
    participant API as ParametreVitalController
    participant Access as ParametreVitalPolicy
    participant Service as ParametreVitalService
    participant DB as PostgreSQL
    UI->>API: POST /api/parametres-vitaux with bearer token
    API->>Access: Check patient ID, role and assignment
    alt Access denied
        API-->>UI: 403
    else Authorized
        API->>Service: Validated input
        Service->>Service: Evaluate threshold and level
        Service->>DB: Insert mesures_vitales
        opt Threshold triggers an alert
            Service->>DB: Insert alertes referencing the measurement
        end
        Service-->>API: Reading, level and optional alert
        API-->>UI: 201 JSON
    end
```

The [request validator](../api/app/Http/Requests/Vitaux/RequeteEnregistrerMesure.php) checks the measurement type, values, source and timestamp. The [access policy](../api/app/Policies/ParametreVitalPolicy.php) allows the owning patient, a doctor with an active assignment or an administrator. Family views are separate. The main readings path uses [MesureVitale](../api/app/Models/MesureVitale.php), [ParametreVitalService](../api/app/Services/ParametreVitalService.php) and [ParametreVitalResource](../api/app/Http/Resources/ParametreVitalResource.php). The API serializes the second blood pressure value from `metadata.valeur_secondaire`. The Flutter [repository](../mobile/lib/features/parametres_vitaux/data/repositories/parametre_vital_repository.dart) requests records for the selected patient and propagates connectivity failures.

## Route guide

All paths below are relative to `/api`. Use `Accept: application/json`. Protected routes also require `Authorization: Bearer <token>`. Check [routes/api.php](../api/routes/api.php) for middleware, request methods and restrictions.

| Action | Method and path | Notes |
| --- | --- | --- |
| Register | `POST auth/inscription` | Patient or family member. Verification by email |
| Activate | `GET auth/verifier-email/{id}/{hash}` | Open the full signed URL sent by the server |
| Start a session | `POST auth/connexion` | The token is returned under `donnees.token` |
| Check or close a session | `GET auth/moi`, `POST auth/deconnexion` | Requires an active account |
| Record a reading | `POST parametres-vitaux` | `type` and `valeur_primaire`, with `valeur_secondaire` for blood pressure |
| Review readings | `GET parametres-vitaux`, `GET parametres-vitaux/{id}` | Filter by `type`, `date_debut`, `date_fin` or `niveau_alerte` |
| View alerts and linked patients | `GET alertes`, `GET famille/proches` | Role and context dependent |
| Conversations | `GET messages/conversations`, `POST messages` | Requires authorized participants |
| Reports | `GET rapports/mensuel`, `GET rapports/patient/{patientId}/pdf`, `GET rapports/patient/{patientId}/excel` | Exported files must stay outside Git |

Run `php artisan route:list --path=api` from `api/` for the complete inventory.

## Maintenance notes

- The schema still contains older tables, including `parametres_vitaux` and `alertes_vitales`. The tested readings path writes `mesures_vitales` and links `alertes.parametre_vital_id` to that record. Check reporting and historical admin queries before planning a data migration.
- The public route list excludes unused declarations without controller implementations, including older family invitations, admin journal details and some admin user actions. Existing family request and admin log routes remain in the route inventory.
- The test suite checks route dispatch targets and selected workflows. Extend the feature tests before changing authorization, assignment, notification or export behavior. Never assume that a visible button is an authorization check.
