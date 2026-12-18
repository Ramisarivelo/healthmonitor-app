<?php

namespace App\Http\Controllers\Api;

use App\Enums\CanalNotification;
use App\Enums\RoleUtilisateur;
use App\Enums\StatutAlerte;
use App\Enums\TypeParametreVital;
use App\Http\Controllers\Controller;
use App\Http\Requests\Medecin\RequeteAjusterSeuils;
use App\Http\Requests\Medecin\RequeteComparaisonPatients;
use App\Http\Requests\Medecin\RequeteRapportPatient;
use App\Http\Requests\Medecin\RequeteRecherchePatient;
use App\Http\Resources\AlerteResource;
use App\Http\Resources\Medecin\PatientCardResource;
use App\Http\Resources\Medecin\PatientDetailResource;
use App\Models\Alerte;
use App\Models\DemandeAffectation;
use App\Models\Utilisateur;
use App\Repositories\Interfaces\ISeuilAlerteRepository;
use App\Services\DashboardMedecinService;
use App\Services\NotificationService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;

/**
 * ============================================================
 * DashboardMedecinController — Module H
 * ============================================================
 *
 * Contrôleur REST dédié au tableau de bord médecin.
 * Respecte rigoureusement le principe thin controller :
 *   1. Valide via FormRequest
 *   2. Délègue à DashboardMedecinService
 *   3. Formate via API Resource
 *   4. Retourne JSON standardisé
 *
 * Zéro logique métier dans ce contrôleur.
 *
 * Toutes les routes sont protégées par :
 *   - auth:sanctum       (token valide)
 *   - verifier_statut    (compte actif)
 *   - role:medecin,admin (droits médecin)
 *
 * Routes (préfixe /api/medecin) :
 *
 *   GET    /medecin/tableau-de-bord              → tableauDeBord()
 *   GET    /medecin/patients                     → indexPatients()
 *   GET    /medecin/patients/recherche           → rechercherPatients()
 *   GET    /medecin/patients/urgences            → urgences()
 *   GET    /medecin/patients/{patientId}         → detailPatient()
 *   GET    /medecin/patients/{patientId}/seuils  → voirSeuils()
 *   POST   /medecin/patients/{patientId}/seuils  → ajusterSeuils()
 *   DELETE /medecin/patients/{patientId}/seuils/{type} → reinitialiserSeuils()
 *   POST   /medecin/patients/{patientId}/rapport → genererRapport()
 *   POST   /medecin/patients/comparer            → comparerPatients()
 *   GET    /medecin/statistiques                 → statistiquesGlobales()
 *   GET    /medecin/alertes                      → alertesActivesMedecin()
 *   POST   /medecin/demande-affectation          → demanderAffectation()
 *   GET    /medecin/demandes-affectation         → demandesAffectation()
 *   PATCH  /medecin/demandes-affectation/{demandeId}/accepter → accepterDemande()
 *   PATCH  /medecin/demandes-affectation/{demandeId}/refuser  → refuserDemande()
 * ============================================================
 */
class DashboardMedecinController extends Controller
{
    public function __construct(
        private readonly DashboardMedecinService $dashboardService,
        private readonly NotificationService $notificationService
    ) {}

    // ─────────────────────────────────────────────────────────────────────
    // GET /api/medecin/tableau-de-bord
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Tableau de bord principal du médecin.
     */
    public function tableauDeBord(Request $requete): JsonResponse
    {
        $statsGlobales = $this->dashboardService->obtenirStatistiquesGlobales(
            $requete->user()
        );

        return response()->json([
            'succes' => true,
            'donnees' => [
                'indicateurs' => $statsGlobales['indicateurs'],
                'patients_en_urgence' => PatientCardResource::collection(
                    $statsGlobales['patients_en_urgence']
                ),
                'nb_patients_en_urgence' => $statsGlobales['nb_patients_en_urgence'],
                'date_calcul' => $statsGlobales['date_calcul'],
            ],
        ]);
    }

    // ─────────────────────────────────────────────────────────────────────
    // GET /api/medecin/patients
    // ─────────────────────────────────────────────────────────────────────

