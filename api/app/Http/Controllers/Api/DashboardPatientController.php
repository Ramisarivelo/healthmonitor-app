<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Services\AlerteService;
use App\Services\DashboardService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

/**
 * ============================================================
 * DashboardPatientController — Module G : Dashboard Patient
 * ============================================================
 *
 * CORRECTIONS APPORTÉES :
 *   - FIX-DASH-BE-01 : Ajout de patient_nom dans la réponse index()
 *   - FIX-DASH-BE-02 : Ajout de medecin_traitant (si affecté) dans la réponse
 *   - FIX-DASH-BE-03 : Ajout de profil_resume dans la réponse (groupe sanguin, etc.)
 *
 * Routes (préfixe /api/dashboard) :
 *   GET /dashboard              → index()
 *   GET /dashboard/etat-actuel  → etatActuel()
 *   GET /dashboard/historique   → historique()
 *   GET /dashboard/statistiques → statistiques()
 *   GET /dashboard/alertes      → alertes()
 * ============================================================
 */
class DashboardPatientController extends Controller
{
    public function __construct(
        private readonly DashboardService $dashboardService,
        private readonly AlerteService $alerteService,
    ) {}

    // ─────────────────────────────────────────────────────────────────────
    // GET /api/dashboard
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Tableau de bord complet du patient.
     *
     * Réponse enrichie :
     *   - patient_nom       : nom complet du patient connecté
     *   - medecin_traitant  : données du médecin affecté (null si aucun)
     *   - profil_resume     : résumé du profil médical (groupe_sanguin, etc.)
     *   - etat_actuel       : dernières mesures par type
     *   - alertes_actives   : alertes non résolues
     *   - resume_alertes_7j : compteurs sur 7 jours
     *   - score_sante       : { score, interpretation, couleur }
     *   - nb_alertes_non_lues
     */
    public function index(Request $requete): JsonResponse
    {
        $patient = $requete->user();

        // Charger les relations nécessaires pour le dashboard
        $patient->loadMissing(['profilMedical.medecinTraitant']);

        // Données dashboard (mesures, alertes, score)
        $dashboard = $this->dashboardService->obtenirDashboard($patient->id, $patient);

        // ── FIX-DASH-BE-01 : patient_nom ──────────────────────────────────────
        $dashboard['patient_nom'] = trim($patient->prenom.' '.$patient->nom);

        // ── FIX-DASH-BE-02 : medecin_traitant ────────────────────────────────
        // On cherche d'abord dans la relation du profilMedical (médecin traitant déclaré),
        // puis dans les affectations actives (médecin du système).
        $medecinTraitant = null;

        $profilMedical = $patient->profilMedical ?? null;

        if ($profilMedical && $profilMedical->medecinTraitant) {
            // Cas 1 : médecin traitant lié via profil_medical.medecin_traitant_id (utilisateur du système)
            $medecin = $profilMedical->medecinTraitant;
            $medecinTraitant = [
                'id' => $medecin->id,
                'nom' => $medecin->nom,
                'prenom' => $medecin->prenom,
                'nom_complet' => trim($medecin->prenom.' '.$medecin->nom),
                'email' => $medecin->email,
                'telephone' => $medecin->telephone ?? null,
                'specialite' => $medecin->specialite ?? null,
                'source' => 'systeme', // médecin inscrit dans l'app
            ];
        } elseif ($profilMedical && ! empty($profilMedical->medecin_traitant_nom)) {
            // Cas 2 : médecin traitant externe (nom seulement, sans compte dans le système)
            $medecinTraitant = [
                'id' => null,
                'nom' => $profilMedical->medecin_traitant_nom,
                'prenom' => '',
                'nom_complet' => $profilMedical->medecin_traitant_nom,
                'email' => null,
                'telephone' => null,
                'specialite' => null,
                'source' => 'externe', // médecin non inscrit dans l'app
            ];
        } else {
            // Cas 3 : médecin affecté via la table patient_medecin (affectations actives)
            $medecinActif = $patient->medecins()->wherePivot('actif', true)->first();
            if ($medecinActif) {
                $medecinTraitant = [
                    'id' => $medecinActif->id,
                    'nom' => $medecinActif->nom,
                    'prenom' => $medecinActif->prenom,
                    'nom_complet' => trim($medecinActif->prenom.' '.$medecinActif->nom),
                    'email' => $medecinActif->email,
                    'telephone' => $medecinActif->telephone ?? null,
                    'specialite' => $medecinActif->specialite ?? null,
                    'source' => 'systeme',
                ];
            }
        }

        if ($profilMedical) {
            // ── FIX-DASH-BE-03 : profil_resume ───────────────────────────────
            $dashboard['profil_resume'] = [
                'groupe_sanguin' => $profilMedical->groupe_sanguin?->value ?? null,
                'date_naissance' => $profilMedical->date_naissance?->format('Y-m-d') ?? null,
                'sexe' => $profilMedical->sexe_biologique?->value ?? null,
                'profil_complet' => (bool) $profilMedical->profil_complet,
            ];
        } else {
            $dashboard['profil_resume'] = null;
        }

        $dashboard['medecin_traitant'] = $medecinTraitant;

        return response()->json([
            'succes' => true,
            'donnees' => $dashboard,
        ]);
    }

