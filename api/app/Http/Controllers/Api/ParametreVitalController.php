<?php

namespace App\Http\Controllers\Api;

use App\Enums\RoleUtilisateur;
use App\Enums\TypeParametreVital;
use App\Http\Controllers\Controller;
use App\Http\Requests\Vitaux\RequeteConfigurerSeuils;
use App\Http\Requests\Vitaux\RequeteEnregistrerMesure;
use App\Http\Resources\ParametreVitalResource;
use App\Models\MesureVitale;
use App\Policies\ParametreVitalPolicy;
use App\Services\ParametreVitalService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

/**
 * ============================================================
 * ParametreVitalController
 * ============================================================
 *
 * Contrôleur REST pour le module Paramètres Vitaux.
 *
 * Architecture : thin controller (contrôleur mince).
 * Toute la logique métier est dans ParametreVitalService.
 *
 * Ce contrôleur :
 *   1. Reçoit la requête HTTP validée
 *   2. Extrait les données nécessaires
 *   3. Délègue au service
 *   4. Formatte et retourne la réponse JSON
 *
 * Sécurité :
 *   - Toutes les routes requièrent auth:sanctum + verifier_statut
 *   - Le dossier est contrôlé par la politique ParametreVitalPolicy.
 *     → impossible pour un patient de saisir des données pour un autre
 *
 * Routes couvertes :
 *   POST   /api/parametres-vitaux                     → enregistrer()
 *   GET    /api/parametres-vitaux                     → historique()
 *   GET    /api/parametres-vitaux/{id}                → afficher()
 *   DELETE /api/parametres-vitaux/{id}                → supprimer()
 *   GET    /api/parametres-vitaux/dashboard           → dashboard()
 *   GET    /api/parametres-vitaux/statistiques        → statistiques()
 *   GET    /api/parametres-vitaux/graphique           → graphique()
 *   GET    /api/parametres-vitaux/resume-hebdomadaire → resumeHebdomadaire()
 *   GET    /api/parametres-vitaux/seuils              → seuils()
 *   POST   /api/parametres-vitaux/seuils              → configurerSeuils()
 *   DELETE /api/parametres-vitaux/seuils/{type}       → reinitialiserSeuils()
 * ============================================================
 */
class ParametreVitalController extends Controller
{
    public function __construct(
        private readonly ParametreVitalService $parametreVitalService
    ) {}

    // ─────────────────────────────────────────────────────────────────────
    // POST /api/parametres-vitaux
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Enregistre une nouvelle mesure de paramètre vital.
     *
     * Le patient_id est extrait du token Sanctum (sécurité).
     * Un médecin peut aussi saisir au nom d'un patient en passant
     * ?patient_id=uuid dans la requête (vérifié par la politique d’accès).
     *
     * @param  RequeteEnregistrerMesure  $requete  Données validées
     *
     * @response 201 {
     *   "succes": true,
     *   "message": "Mesure enregistrée. Niveau : Normal.",
     *   "donnees": {
     *     "mesure": { ...ParametreVitalResource },
     *     "alerte": null | { id, niveau, message }
     *   }
     * }
     */
    public function enregistrer(RequeteEnregistrerMesure $requete): JsonResponse
    {
        $patientId = $this->resoudrePatientId($requete, true);

        $resultat = $this->parametreVitalService->enregistrerMesure(
            $patientId,
            $requete->validated()
        );

        $niveau = $resultat['niveau'];

        return response()->json([
            'succes' => true,
            'message' => "Mesure enregistrée. Niveau : {$niveau->libelle()}.",
            'donnees' => [
                'mesure' => new ParametreVitalResource($resultat['mesure']),
                'alerte' => $resultat['alerte'] ? [
                    'id' => $resultat['alerte']->id,
                    'niveau' => $resultat['alerte']->niveau->value,
                    'message' => $resultat['alerte']->message,
                    'couleur' => $resultat['alerte']->niveau->couleur(),
                ] : null,
            ],
        ], 201);
    }