    public function indexPatients(RequeteRecherchePatient $requete): JsonResponse
    {
        $filtres = $requete->only(['statut_alerte', 'statut_compte']);
        $parPage = (int) $requete->get('par_page', 15);

        $patients = $this->dashboardService->listerPatients(
            $requete->user(), $filtres, $parPage
        );

        return response()->json([
            'succes' => true,
            'donnees' => PatientCardResource::collection($patients),
            'meta' => [
                'page_courante' => $patients->currentPage(),
                'total' => $patients->total(),
                'par_page' => $patients->perPage(),
                'derniere_page' => $patients->lastPage(),
            ],
        ]);
    }

    // ─────────────────────────────────────────────────────────────────────
    // GET /api/medecin/patients/recherche
    // ─────────────────────────────────────────────────────────────────────

    public function rechercherPatients(RequeteRecherchePatient $requete): JsonResponse
    {
        $terme = $requete->validated()['recherche'] ?? '';
        $parPage = (int) $requete->get('par_page', 10);

        $patients = $this->dashboardService->rechercherPatients(
            $requete->user(), $terme, $parPage
        );

        return response()->json([
            'succes' => true,
            'donnees' => PatientCardResource::collection($patients),
            'meta' => [
                'terme_recherche' => $terme,
                'total_resultats' => $patients->total(),
                'page_courante' => $patients->currentPage(),
                'derniere_page' => $patients->lastPage(),
            ],
        ]);
    }

    // ─────────────────────────────────────────────────────────────────────
    // GET /api/medecin/patients/urgences
    // ─────────────────────────────────────────────────────────────────────

    public function urgences(Request $requete): JsonResponse
    {
        $statsGlobales = $this->dashboardService->obtenirStatistiquesGlobales(
            $requete->user()
        );

        return response()->json([
            'succes' => true,
            'donnees' => [
                'patients_en_urgence' => PatientCardResource::collection(
                    $statsGlobales['patients_en_urgence']
                ),
                'nb_patients_en_urgence' => $statsGlobales['nb_patients_en_urgence'],
            ],
        ]);
    }

    // ─────────────────────────────────────────────────────────────────────
    // GET /api/medecin/patients/{patientId}
    // ─────────────────────────────────────────────────────────────────────

    public function detailPatient(Request $requete, string $patientId): JsonResponse
    {
        $detail = $this->dashboardService->obtenirDetailPatient(
            $requete->user(), $patientId
        );

        return response()->json([
            'succes' => true,
            'donnees' => [
                'patient' => new PatientDetailResource($detail['patient']),
                'alertes_actives' => $detail['alertes_actives'],
                'dernieres_mesures' => $detail['dernieres_mesures'],
                'statistiques_30j' => $detail['statistiques_30j'],
                'graphiques_7j' => $detail['graphiques_7j'],
                'seuils_configures' => $detail['seuils_configures'],
                'resume_journalier' => $detail['resume_journalier'],
                'compteurs_alertes' => $detail['compteurs_alertes'],
                'date_generation' => $detail['date_generation'],
            ],
        ]);
    }

    // ─────────────────────────────────────────────────────────────────────
    // GET /api/medecin/patients/{patientId}/seuils
    // ─────────────────────────────────────────────────────────────────────

    public function voirSeuils(Request $requete, string $patientId): JsonResponse
    {
        $seuilsCollection = app(ISeuilAlerteRepository::class)
            ->tousLesSeuils($patientId);

        $seuils = [];
        foreach (TypeParametreVital::cases() as $type) {
            $seuilExistant = $seuilsCollection->firstWhere('type', $type);
            $seuils[$type->value] = [
                'type' => $type->value,
                'type_libelle' => $type->libelle(),
                'unite' => $type->unite(),
                'est_personnalise' => $seuilExistant !== null,
                'seuil' => $seuilExistant ? [
                    'id' => $seuilExistant->id,
                    'min_urgence_primaire' => $seuilExistant->min_urgence_primaire,
                    'min_normal_primaire' => $seuilExistant->min_normal_primaire,
                    'max_normal_primaire' => $seuilExistant->max_normal_primaire,
                    'max_urgence_primaire' => $seuilExistant->max_urgence_primaire,
                    'min_urgence_secondaire' => $seuilExistant->min_urgence_secondaire,
                    'min_normal_secondaire' => $seuilExistant->min_normal_secondaire,
                    'max_normal_secondaire' => $seuilExistant->max_normal_secondaire,
                    'max_urgence_secondaire' => $seuilExistant->max_urgence_secondaire,
                    'notes_medecin' => $seuilExistant->notes_medecin,
                    'configure_le' => $seuilExistant->updated_at?->toDateString(),
                ] : null,
                'valeurs_par_defaut' => $type->plagesNormalesParDefaut(),
            ];
        }

        return response()->json([
            'succes' => true,
            'donnees' => ['seuils' => $seuils],
        ]);
    }