    // ─────────────────────────────────────────────────────────────────────
    // GET /api/dashboard/etat-actuel
    // ─────────────────────────────────────────────────────────────────────

    public function etatActuel(Request $requete): JsonResponse
    {
        $patient = $requete->user();

        $etat = $this->dashboardService->etatActuel($patient->id);

        return response()->json([
            'succes' => true,
            'donnees' => $etat,
        ]);
    }

    // ─────────────────────────────────────────────────────────────────────
    // GET /api/dashboard/historique
    // ─────────────────────────────────────────────────────────────────────

    public function historique(Request $requete): JsonResponse
    {
        $patient = $requete->user();

        $historique = $this->dashboardService->obtenirHistorique(
            $patient->id,
            $patient,
            (int) $requete->query('par_page', 20),
            $requete->only(['type', 'date_debut', 'date_fin', 'niveau_alerte']),
        );

        return response()->json([
            'succes' => true,
            'donnees' => $historique->items(),
            'meta' => [
                'page_courante' => $historique->currentPage(),
                'total' => $historique->total(),
                'par_page' => $historique->perPage(),
                'derniere_page' => $historique->lastPage(),
            ],
        ]);
    }

    // ─────────────────────────────────────────────────────────────────────
    // GET /api/dashboard/statistiques
    // ─────────────────────────────────────────────────────────────────────

    public function statistiques(Request $requete): JsonResponse
    {
        $patient = $requete->user();

        $statistiques = $this->dashboardService->statistiques(
            $patient->id,
            $patient,
            (int) $requete->query('jours', 7),
        );

        return response()->json([
            'succes' => true,
            'donnees' => $statistiques,
        ]);
    }

    // ─────────────────────────────────────────────────────────────────────
    // GET /api/dashboard/alertes
    // ─────────────────────────────────────────────────────────────────────

    public function alertes(Request $requete): JsonResponse
    {
        $patient = $requete->user();
        $statut = $requete->query('statut');
        $alertes = $this->alerteService->obtenirAlertes($patient->id, $statut);

        return response()->json([
            'succes' => true,
            'donnees' => $alertes,
        ]);
    }

    // ─────────────────────────────────────────────────────────────────────
    // GESTION DES DEMANDES FAMILLE
    // ─────────────────────────────────────────────────────────────────────

    public function demandesFamille(Request $requete): JsonResponse
    {
        $patient = $requete->user();

        $demandes = DB::table('patient_famille')
            ->join('utilisateurs', 'patient_famille.famille_id', '=', 'utilisateurs.id')
            ->where('patient_famille.patient_id', $patient->id)
            ->where('patient_famille.actif', false)
            ->select(
                'utilisateurs.id as famille_id',
                'utilisateurs.nom',
                'utilisateurs.prenom',
                'utilisateurs.email',
                'patient_famille.lien_parente',
                'patient_famille.created_at'
            )
            ->get();

        return response()->json([
            'succes' => true,
            'donnees' => $demandes,
        ]);
    }

    public function accepterFamille(Request $requete, string $familleId): JsonResponse
    {
        $patient = $requete->user();

        $updated = DB::table('patient_famille')
            ->where('patient_id', $patient->id)
            ->where('famille_id', $familleId)
            ->update(['actif' => true, 'updated_at' => now()]);

        if (! $updated) {
            return response()->json([
                'succes' => false,
                'message' => 'Demande introuvable.',
            ], 404);
        }

        return response()->json([
            'succes' => true,
            'message' => 'Demande acceptée.',
        ]);
    }

    public function refuserFamille(Request $requete, string $familleId): JsonResponse
    {
        $patient = $requete->user();

        $deleted = DB::table('patient_famille')
            ->where('patient_id', $patient->id)
            ->where('famille_id', $familleId)
            ->where('actif', false)
            ->delete();

        if (! $deleted) {
            return response()->json([
                'succes' => false,
                'message' => 'Demande introuvable.',
            ], 404);
        }

        return response()->json([
            'succes' => true,
            'message' => 'Demande refusée.',
        ]);
    }
}