    // ─────────────────────────────────────────────────────────────────────
    // GET /api/parametres-vitaux
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Retourne l'historique paginé des mesures.
     *
     * Query params :
     *   ?type=frequence_cardiaque
     *   &date_debut=2025-01-01
     *   &date_fin=2025-01-31
     *   &niveau_alerte=urgence
     *   &source=manuelle
     *   &par_page=20
     */
    public function historique(Request $requete): JsonResponse
    {
        // Un médecin peut consulter l'historique de ses patients
        $patientId = $this->resoudrePatientId($requete);

        $filtres = $requete->only(['type', 'date_debut', 'date_fin', 'niveau_alerte', 'source']);
        $parPage = (int) $requete->get('par_page', 20);

        $historique = $this->parametreVitalService->obtenirHistorique(
            $patientId, $filtres, $parPage
        );

        return response()->json([
            'succes' => true,
            'donnees' => ParametreVitalResource::collection($historique),
            'meta' => [
                'page_courante' => $historique->currentPage(),
                'total' => $historique->total(),
                'par_page' => $historique->perPage(),
                'derniere_page' => $historique->lastPage(),
            ],
        ]);
    }

    // ─────────────────────────────────────────────────────────────────────
    // GET /api/parametres-vitaux/{id}
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Retourne le détail d'une mesure spécifique.
     *
     * @param  string  $id  UUID de la mesure
     */
    public function afficher(Request $requete, string $id): JsonResponse
    {
        $mesure = MesureVitale::with(['alerte', 'patient:id,nom,prenom'])
            ->findOrFail($id);
        abort_unless(app(ParametreVitalPolicy::class)->lire($requete->user(), $mesure->patient_id), 403);

        return response()->json([
            'succes' => true,
            'donnees' => ['mesure' => new ParametreVitalResource($mesure)],
        ]);
    }

    // ─────────────────────────────────────────────────────────────────────
    // DELETE /api/parametres-vitaux/{id}
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Supprime (soft delete) une mesure.
     */
    public function supprimer(string $id, Request $requete): JsonResponse
    {
        $mesure = MesureVitale::findOrFail($id);
        abort_unless(app(ParametreVitalPolicy::class)->ecrire($requete->user(), $mesure->patient_id), 403);
        $this->parametreVitalService->supprimerMesure($id, $requete->user());

        return response()->json([
            'succes' => true,
            'message' => 'Mesure supprimée avec succès.',
        ]);
    }

    // ─────────────────────────────────────────────────────────────────────
    // GET /api/parametres-vitaux/dashboard
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Retourne le tableau de bord complet du patient.
     * Contient : dernières valeurs + résumé du jour + nb mesures aujourd'hui.
     */
    public function dashboard(Request $requete): JsonResponse
    {
        $patientId = $this->resoudrePatientId($requete);
        $dashboard = $this->parametreVitalService->obtenirDashboard($patientId);

        return response()->json([
            'succes' => true,
            'donnees' => $dashboard,
        ]);
    }

