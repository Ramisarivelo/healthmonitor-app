<?php

use App\Http\Controllers\Api\Admin\AdminConfigurationNotificationController;
use App\Http\Controllers\Api\Admin\AdminConfigurationSecuriteController;
use App\Http\Controllers\Api\Admin\AdminJournalController;
use App\Http\Controllers\Api\Admin\AdminSurveillanceApiController;
use App\Http\Controllers\Api\Admin\AdminUtilisateurController;
use App\Http\Controllers\Api\Admin\DashboardAdminController;
use App\Http\Controllers\Api\AffectationController;
use App\Http\Controllers\Api\AlerteController;
use App\Http\Controllers\Api\AuthentificationController;
use App\Http\Controllers\Api\DashboardMedecinController;
use App\Http\Controllers\Api\DashboardPatientController;
use App\Http\Controllers\Api\FamilleController;
use App\Http\Controllers\Api\MessageController;
use App\Http\Controllers\Api\NotificationController;
use App\Http\Controllers\Api\ParametreVitalController;
use App\Http\Controllers\Api\ProfilMedicalController;
use App\Http\Controllers\Api\RapportController;
use App\Http\Controllers\Api\RecommandationController;
use App\Http\Controllers\Api\UtilisateurController;
use Illuminate\Support\Facades\Route;

/*
|--------------------------------------------------------------------------
| Routes API — HealthMonitor Backend
|--------------------------------------------------------------------------
|
| Structure organisée par modules :
|   1. Authentification (publiques)
|   2. Routes protégées (auth:sanctum + verifier_statut)
|      2.1 Authentification (protégées)
|      2.2 Utilisateurs
|      2.3 Profil Médical
|      2.4 Dashboard Patient
|      2.5 Paramètres Vitaux
|      2.6 Alertes
|      2.7 Recommandations
|      2.8 Famille
|      2.9 Patient (demandes d'affectation)
|      2.10 Affectations (API dédiée)
|      2.11 Rapports
|      2.12 Dashboard Médecin
|      2.13 Notifications
|      2.14 Administration (Dashboard + Config + Logs + Surveillance)
|
| Convention de nommage :
|   - Routes nommées en français (ex: auth.inscription)
|   - URLs en français avec tirets
|   - UUID validation via whereUuid()
|   - Middlewares : auth:sanctum, verifier_statut_compte, role:xxx
*/

// =============================================================================
// 1. MODULE AUTHENTIFICATION — Routes publiques (pas de token requis)
// =============================================================================
Route::prefix('auth')->name('auth.')->group(function () {

    Route::post('inscription', [AuthentificationController::class, 'inscription'])
        ->name('inscription')->middleware('throttle:5,1');

    Route::post('connexion', [AuthentificationController::class, 'connexion'])
        ->name('connexion')
        ->middleware('throttle:5,1');

    Route::post('mot-de-passe-oublie', [AuthentificationController::class, 'motDePasseOublie'])
        ->name('mot-de-passe-oublie')
        ->middleware('throttle:3,5');

    Route::post('reinitialiser-mot-de-passe', [AuthentificationController::class, 'reinitialiserMotDePasse'])
        ->name('reinitialiser-mot-de-passe');

    Route::get('verifier-email/{id}/{hash}', [AuthentificationController::class, 'verifierEmail'])
        ->name('verifier-email')
        ->middleware('signed');
});