    // ─────────────────────────────────────────────────────────────────────
    // POST /api/medecin/patients/{patientId}/seuils
    // ─────────────────────────────────────────────────────────────────────

    public function ajusterSeuils(RequeteAjusterSeuils $requete, string $patientId): JsonResponse
    {
        $seuil = $this->dashboardService->ajusterSeuils(
            $requete->user(),
            $patientId,
            $requete->validated()
        );

        return response()->json([
            'succes' => true,
            'message' => "Seuils pour {$seuil->type->libelle()} configurés avec succès.",
            'donnees' => ['seuil' => $seuil],
        ]);
    }

    // ─────────────────────────────────────────────────────────────────────
    // DELETE /api/medecin/patients/{patientId}/seuils/{type}
    // ─────────────────────────────────────────────────────────────────────

    public function reinitialiserSeuils(Request $requete, string $patientId, string $type): JsonResponse
    {
        $reinitialise = $this->dashboardService->reinitialiserSeuils(
            $requete->user(),
            $patientId,
            $type
        );

        $typeEnum = TypeParametreVital::from($type);

        return response()->json([
            'succes' => true,
            'message' => "Seuils de {$typeEnum->libelle()} réinitialisés aux valeurs physiologiques par défaut.",
            'reinitialise' => $reinitialise,
        ]);
    }

    // ─────────────────────────────────────────────────────────────────────
    // POST /api/medecin/patients/{patientId}/rapport
    // ─────────────────────────────────────────────────────────────────────

    public function genererRapport(RequeteRapportPatient $requete, string $patientId): JsonResponse
    {
        $valide = $requete->validated();

        $rapport = $this->dashboardService->genererRapportPatient(
            $requete->user(),
            $patientId,
            (int) $valide['mois'],
            (int) $valide['annee']
        );

        return response()->json([
            'succes' => true,
            'donnees' => $rapport,
        ]);
    }

    // ─────────────────────────────────────────────────────────────────────
    // POST /api/medecin/patients/comparer
    // ─────────────────────────────────────────────────────────────────────

    public function comparerPatients(RequeteComparaisonPatients $requete): JsonResponse
    {
        $valide = $requete->validated();

        $comparaison = $this->dashboardService->comparerTendancesPatients(
            $requete->user(),
            $valide['patient_ids'],
            $valide['type']
        );

        return response()->json([
            'succes' => true,
            'donnees' => $comparaison,
        ]);
    }

    // ─────────────────────────────────────────────────────────────────────
    // GET /api/medecin/statistiques
    // ─────────────────────────────────────────────────────────────────────

    public function statistiquesGlobales(Request $requete): JsonResponse
    {
        $stats = $this->dashboardService->obtenirStatistiquesGlobales($requete->user());

        return response()->json([
            'succes' => true,
            'donnees' => [
                'indicateurs' => $stats['indicateurs'],
                'patients_en_urgence' => PatientCardResource::collection(
                    $stats['patients_en_urgence']
                ),
                'nb_patients_en_urgence' => $stats['nb_patients_en_urgence'],
                'date_calcul' => $stats['date_calcul'],
            ],
        ]);
    }