    // ─────────────────────────────────────────────────────────────────────
    // GET /api/parametres-vitaux/statistiques
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Retourne les statistiques descriptives pour un type de paramètre.
     *
     * Query params :
     *   ?type=frequence_cardiaque    (obligatoire)
     *   &date_debut=2025-01-01       (optionnel, défaut : -7 jours)
     *   &date_fin=2025-01-31         (optionnel, défaut : aujourd'hui)
     */
    public function statistiques(Request $requete): JsonResponse
    {
        // Validation légère : seul 'type' est obligatoire ici
        $requete->validate([
            'type' => ['required', 'string', Rule::in(TypeParametreVital::valeurs())],
            'date_debut' => ['nullable', 'date'],
            'date_fin' => ['nullable', 'date', 'after_or_equal:date_debut'],
        ]);

        $patientId = $this->resoudrePatientId($requete);

        $stats = $this->parametreVitalService->obtenirStatistiques(
            $patientId,
            $requete->input('type'),
            $requete->input('date_debut'),
            $requete->input('date_fin')
        );

        return response()->json([
            'succes' => true,
            'donnees' => $stats,
        ]);
    }

    // ─────────────────────────────────────────────────────────────────────
    // GET /api/parametres-vitaux/graphique
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Retourne les données formatées pour les graphiques Flutter (fl_chart).
     */
    public function graphique(Request $requete): JsonResponse
    {
        $requete->validate([
            'type' => ['required', 'string', Rule::in(TypeParametreVital::valeurs())],
            'date_debut' => ['nullable', 'date'],
            'date_fin' => ['nullable', 'date'],
        ]);

        $patientId = $this->resoudrePatientId($requete);

        $donnees = $this->parametreVitalService->obtenirDonneesGraphique(
            $patientId,
            $requete->input('type'),
            $requete->input('date_debut'),
            $requete->input('date_fin')
        );

        return response()->json([
            'succes' => true,
            'donnees' => $donnees,
        ]);
    }

    // ─────────────────────────────────────────────────────────────────────
    // GET /api/parametres-vitaux/resume-hebdomadaire
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Retourne le résumé des 7 derniers jours (une ligne par jour).
     */
    public function resumeHebdomadaire(Request $requete): JsonResponse
    {
        $requete->validate([
            'type' => ['required', 'string', Rule::in(TypeParametreVital::valeurs())],
        ]);

        $patientId = $this->resoudrePatientId($requete);

        $resume = $this->parametreVitalService->obtenirResumeHebdomadaire(
            $patientId,
            $requete->input('type')
        );

        return response()->json([
            'succes' => true,
            'donnees' => $resume,
        ]);
    }

    // ─────────────────────────────────────────────────────────────────────
    // SEUILS PERSONNALISÉS
    // GET    /api/parametres-vitaux/seuils
    // POST   /api/parametres-vitaux/seuils
    // DELETE /api/parametres-vitaux/seuils/{type}
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Retourne les seuils d'alerte personnalisés du patient.
     */
    public function seuils(Request $requete): JsonResponse
    {
        $patientId = $this->resoudrePatientId($requete);
        $seuils = $this->parametreVitalService->obtenirSeuils($patientId);

        return response()->json([
            'succes' => true,
            'donnees' => ['seuils' => $seuils],
        ]);
    }

    /**
     * Configure les seuils d'alerte pour un patient (médecin ou admin).
     *
     * @param  string  $patientId  UUID du patient cible
     */
    public function configurerSeuils(RequeteConfigurerSeuils $requete, string $patientId): JsonResponse
    {
        abort_unless(app(ParametreVitalPolicy::class)->ecrire($requete->user(), $patientId), 403);
        $seuil = $this->parametreVitalService->configurerSeuils(
            $patientId,
            $requete->user(),
            $requete->validated()
        );

        return response()->json([
            'succes' => true,
            'message' => 'Seuils d\'alerte configurés avec succès.',
            'donnees' => ['seuil' => $seuil],
        ]);
    }

    /**
     * Réinitialise les seuils d'un type → retour aux valeurs physiologiques par défaut.
     *
     * @param  string  $patientId  UUID du patient
     * @param  string  $type  Valeur de TypeParametreVital
     */
    public function reinitialiserSeuils(Request $requete, string $patientId, string $type): JsonResponse
    {
        $user = $requete->user();
        abort_unless($user->aLaRole(RoleUtilisateur::MEDECIN) || $user->aLaRole(RoleUtilisateur::ADMIN), 403);
        abort_unless(app(ParametreVitalPolicy::class)->ecrire($user, $patientId), 403);
        $this->parametreVitalService->reinitialiserSeuils($patientId, $type);

        return response()->json([
            'succes' => true,
            'message' => 'Seuils réinitialisés aux valeurs physiologiques par défaut.',
        ]);
    }

    // ─────────────────────────────────────────────────────────────────────
    // MÉTHODE UTILITAIRE PRIVÉE
    // ─────────────────────────────────────────────────────────────────────

    /** Un identifiant explicite ne suffit jamais à ouvrir un dossier. */
    private function resoudrePatientId(Request $requete, bool $ecriture = false): string
    {
        $user = $requete->user();
        $patientId = $requete->validate(['patient_id' => ['sometimes', 'uuid']])['patient_id'] ?? $user->id;
        $policy = app(ParametreVitalPolicy::class);
        $autorise = $ecriture ? $policy->ecrire($user, $patientId) : $policy->lire($user, $patientId);
        abort_unless($autorise, 403);

        return $patientId;
    }
}
