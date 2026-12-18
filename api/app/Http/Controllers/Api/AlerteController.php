<?php

namespace App\Http\Controllers\Api;

use App\Enums\RoleUtilisateur;
use App\Http\Controllers\Controller;
use App\Http\Requests\Alertes\RequeteAcquitterAlerte;
use App\Http\Requests\Alertes\RequeteFauxPositif;
use App\Http\Requests\Alertes\RequeteResoudreAlerte;
use App\Http\Resources\AlerteResource;
use App\Services\AlerteService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/**
 * ============================================================
 * AlerteController — Module E : Alertes Intelligentes
 * ============================================================
 *
 * Contrôleur REST pour la gestion du cycle de vie des alertes.
 * Thin controller : toute la logique est dans AlerteService.
 *
 * Routes (préfixe /api/alertes) :
 *   GET    /alertes                  → index()       Liste alertes actives du patient
 *   GET    /alertes/historique       → historique()  Historique paginé
 *   GET    /alertes/compteurs        → compteurs()   Comptage (badges Flutter)
 *   GET    /alertes/{id}             → afficher()    Détail d'une alerte
 *   POST   /alertes/{id}/acquitter   → acquitter()   Accusé de réception
 *   POST   /alertes/{id}/resoudre    → resoudre()    Clôture d'alerte
 *   POST   /alertes/{id}/faux-positif → fauxPositif() Signalement faux positif
 *   POST   /alertes/{id}/je-vais-bien → jeVaisBien()  ✅ NOUVEAU : "Je vais bien"
 * ============================================================
 */
class AlerteController extends Controller
{
    public function __construct(
        private readonly AlerteService $alerteService
    ) {}

