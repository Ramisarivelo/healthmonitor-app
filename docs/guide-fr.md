# HealthMonitor · Guide de prise en main

[Présentation](../README.md) · [Installation détaillée](setup.md) · [Architecture](architecture.md) · [Confidentialité](../SECURITY.md)

Ce projet académique illustre le suivi de constantes vitales dans une interface Flutter en français. L’API Laravel gère les comptes, les mesures, les seuils, les alertes, les échanges et les rapports. Utiliser uniquement des profils fictifs. Les seuils n’ont fait l’objet d’aucune validation clinique.

## Démarrer sous Windows

Installer PHP 8.3, Composer 2, PostgreSQL 17, Flutter 3.41.9 et les outils Android. Créer les bases locales vides `healthmonitor` et `healthmonitor_test`. Prévoir un serveur SMTP de test sur le port 1025 qui intercepte les messages en local.

Dans l’invite de commandes, depuis la racine du projet, préparer l’environnement de l’API.

```cmd
cd api
copy .env.example .env
```

Compléter `DB_USERNAME` et `DB_PASSWORD` dans `api/.env` avec les accès du rôle PostgreSQL local. Vérifier le port et le nom de la base avant toute migration.

```cmd
composer install
composer check-platform-reqs
php artisan key:generate
php artisan migrate
php artisan serve --host=127.0.0.1 --port=8000
```

Vérifier [l’état de l’API](http://127.0.0.1:8000/up). Dans une seconde fenêtre ouverte à la racine du projet, lancer un émulateur Android puis exécuter ces commandes.

```cmd
cd mobile
flutter pub get --enforce-lockfile
flutter devices
flutter run --dart-define=API_URL=http://10.0.2.2:8000/api/
```

L’adresse `10.0.2.2` permet à l’émulateur Android de joindre l’ordinateur. Sur un téléphone physique, fournir une adresse HTTPS accessible depuis cet appareil. Firebase reste facultatif.

## Vérifier le parcours patient

1. Créer un compte fictif. Le domaine de l’adresse doit être résolu par le DNS. Le serveur SMTP de test doit intercepter l’envoi.
2. Ouvrir sur l’ordinateur le lien signé reçu dans la boîte de test. L’API confirme l’activation. Se connecter depuis Flutter.
3. Saisir une mesure de démonstration. Pour la tension artérielle, renseigner les deux valeurs. Vérifier le type, la date et la valeur dans l’historique.
4. Consulter le détail de la mesure. Si une règle de seuil déclenche une alerte, vérifier son association dans la réponse de l’API.
5. Se déconnecter. Vérifier que le jeton ne permet plus d’accéder au compte et qu’une perte de connexion ne réaffiche aucun historique d’un autre profil.

Aucun compte n’est livré. Les rôles médecin et administrateur nécessitent une attribution séparée. Pour tester automatiquement les rôles sans créer de compte permanent, suivre la [procédure de test](setup.md#6-reproduce-the-checks).

## Portée des vérifications

Les migrations ont été exécutées sur PostgreSQL local. Les tests couvrent notamment le lien de validation, les autorisations, la lecture des mesures et le traitement des erreurs réseau. Les livraisons de notifications, l’hébergement distant, la compilation native et le fonctionnement complet sur téléphone restent à vérifier. Le dépôt ne fournit ni comptes de service ni exports de patients.