// =============================================================================
// 2. ROUTES PROTÉGÉES (token Sanctum requis + statut actif)
// =============================================================================
Route::middleware(['auth:sanctum', 'verifier_statut_compte'])->group(function () {

    // =========================================================================
    // 2.1 MODULE AUTHENTIFICATION — Routes protégées
    // =========================================================================
    Route::prefix('auth')->name('auth.')->group(function () {
        Route::post('deconnexion', [AuthentificationController::class, 'deconnexion'])
            ->name('deconnexion');

        Route::get('moi', [AuthentificationController::class, 'moi'])
            ->name('moi');

        Route::post('changer-mot-de-passe', [AuthentificationController::class, 'changerMotDePasse'])
            ->name('changer-mot-de-passe');

        Route::post('renvoyer-verification', [AuthentificationController::class, 'renvoyerVerification'])
            ->name('renvoyer-verification');
    });

    // =========================================================================
    // 2.2 MODULE UTILISATEURS
    // =========================================================================
    Route::prefix('utilisateurs')->name('utilisateurs.')->group(function () {

        // ── Liste ────────────────────────────────────────────────────────────
        Route::get('/', [UtilisateurController::class, 'index'])
            ->name('index')
            ->middleware('role:admin,patient,medecin,famille');

        Route::post('/', [UtilisateurController::class, 'creer'])
            ->name('creer')
            ->middleware('role:admin');

        // ── Listes filtrées par rôle ──────────────────────────────────────
        Route::get('patients', [UtilisateurController::class, 'patients'])
            ->name('patients')
            ->middleware('role:admin,medecin,patient');

        Route::get('medecins', [UtilisateurController::class, 'medecins'])
            ->name('medecins')
            ->middleware('role:admin,patient');

        Route::get('famille', [UtilisateurController::class, 'famille'])
            ->name('famille')
            ->middleware('role:admin,patient');

        // ── CRUD ──────────────────────────────────────────────────────────
        Route::get('{id}', [UtilisateurController::class, 'afficher'])
            ->name('afficher')
            ->whereUuid('id');

        Route::patch('{id}', [UtilisateurController::class, 'mettreAJour'])
            ->name('mettre-a-jour')
            ->whereUuid('id');

        Route::delete('{id}', [UtilisateurController::class, 'supprimer'])
            ->name('supprimer')
            ->middleware('role:admin')
            ->whereUuid('id');

        Route::post('{id}/photo-profil', [UtilisateurController::class, 'uploadPhoto'])
            ->name('photo-profil')
            ->whereUuid('id');

        // ── Activation / Désactivation ────────────────────────────────────
        Route::post('{id}/activer', [UtilisateurController::class, 'activer'])
            ->name('activer')
            ->middleware('role:admin')
            ->whereUuid('id');

        Route::post('{id}/desactiver', [UtilisateurController::class, 'desactiver'])
            ->name('desactiver')
            ->middleware('role:admin')
            ->whereUuid('id');

        // ── Affectations Patient ↔ Médecin ──────────────────────────────
        Route::post('{patientId}/affecter-medecin', [UtilisateurController::class, 'affecterMedecin'])
            ->name('affecter-medecin')
            ->middleware('role:admin,medecin,patient')
            ->whereUuid('patientId');

        Route::delete('{patientId}/retirer-medecin/{medecinId}', [UtilisateurController::class, 'retirerMedecin'])
            ->name('retirer-medecin')
            ->middleware('role:admin,patient,medecin')
            ->whereUuid(['patientId', 'medecinId']);

        // ── Affectations Patient ↔ Famille ──────────────────────────────
        Route::post('{patientId}/affecter-famille', [UtilisateurController::class, 'affecterFamille'])
            ->name('affecter-famille')
            ->middleware('role:admin,patient')
            ->whereUuid('patientId');

        Route::post('{patientId}/confirmer-famille/{familleId}', [UtilisateurController::class, 'confirmerFamille'])
            ->name('confirmer-famille')
            ->middleware('role:admin,famille')
            ->whereUuid(['patientId', 'familleId']);

        Route::delete('{patientId}/retirer-famille/{familleId}', [UtilisateurController::class, 'retirerFamille'])
            ->name('retirer-famille')
            ->middleware('role:admin,patient,famille')
            ->whereUuid(['patientId', 'familleId']);
    });

    // =========================================================================
    // 2.3 MODULE PROFIL MÉDICAL
    // =========================================================================
    Route::prefix('utilisateurs/{utilisateurId}/profil-medical')
        ->name('profil-medical.')
        ->whereUuid('utilisateurId')
        ->group(function () {
            Route::get('/', [ProfilMedicalController::class, 'afficher'])->name('afficher');
            Route::post('/', [ProfilMedicalController::class, 'creer'])->name('creer');
            Route::patch('/', [ProfilMedicalController::class, 'mettreAJour'])->name('mettre-a-jour');
            Route::delete('/', [ProfilMedicalController::class, 'supprimer'])->name('supprimer');
            Route::get('resume', [ProfilMedicalController::class, 'resume'])->name('resume');
        });

    Route::prefix('patients/{utilisateurId}')->name('patients.')->whereUuid('utilisateurId')->group(function () {
        // Maladies chroniques
        Route::get('maladies', [ProfilMedicalController::class, 'listerMaladies'])->name('maladies.lister');
        Route::post('maladies', [ProfilMedicalController::class, 'ajouterMaladie'])->name('maladies.ajouter');

        // Médicaments
        Route::get('medicaments', [ProfilMedicalController::class, 'listerMedicaments'])->name('medicaments.lister');
        Route::post('medicaments', [ProfilMedicalController::class, 'ajouterMedicament'])->name('medicaments.ajouter');

        // Allergies
        Route::get('allergies', [ProfilMedicalController::class, 'listerAllergies'])->name('allergies.lister');
        Route::post('allergies', [ProfilMedicalController::class, 'ajouterAllergie'])->name('allergies.ajouter');
    });

    // Support legacy/Flutter routes where profilId is passed instead of utilisateurId
    Route::prefix('profils-medicaux/{profilId}')->whereUuid('profilId')->group(function () {
        // Allergies
        Route::post('allergies', [ProfilMedicalController::class, 'ajouterAllergieFlutter']);
        Route::patch('allergies/{id}', [ProfilMedicalController::class, 'mettreAJourAllergie'])->whereUuid('id');
        Route::delete('allergies/{id}', [ProfilMedicalController::class, 'supprimerAllergie'])->whereUuid('id');

        // Maladies chroniques
        Route::post('maladies-chroniques', [ProfilMedicalController::class, 'ajouterMaladieFlutter']);
        Route::patch('maladies-chroniques/{id}', [ProfilMedicalController::class, 'mettreAJourMaladie'])->whereUuid('id');
        Route::delete('maladies-chroniques/{id}', [ProfilMedicalController::class, 'supprimerMaladie'])->whereUuid('id');

        // Médicaments
        Route::post('medicaments', [ProfilMedicalController::class, 'ajouterMedicamentFlutter']);
        Route::patch('medicaments/{id}', [ProfilMedicalController::class, 'mettreAJourMedicament'])->whereUuid('id');
        Route::delete('medicaments/{id}', [ProfilMedicalController::class, 'supprimerMedicament'])->whereUuid('id');
    });

    // Routes sans utilisateurId (utilisation de l'ID de la ressource)
    Route::prefix('maladies')->name('maladies.')->group(function () {
        Route::patch('{maladieId}', [ProfilMedicalController::class, 'mettreAJourMaladie'])->name('mettre-a-jour')->whereUuid('maladieId');
        Route::delete('{maladieId}', [ProfilMedicalController::class, 'supprimerMaladie'])->name('supprimer')->whereUuid('maladieId');
    });

    Route::prefix('medicaments')->name('medicaments.')->group(function () {
        Route::patch('{medicamentId}', [ProfilMedicalController::class, 'mettreAJourMedicament'])->name('mettre-a-jour')->whereUuid('medicamentId');
        Route::delete('{medicamentId}', [ProfilMedicalController::class, 'supprimerMedicament'])->name('supprimer')->whereUuid('medicamentId');
    });

    Route::prefix('allergies')->name('allergies.')->group(function () {
        Route::patch('{allergieId}', [ProfilMedicalController::class, 'mettreAJourAllergie'])->name('mettre-a-jour')->whereUuid('allergieId');
        Route::delete('{allergieId}', [ProfilMedicalController::class, 'supprimerAllergie'])->name('supprimer')->whereUuid('allergieId');
    });

    // =========================================================================
    // 2.4 MODULE DASHBOARD PATIENT
    // =========================================================================
    Route::prefix('dashboard')->name('dashboard.')->middleware('role:patient,admin')->group(function () {
        Route::get('/', [DashboardPatientController::class, 'index'])->name('index');
        Route::get('etat-actuel', [DashboardPatientController::class, 'etatActuel'])->name('etat-actuel');
        Route::get('historique', [DashboardPatientController::class, 'historique'])->name('historique');
        Route::get('statistiques', [DashboardPatientController::class, 'statistiques'])->name('statistiques');
        Route::get('alertes', [DashboardPatientController::class, 'alertes'])->name('alertes');
    });

    // =========================================================================
    // 2.5 MODULE PARAMÈTRES VITAUX
    // =========================================================================
    Route::prefix('parametres-vitaux')->name('parametres-vitaux.')->group(function () {
        Route::post('/', [ParametreVitalController::class, 'enregistrer'])->name('enregistrer');
        Route::get('/', [ParametreVitalController::class, 'historique'])->name('historique');
        Route::get('dashboard', [ParametreVitalController::class, 'dashboard'])->name('dashboard');
        Route::get('statistiques', [ParametreVitalController::class, 'statistiques'])->name('statistiques');
        Route::get('graphique', [ParametreVitalController::class, 'graphique'])->name('graphique');
        Route::get('resume-hebdomadaire', [ParametreVitalController::class, 'resumeHebdomadaire'])->name('resume-hebdomadaire');

        // Seuils
        Route::get('seuils', [ParametreVitalController::class, 'seuils'])->name('seuils.afficher');
        Route::post('seuils/{patientId}', [ParametreVitalController::class, 'configurerSeuils'])
            ->name('seuils.configurer')->whereUuid('patientId');
        Route::delete('seuils/{patientId}/{type}', [ParametreVitalController::class, 'reinitialiserSeuils'])
            ->name('seuils.reinitialiser')->whereUuid('patientId');

        Route::get('{id}', [ParametreVitalController::class, 'afficher'])->name('afficher')->whereUuid('id');
        Route::delete('{id}', [ParametreVitalController::class, 'supprimer'])->name('supprimer')->whereUuid('id');
    });

    // =========================================================================
    // 2.6 MODULE ALERTES
    // =========================================================================
    Route::prefix('alertes')->name('alertes.')->group(function () {
        Route::get('/', [AlerteController::class, 'index'])->name('index');
        Route::get('historique', [AlerteController::class, 'historique'])->name('historique');
        Route::get('compteurs', [AlerteController::class, 'compteurs'])->name('compteurs');

        Route::get('{id}', [AlerteController::class, 'afficher'])->name('afficher')->whereUuid('id');
        Route::post('{id}/acquitter', [AlerteController::class, 'acquitter'])->name('acquitter')->whereUuid('id');
        Route::post('{id}/resoudre', [AlerteController::class, 'resoudre'])->name('resoudre')->whereUuid('id');
        Route::post('{id}/faux-positif', [AlerteController::class, 'fauxPositif'])->name('faux-positif')->whereUuid('id');

        // ✅ NOUVEAU : Alias friendly pour le patient
        Route::post('{id}/je-vais-bien', [AlerteController::class, 'jeVaisBien'])
            ->name('je-vais-bien')
            ->middleware('role:patient,admin')
            ->whereUuid('id');
    });

    // =========================================================================
    // 2.7 MODULE RECOMMANDATIONS
    // =========================================================================
    Route::prefix('recommandations')->name('recommandations.')->group(function () {
        // Patient
        Route::get('/', [RecommandationController::class, 'indexPatient'])
            ->name('index.patient')
            ->middleware('role:patient,admin');

        // Médecin
        Route::get('/medecin', [RecommandationController::class, 'indexMedecin'])
            ->name('index.medecin')
            ->middleware('role:medecin,admin');

        // Urgences non vues
        Route::get('/urgentes', [RecommandationController::class, 'urgentes'])
            ->name('urgentes')
            ->middleware('role:patient,admin');

        // Compteur
        Route::get('/compteur', [RecommandationController::class, 'compteur'])
            ->name('compteur')
            ->middleware('role:patient,admin');

        // CRUD
        Route::post('/', [RecommandationController::class, 'creer'])
            ->name('creer')
            ->middleware('role:medecin,admin');

        Route::get('{id}', [RecommandationController::class, 'afficher'])
            ->name('afficher')
            ->whereUuid('id');

        Route::patch('{id}/vue', [RecommandationController::class, 'marquerVue'])
            ->name('vue')
            ->whereUuid('id');

        Route::patch('{id}/accepter', [RecommandationController::class, 'accepter'])
            ->name('accepter')
            ->whereUuid('id');

        Route::patch('{id}/refuser', [RecommandationController::class, 'refuser'])
            ->name('refuser')
            ->whereUuid('id');

        Route::patch('{id}/realiser', [RecommandationController::class, 'realiser'])
            ->name('realiser')
            ->whereUuid('id');

        Route::delete('{id}', [RecommandationController::class, 'supprimer'])
            ->name('supprimer')
            ->whereUuid('id');
    });

    // =========================================================================
    // 2.8 MODULE FAMILLE
    // =========================================================================
    Route::prefix('famille')->name('famille.')->middleware('role:famille,admin')->group(function () {
        // Proches liés
        Route::get('proches', [FamilleController::class, 'patientsLies'])->name('proches');
        Route::get('proches/{patientId}', [FamilleController::class, 'detailPatient'])
            ->name('proches.detail')->whereUuid('patientId');

        // Alertes
        Route::get('alertes', [FamilleController::class, 'alertes'])->name('alertes');
        Route::get('alertes/{patientId}', [FamilleController::class, 'alertesPatient'])
            ->name('alertes.patient')->whereUuid('patientId');
        Route::patch('alertes/{alerteId}/vue', [FamilleController::class, 'marquerAlerteVue'])
            ->name('alertes.vue')->whereUuid('alerteId');

        // Historique
        Route::get('historique', [FamilleController::class, 'historique'])->name('historique');

    });

    // =========================================================================
    // 2.9 MODULE PATIENT — Demandes d'affectation
    // =========================================================================
    Route::prefix('patient')->name('patient.')->middleware('role:patient,admin')->group(function () {
        Route::post('demandes-affectation', [UtilisateurController::class, 'demanderAffectationMedecin'])
            ->name('demandes-affectation');
        Route::get('demandes-affectation', [UtilisateurController::class, 'mesDemandes'])
            ->name('mes-demandes');
        Route::delete('demandes-affectation/{demandeId}', [UtilisateurController::class, 'annulerDemande'])
            ->name('annuler-demande')->whereUuid('demandeId');

        // Demandes famille
        Route::get('demandes-famille', [DashboardPatientController::class, 'demandesFamille'])
            ->name('demandes-famille');
        Route::patch('demandes-famille/{familleId}/accepter', [DashboardPatientController::class, 'accepterFamille'])
            ->name('demandes-famille.accepter')->whereUuid('familleId');
        Route::patch('demandes-famille/{familleId}/refuser', [DashboardPatientController::class, 'refuserFamille'])
            ->name('demandes-famille.refuser')->whereUuid('familleId');

    });

    // =========================================================================
    // 2.10 MODULE AFFECTATIONS — API dédiée (AffectationRepository Flutter)
    // =========================================================================
    Route::prefix('affectations')->name('affectations.')->middleware('role:patient,admin')->group(function () {
        Route::post('demander', [AffectationController::class, 'demander'])->name('demander');
        Route::delete('{medecinId}/annuler', [AffectationController::class, 'annuler'])
            ->name('annuler')->whereUuid('medecinId');
        Route::get('mon-medecin', [AffectationController::class, 'monMedecin'])->name('mon-medecin');
        Route::get('{medecinId}/statut', [AffectationController::class, 'statut'])
            ->name('statut')->whereUuid('medecinId');
    });

    // =========================================================================
    // 2.11 MODULE RAPPORTS
    // =========================================================================
    Route::prefix('rapports')->name('rapports.')->group(function () {
        Route::get('mensuel', [RapportController::class, 'rapportMensuel'])->name('mensuel');
        Route::get('patient/{patientId}/mensuel', [RapportController::class, 'rapportPatient'])
            ->name('patient.mensuel')->whereUuid('patientId');
        Route::get('patient/{patientId}/pdf', [RapportController::class, 'telechargerPdf'])
            ->name('patient.pdf')->whereUuid('patientId');
        Route::get('patient/{patientId}/excel', [RapportController::class, 'telechargerExcel'])
            ->name('patient.excel')->whereUuid('patientId');
        Route::get('admin/global', [RapportController::class, 'rapportGlobal'])
            ->name('admin.global')->middleware('role:admin');
    });

    // =========================================================================
    // 2.12 MODULE DASHBOARD MÉDECIN
    // =========================================================================
    Route::prefix('medecin')->name('medecin.')->middleware('role:medecin,admin')->group(function () {
        // Demandes d'affectation (via DemandeAffectation model)
        Route::get('demandes-affectation', [DashboardMedecinController::class, 'demandesAffectation'])
            ->name('demandes-affectation');
        Route::patch('demandes-affectation/{demandeId}/accepter', [DashboardMedecinController::class, 'accepterDemande'])
            ->name('demandes-affectation.accepter')->whereUuid('demandeId');
        Route::patch('demandes-affectation/{demandeId}/refuser', [DashboardMedecinController::class, 'refuserDemande'])
            ->name('demandes-affectation.refuser')->whereUuid('demandeId');

        // Tableau de bord
        Route::get('tableau-de-bord', [DashboardMedecinController::class, 'tableauDeBord'])->name('tableau-de-bord');
        Route::get('patients', [DashboardMedecinController::class, 'indexPatients'])->name('patients');
        Route::get('patients/recherche', [DashboardMedecinController::class, 'rechercherPatients'])->name('patients.recherche');
        Route::get('patients/urgences', [DashboardMedecinController::class, 'urgences'])->name('patients.urgences');
        Route::post('patients/comparer', [DashboardMedecinController::class, 'comparerPatients'])->name('patients.comparer');

        Route::get('patients/{patientId}', [DashboardMedecinController::class, 'detailPatient'])
            ->name('patients.detail')->whereUuid('patientId');
        Route::get('patients/{patientId}/seuils', [DashboardMedecinController::class, 'voirSeuils'])
            ->name('patients.seuils')->whereUuid('patientId');
        Route::post('patients/{patientId}/seuils', [DashboardMedecinController::class, 'ajusterSeuils'])
            ->name('patients.seuils.ajuster')->whereUuid('patientId');
        Route::delete('patients/{patientId}/seuils/{type}', [DashboardMedecinController::class, 'reinitialiserSeuils'])
            ->name('patients.seuils.reinitialiser')->whereUuid('patientId');

        Route::post('patients/{patientId}/rapport', [DashboardMedecinController::class, 'genererRapport'])
            ->name('patients.rapport')->whereUuid('patientId');
        Route::get('statistiques', [DashboardMedecinController::class, 'statistiquesGlobales'])->name('statistiques');
        Route::get('alertes', [DashboardMedecinController::class, 'alertesActivesMedecin'])->name('alertes');
    });

    // Demande d'affectation (côté patient — rôle patient uniquement)
    Route::post('medecin/demande-affectation', [DashboardMedecinController::class, 'demanderAffectation'])
        ->name('medecin.demande-affectation')
        ->middleware('role:patient');

    // =========================================================================
    // 2.13 MODULE NOTIFICATIONS
    // =========================================================================
    Route::prefix('notifications')->name('notifications.')->group(function () {
        Route::get('historique/{id}', [NotificationController::class, 'historiqueUtilisateur'])
            ->name('historique')->whereUuid('id');

        Route::get('non-lues', [NotificationController::class, 'nonLues'])->name('non-lues');

        Route::put('{id}/marquer-lue', [NotificationController::class, 'marquerLue'])
            ->name('marquer-lue')->whereUuid('id');

        Route::post('tout-lire', [NotificationController::class, 'toutMarquerLu'])->name('tout-lire');

        Route::delete('{id}', [NotificationController::class, 'supprimer'])
            ->name('supprimer')->whereUuid('id');

        Route::post('token-fcm', [NotificationController::class, 'enregistrerTokenFcm'])->name('token-fcm');

        // Configuration (utilisateur courant)
        Route::get('configuration', [NotificationController::class, 'configuration'])->name('configuration');
        Route::put('configuration', [NotificationController::class, 'mettreAJourConfiguration'])
            ->name('configuration.update');

        // Test canal (admin)
        Route::post('tester-canal', [NotificationController::class, 'testerCanal'])
            ->name('tester-canal')->middleware('role:admin')->middleware('throttle:5,1');
    });

    // =========================================================================
    // 2.14 MODULE ADMINISTRATION
    // =========================================================================

    // ── Dashboard Admin ──────────────────────────────────────────────────────
    Route::prefix('admin/dashboard')->name('admin.dashboard.')->middleware('role:admin')->group(function () {
        Route::get('/', [DashboardAdminController::class, 'index'])->name('index');
        Route::get('stats', [DashboardAdminController::class, 'statistiques'])->name('stats');
        Route::get('alertes', [DashboardAdminController::class, 'alertes'])->name('alertes');
        Route::get('score', [DashboardAdminController::class, 'score'])->name('score');
        Route::get('activites', [DashboardAdminController::class, 'activites'])->name('activites');
        Route::get('tendances', [DashboardAdminController::class, 'tendances'])->name('tendances');
    });

    // ── Configuration Système ──────────────────────────────────────────────
    Route::prefix('admin/config')->name('admin.config.')->middleware('role:admin')->group(function () {
        // Notifications
        Route::get('notifications', [AdminConfigurationNotificationController::class, 'afficher'])
            ->name('notifications.afficher');
        Route::put('notifications', [AdminConfigurationNotificationController::class, 'mettreAJour'])
            ->name('notifications.mettreAJour');
        Route::post('notifications/tester', [AdminConfigurationNotificationController::class, 'testerCanal'])
            ->name('notifications.tester')->middleware('throttle:5,1');

        // Sécurité
        Route::get('securite', [AdminConfigurationSecuriteController::class, 'afficher'])
            ->name('securite.afficher');
        Route::put('securite', [AdminConfigurationSecuriteController::class, 'mettreAJour'])
            ->name('securite.mettreAJour');
        Route::post('securite/ip/bloquer', [AdminConfigurationSecuriteController::class, 'bloquerIp'])
            ->name('securite.bloquerIp');
        Route::post('securite/ip/debloquer', [AdminConfigurationSecuriteController::class, 'debloquerIp'])
            ->name('securite.debloquerIp');
        Route::get('securite/rapport', [AdminConfigurationSecuriteController::class, 'rapport'])
            ->name('securite.rapport');
    });

    // =========================================================================
    // 2.15 MODULE MESSAGERIE
    // =========================================================================

    Route::prefix('messages')->name('messages.')->middleware(['auth:sanctum', 'verifier_statut_compte'])->group(function () {
        // Récupère toutes les conversations de l'utilisateur connecté
        Route::get('conversations', [MessageController::class, 'conversations'])
            ->name('conversations');

        // Récupère les messages d'une conversation
        Route::get('conversations/{conversationId}', [MessageController::class, 'messages'])
            ->name('messages')
            ->whereUuid('conversationId');

        // Envoie un message
        Route::post('/', [MessageController::class, 'send'])
            ->name('send');

        // Marque une conversation comme lue
        Route::patch('conversations/{conversationId}/lire', [MessageController::class, 'markAsRead'])
            ->name('mark-as-read')
            ->whereUuid('conversationId');

        // Compte les messages non lus
        Route::get('non-lus', [MessageController::class, 'countUnread'])
            ->name('count-unread');
    });

    // ── Notifications Admin ─────────────────────────────────────────────────
    Route::prefix('admin/notifications')->name('admin.notifications.')->middleware('role:admin')->group(function () {
        Route::get('configuration', [AdminConfigurationNotificationController::class, 'afficher'])
            ->name('configuration.afficher');
        Route::put('configuration', [AdminConfigurationNotificationController::class, 'mettreAJour'])
            ->name('configuration.update');
        Route::post('tester-canal', [AdminConfigurationNotificationController::class, 'testerCanal'])
            ->name('tester-canal')->middleware('throttle:5,1');
        Route::get('historique', [AdminConfigurationNotificationController::class, 'historique'])
            ->name('historique');
    });

    // ── Journal / Logs ──────────────────────────────────────────────────────
    Route::prefix('admin')->name('admin.')->middleware('role:admin')->group(function () {
        // Logs système
        Route::prefix('logs')->name('logs.')->group(function () {
            Route::get('systeme', [AdminJournalController::class, 'systeme'])->name('systeme');
            Route::get('audit', [AdminJournalController::class, 'audit'])->name('audit');
            Route::get('api', [AdminJournalController::class, 'api'])->name('api');
            Route::post('purger', [AdminJournalController::class, 'purger'])->name('purger');
            Route::get('statistiques', [AdminJournalController::class, 'statistiques'])->name('statistiques');
        });

        // Surveillance API
        Route::prefix('surveillance')->name('surveillance.')->group(function () {
            Route::get('dashboard', [AdminSurveillanceApiController::class, 'dashboard'])->name('dashboard');
            Route::get('trafic', [AdminSurveillanceApiController::class, 'trafic'])->name('trafic');
            Route::get('endpoints-lents', [AdminSurveillanceApiController::class, 'endpointsLents'])->name('endpoints-lents');
            Route::get('erreurs', [AdminSurveillanceApiController::class, 'erreurs'])->name('erreurs');
            Route::get('activite-ip', [AdminSurveillanceApiController::class, 'activiteIp'])->name('activite-ip');
            Route::post('purger', [AdminSurveillanceApiController::class, 'purger'])->name('purger');
        });

        // Utilisateurs Admin
        Route::prefix('utilisateurs')->name('utilisateurs.')->group(function () {
            Route::get('/', [AdminUtilisateurController::class, 'index'])->name('index');
            Route::get('statistiques', [AdminUtilisateurController::class, 'statistiques'])->name('statistiques');
        });
    });

}); // Fin du groupe protégé