    // ─────────────────────────────────────────────────────────────────────
    // GET /api/alertes
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Retourne les alertes actives du patient connecté.
     * Triées par criticité décroissante (URGENCE en premier).
     *
     * Query params :
     *   ?patient_id=uuid  (admin/médecin peuvent voir les alertes d'un patient)
     */
    public function index(Request $requete): JsonResponse
    {
        $patientId = $this->resolvePatientId($requete);

        $alertes = $this->alerteService->alertesActives($patientId);

        return response()->json([
            'succes' => true,
            'donnees' => AlerteResource::collection($alertes),
        ]);
    }

    // ─────────────────────────────────────────────────────────────────────
    // GET /api/alertes/historique
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Historique paginé des alertes d'un patient.
     *
     * Query params :
     *   ?niveau=urgence&statut=resolue&date_debut=2025-01-01&date_fin=2025-01-31&par_page=15
     */
    public function historique(Request $requete): JsonResponse
    {
        $patientId = $this->resolvePatientId($requete);

        $filtres = $requete->only(['niveau', 'statut', 'date_debut', 'date_fin']);
        $parPage = (int) $requete->get('par_page', 15);

        $alertes = $this->alerteService->historique($patientId, $filtres, $parPage);

        return response()->json([
            'succes' => true,
            'donnees' => AlerteResource::collection($alertes),
            'meta' => [
                'page_courante' => $alertes->currentPage(),
                'total' => $alertes->total(),
                'par_page' => $alertes->perPage(),
                'derniere_page' => $alertes->lastPage(),
            ],
        ]);
    }

    // ─────────────────────────────────────────────────────────────────────
    // GET /api/alertes/compteurs
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Comptage des alertes actives par niveau.
     * Utilisé pour les badges de notification dans Flutter.
     *
     * Response : { urgence: 2, avertissement: 5, total: 7 }
     */
    public function compteurs(Request $requete): JsonResponse
    {
        $patientId = $this->resolvePatientId($requete);

        $compteurs = $this->alerteService->compterAlertesActives($patientId);

        return response()->json([
            'succes' => true,
            'donnees' => $compteurs,
        ]);
    }

    // ─────────────────────────────────────────────────────────────────────
    // GET /api/alertes/{id}
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Détail complet d'une alerte.
     */
    public function afficher(Request $requete, string $id): JsonResponse
    {
        $alerte = $this->alerteService->trouverParId($id, $requete->user());

        return response()->json([
            'succes' => true,
            'donnees' => new AlerteResource($alerte),
        ]);
    }

    // ─────────────────────────────────────────────────────────────────────
    // POST /api/alertes/{id}/acquitter
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Accuse réception d'une alerte.
     * Transition : ENVOYEE → ACQUITTEE
     */
    public function acquitter(RequeteAcquitterAlerte $requete, string $id): JsonResponse
    {
        $alerte = $this->alerteService->acquitter($id, $requete->user());

        return response()->json([
            'succes' => true,
            'message' => 'Alerte acquittée avec succès.',
            'donnees' => new AlerteResource($alerte),
        ]);
    }

    // ─────────────────────────────────────────────────────────────────────
    // POST /api/alertes/{id}/resoudre
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Clôture une alerte.
     * Transition : ENVOYEE | ACQUITTEE → RESOLUE
     * Body (optionnel) : { note: "Mesure confirmée par le médecin." }
     */
    public function resoudre(RequeteResoudreAlerte $requete, string $id): JsonResponse
    {
        $note = $requete->validated()['note'] ?? null;
        $alerte = $this->alerteService->resoudre($id, $requete->user(), $note);

        return response()->json([
            'succes' => true,
            'message' => 'Alerte clôturée avec succès.',
            'donnees' => new AlerteResource($alerte),
        ]);
    }

    // ─────────────────────────────────────────────────────────────────────
    // POST /api/alertes/{id}/faux-positif
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Signale une alerte comme faux positif.
     * Transition : ENVOYEE | ACQUITTEE → FAUX_POSITIF
     * Body (optionnel) : { raison: "Capteur défaillant lors de la mesure." }
     */
    public function fauxPositif(RequeteFauxPositif $requete, string $id): JsonResponse
    {
        $raison = $requete->validated()['raison'] ?? null;
        $alerte = $this->alerteService->signalerFauxPositif($id, $requete->user(), $raison);

        return response()->json([
            'succes' => true,
            'message' => 'Alerte signalée comme faux positif.',
            'donnees' => new AlerteResource($alerte),
        ]);
    }

    // ─────────────────────────────────────────────────────────────────────
    // ✅ NOUVEAU : POST /api/alertes/{id}/je-vais-bien
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Action patient : "Je vais bien" = acquitter son alerte.
     * C'est exactement un acquittement avec un message prédéfini.
     * Transition : ENVOYEE | GENEREE → ACQUITTEE
     *
     * Cette route est un alias friendly pour les patients qui ne
     * comprennent pas le terme "acquitter". L'expérience utilisateur
     * est améliorée avec un message rassurant.
     *
     * @param  string  $id  UUID de l'alerte
     */
    public function jeVaisBien(Request $requete, string $id): JsonResponse
    {
        // Utilise la même logique que acquitter()
        $alerte = $this->alerteService->acquitter($id, $requete->user());

        return response()->json([
            'succes' => true,
            'message' => '✅ Votre réponse a bien été enregistrée. Restez vigilant(e) !',
            'donnees' => new AlerteResource($alerte),
        ]);
    }

    // ─────────────────────────────────────────────────────────────────────
    // MÉTHODES PRIVÉES
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Résout le patient_id en fonction du rôle de l'utilisateur connecté.
     *
     * - Patient : toujours son propre ID (sécurité RBAC)
     * - Médecin/Admin : peut passer ?patient_id=uuid en query param
     */
    private function resolvePatientId(Request $requete): string
    {
        $user = $requete->user();

        if ($user->aLaRole(RoleUtilisateur::PATIENT)) {
            return $user->id;
        }

        // Médecin ou admin : patient_id en paramètre
        return $requete->get('patient_id', $user->id);
    }
}