    // ─────────────────────────────────────────────────────────────────────
    // GET /api/medecin/alertes
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Retourne toutes les alertes actives des patients du médecin.
     * Utilisé par l'onglet Alertes du tableau de bord médecin.
     */
    public function alertesActivesMedecin(Request $requete): JsonResponse
    {
        $medecin = $requete->user();

        // Récupérer les IDs des patients du médecin
        $patientIds = $medecin->patients()
            ->where('actif', true)
            ->pluck('utilisateurs.id')
            ->toArray();

        if (empty($patientIds)) {
            return response()->json([
                'succes' => true,
                'donnees' => [],
            ]);
        }

        // Récupérer les alertes actives de ces patients
        $alertes = Alerte::whereIn('patient_id', $patientIds)
            ->whereIn('statut', StatutAlerte::valeursActives())
            ->with(['patient:id,nom,prenom,email', 'parametreVital'])
            ->orderByRaw("
                CASE niveau
                    WHEN 'urgence' THEN 1
                    WHEN 'avertissement' THEN 2
                    ELSE 3
                END
            ")
            ->orderBy('created_at', 'desc')
            ->get();

        return response()->json([
            'succes' => true,
            'donnees' => AlerteResource::collection($alertes),
        ]);
    }

    // ─────────────────────────────────────────────────────────────────────
    // GESTION DES DEMANDES D'AFFECTATION
    // ─────────────────────────────────────────────────────────────────────

    /**
     * POST /api/medecin/demande-affectation
     * Un patient demande à être suivi par un médecin.
     */
    public function demanderAffectation(Request $requete): JsonResponse
    {
        $valide = $requete->validate([
            'medecin_id' => 'required|uuid|exists:utilisateurs,id',
        ]);

        $patient = $requete->user();
        $medecin = Utilisateur::find($valide['medecin_id']);

        if (! $medecin || ! $medecin->aLaRole(RoleUtilisateur::MEDECIN)) {
            return response()->json([
                'succes' => false,
                'message' => 'Le médecin sélectionné n\'existe pas ou n\'est pas valide.',
            ], 422);
        }

        // Vérifier si une demande existe déjà
        $existant = DemandeAffectation::where('patient_id', $patient->id)
            ->where('medecin_id', $medecin->id)
            ->where('statut', 'en_attente')
            ->exists();

        if ($existant) {
            return response()->json([
                'succes' => false,
                'message' => 'Une demande d\'affectation est déjà en attente pour ce médecin.',
            ], 409);
        }

        // Vérifier si le patient est déjà suivi par ce médecin
        $dejaSuivi = DB::table('patient_medecin')
            ->where('patient_id', $patient->id)
            ->where('medecin_id', $medecin->id)
            ->where('actif', true)
            ->exists();

        if ($dejaSuivi) {
            return response()->json([
                'succes' => false,
                'message' => 'Vous êtes déjà suivi par ce médecin.',
            ], 409);
        }

        // Créer la demande dans la table demandes_affectation
        $demande = DemandeAffectation::create([
            'patient_id' => $patient->id,
            'medecin_id' => $medecin->id,
            'statut' => 'en_attente',
            'message_patient' => $requete->input('message_patient'),
            'created_at' => now(),
        ]);

        // Créer un lien inactif dans patient_medecin
        DB::table('patient_medecin')->updateOrInsert(
            ['patient_id' => $patient->id, 'medecin_id' => $medecin->id],
            ['actif' => false, 'date_affectation' => now(), 'updated_at' => now()]
        );

        // ── ENVOI DE NOTIFICATION AU MÉDECIN ──────────────────────────────
        try {
            // 1. Notification in-app (historique)
            $this->notificationService->enregistrerHistorique(
                $medecin->id,
                '📩 Nouvelle demande d\'affectation',
                "Le patient {$patient->nom_complet} souhaite être suivi par vous.",
                CanalNotification::IN_APP,
                null,
                true
            );

            // 2. Push notification via FCM
            if ($medecin->fcm_token) {
                $this->notificationService->envoyerPushFcm(
                    $medecin->fcm_token,
                    '📩 Nouvelle demande d\'affectation',
                    "{$patient->nom_complet} souhaite être suivi par vous.",
                    [
                        'type' => 'demande_affectation',
                        'patient_id' => $patient->id,
                        'medecin_id' => $medecin->id,
                        'demande_id' => $demande->id,
                    ]
                );
            }
        } catch (\Throwable $e) {
            Log::error('[DashboardMedecinController] '.__FUNCTION__, ['exception' => $e::class]);
        }

        return response()->json([
            'succes' => true,
            'message' => 'Demande d\'affectation envoyée avec succès au médecin.',
            'donnees' => [
                'demande_id' => $demande->id,
                'statut' => 'en_attente',
            ],
        ]);
    }

    /**
     * GET /api/medecin/demandes-affectation
     * Retourne les demandes en attente d'un médecin.
     */
    public function demandesAffectation(Request $requete): JsonResponse
    {
        $medecin = $requete->user();

        $demandes = DemandeAffectation::where('medecin_id', $medecin->id)
            ->where('statut', 'en_attente')
            ->with('patient:id,nom,prenom,email,telephone,photo_profil')
            ->orderBy('created_at', 'desc')
            ->get();

        $donnees = $demandes->map(fn ($d) => [
            'id' => $d->id,
            'patient_id' => $d->patient_id,
            'patient' => [
                'id' => $d->patient->id,
                'nom' => $d->patient->nom,
                'prenom' => $d->patient->prenom,
                'email' => $d->patient->email,
                'telephone' => $d->patient->telephone,
                'photo_profil' => $d->patient->photo_profil,
            ],
            'message_patient' => $d->message_patient,
            'statut' => $d->statut,
            'created_at' => $d->created_at?->toIso8601String(),
        ]);

        return response()->json([
            'succes' => true,
            'donnees' => $donnees,
            'meta' => ['total' => $demandes->count()],
        ]);
    }

    /**
     * PATCH /api/medecin/demandes-affectation/{demandeId}/accepter
     * Accepte une demande d'affectation.
     */
    public function accepterDemande(Request $requete, string $demandeId): JsonResponse
    {
        $medecin = $requete->user();

        $demande = DemandeAffectation::where('id', $demandeId)
            ->where('medecin_id', $medecin->id)
            ->where('statut', 'en_attente')
            ->first();

        if (! $demande) {
            return response()->json([
                'succes' => false,
                'message' => 'Demande introuvable ou déjà traitée.',
            ], 404);
        }

        // Mettre à jour le statut de la demande
        $demande->update([
            'statut' => 'acceptee',
            'reponse_medecin' => $requete->input('reponse_medecin'),
            'repondu_a' => now(),
        ]);

        // Activer le lien dans patient_medecin
        DB::table('patient_medecin')
            ->updateOrInsert(
                ['patient_id' => $demande->patient_id, 'medecin_id' => $medecin->id],
                ['actif' => true, 'date_affectation' => now(), 'updated_at' => now()]
            );

        // Notifier le patient
        $patient = $demande->patient;
        try {
            $this->notificationService->enregistrerHistorique(
                $demande->patient_id,
                '✅ Demande acceptée',
                "Dr. {$medecin->nom_complet} a accepté de vous suivre.",
                CanalNotification::IN_APP,
                null,
                true
            );

            if ($patient && $patient->fcm_token) {
                $this->notificationService->envoyerPushFcm(
                    $patient->fcm_token,
                    '✅ Demande acceptée',
                    "Dr. {$medecin->nom_complet} a accepté de vous suivre.",
                    ['type' => 'demande_acceptee', 'medecin_id' => $medecin->id]
                );
            }
        } catch (\Throwable $e) {
            Log::warning('[DashboardMedecinController] '.__FUNCTION__, ['exception' => $e::class]);
        }

        return response()->json([
            'succes' => true,
            'message' => "Demande de {$patient?->nom_complet} acceptée. Le patient est maintenant sous votre suivi.",
        ]);
    }

    /**
     * PATCH /api/medecin/demandes-affectation/{demandeId}/refuser
     * Refuse une demande d'affectation.
     */
    public function refuserDemande(Request $requete, string $demandeId): JsonResponse
    {
        $medecin = $requete->user();

        $demande = DemandeAffectation::where('id', $demandeId)
            ->where('medecin_id', $medecin->id)
            ->where('statut', 'en_attente')
            ->first();

        if (! $demande) {
            return response()->json([
                'succes' => false,
                'message' => 'Demande introuvable ou déjà traitée.',
            ], 404);
        }

        $demande->update([
            'statut' => 'refusee',
            'reponse_medecin' => $requete->input('reponse_medecin'),
            'repondu_a' => now(),
        ]);

        // Supprimer le lien inactif de patient_medecin
        DB::table('patient_medecin')
            ->where('patient_id', $demande->patient_id)
            ->where('medecin_id', $medecin->id)
            ->where('actif', false)
            ->delete();

        $patient = $demande->patient;
        try {
            $this->notificationService->enregistrerHistorique(
                $demande->patient_id,
                '❌ Demande refusée',
                "Dr. {$medecin->nom_complet} ne peut pas vous prendre en charge pour l'instant.",
                CanalNotification::IN_APP,
                null,
                true
            );
        } catch (\Throwable $e) {
            Log::warning('[DashboardMedecinController] '.__FUNCTION__, ['exception' => $e::class]);
        }

        return response()->json([
            'succes' => true,
            'message' => "Demande de {$patient?->nom_complet} refusée.",
        ]);
    }
}
