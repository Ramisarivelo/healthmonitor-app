<?php

// ============================================================
// CHEMIN : api/app/Http/Controllers/Api/AffectationController.php
// ============================================================

namespace App\Http\Controllers\Api;

use App\Enums\CanalNotification;
use App\Enums\RoleUtilisateur;
use App\Http\Controllers\Controller;
use App\Models\DemandeAffectation;
use App\Models\Utilisateur;
use App\Services\NotificationService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Str;

class AffectationController extends Controller
{
    public function __construct(
        private readonly NotificationService $notificationService
    ) {}

    // ─────────────────────────────────────────────────────────────────
    // POST /api/affectations/demander
    // Body : { medecin_id: "uuid" }
    // ─────────────────────────────────────────────────────────────────

    public function demander(Request $request): JsonResponse
    {
        $valide = $request->validate([
            'medecin_id' => ['required', 'uuid', 'exists:utilisateurs,id'],
        ]);

        $patient = $request->user();
        $medecinId = $valide['medecin_id'];

        // Vérifier que le destinataire est bien un médecin
        $medecin = Utilisateur::find($medecinId);
        if (! $medecin || $medecin->role !== RoleUtilisateur::MEDECIN->value) {
            return response()->json([
                'succes' => false,
                'message' => 'Le médecin sélectionné n\'existe pas ou n\'est pas valide.',
            ], 422);
        }

        // Vérifier doublon dans demandes_affectation
        $existe = DemandeAffectation::where('patient_id', $patient->id)
            ->where('medecin_id', $medecinId)
            ->whereIn('statut', ['en_attente', 'acceptee'])
            ->exists();

        if ($existe) {
            return response()->json([
                'succes' => false,
                'message' => 'Une demande d\'affectation est déjà en cours pour ce médecin.',
            ], 409);
        }

        // Créer la demande dans demandes_affectation
        $demande = DemandeAffectation::create([
            'id' => Str::uuid(),
            'patient_id' => $patient->id,
            'medecin_id' => $medecinId,
            'statut' => 'en_attente',
            'message_patient' => $request->input('message_patient'),
        ]);

        // Also insert in patient_medecin (actif=false) for compatibility
        DB::table('patient_medecin')->insertOrIgnore([
            'patient_id' => $patient->id,
            'medecin_id' => $medecinId,
            'actif' => false,
            'date_affectation' => now(),
            'created_at' => now(),
            'updated_at' => now(),
        ]);

        // ── Notifier le médecin ──────────────────────────────────────
        try {
            // Notification in_app
            $this->notificationService->enregistrerHistorique(
                $medecinId,
                '📩 Nouvelle demande d\'affectation',
                "Le patient {$patient->nom_complet} souhaite être suivi par vous.",
                CanalNotification::IN_APP,
                null,
                true
            );

            // Push FCM si token disponible
            if ($medecin->fcm_token) {
                $this->notificationService->envoyerPushFcm(
                    $medecin->fcm_token,
                    '📩 Demande d\'affectation',
                    "{$patient->nom_complet} souhaite être suivi par vous.",
                    [
                        'type' => 'demande_affectation',
                        'patient_id' => $patient->id,
                        'demande_id' => (string) $demande->id,
                    ]
                );
            }
        } catch (\Throwable $e) {
            Log::warning('[AffectationController] '.__FUNCTION__, ['exception' => $e::class]);
        }

        return response()->json([
            'succes' => true,
            'message' => 'Demande d\'affectation envoyée avec succès.',
            'donnees' => [
                'demande_id' => $demande->id,
                'statut' => 'en_attente',
            ],
        ], 201);
    }

    // ─────────────────────────────────────────────────────────────────
    // DELETE /api/affectations/{medecinId}/annuler
    // ─────────────────────────────────────────────────────────────────

    public function annuler(Request $request, string $medecinId): JsonResponse
    {
        $patient = $request->user();

        $deleted = DemandeAffectation::where('patient_id', $patient->id)
            ->where('medecin_id', $medecinId)
            ->where('statut', 'en_attente')
            ->delete();

        if (! $deleted) {
            return response()->json([
                'succes' => false,
                'message' => 'Aucune demande en attente trouvée pour ce médecin.',
            ], 404);
        }

        // Nettoyer patient_medecin si actif=false
        DB::table('patient_medecin')
            ->where('patient_id', $patient->id)
            ->where('medecin_id', $medecinId)
            ->where('actif', false)
            ->delete();

        return response()->json([
            'succes' => true,
            'message' => 'Demande d\'affectation annulée.',
        ]);
    }

    // ─────────────────────────────────────────────────────────────────
    // GET /api/affectations/mon-medecin
    // Retourne le médecin actif ou la demande en attente du patient.
    // ─────────────────────────────────────────────────────────────────

    public function monMedecin(Request $request): JsonResponse
    {
        $patient = $request->user();

        // Chercher d'abord une relation active
        $medecinActif = DB::table('patient_medecin')
            ->where('patient_id', $patient->id)
            ->where('actif', true)
            ->join('utilisateurs', 'utilisateurs.id', '=', 'patient_medecin.medecin_id')
            ->select(
                'utilisateurs.id',
                'utilisateurs.nom',
                'utilisateurs.prenom',
                'utilisateurs.email',
                'utilisateurs.telephone',
                'patient_medecin.date_affectation',
                DB::raw("'acceptee' as statut")
            )
            ->first();

        if ($medecinActif) {
            return response()->json([
                'succes' => true,
                'donnees' => [
                    'medecin' => [
                        'id' => $medecinActif->id,
                        'nom' => $medecinActif->nom,
                        'prenom' => $medecinActif->prenom,
                        'email' => $medecinActif->email,
                        'telephone' => $medecinActif->telephone,
                    ],
                    'statut' => 'acceptee',
                    'date_affectation' => $medecinActif->date_affectation,
                ],
            ]);
        }

        // Sinon chercher une demande en attente
        $demande = DemandeAffectation::where('patient_id', $patient->id)
            ->where('statut', 'en_attente')
            ->with('medecin:id,nom,prenom,email,telephone')
            ->latest()
            ->first();

        if (! $demande) {
            return response()->json([
                'succes' => true,
                'donnees' => null,
                'message' => 'Aucun médecin affecté.',
            ]);
        }

        return response()->json([
            'succes' => true,
            'donnees' => [
                'medecin' => $demande->medecin,
                'statut' => 'en_attente',
                'date_affectation' => $demande->created_at,
            ],
        ]);
    }

    // ─────────────────────────────────────────────────────────────────
    // GET /api/affectations/{medecinId}/statut
    // ─────────────────────────────────────────────────────────────────

    public function statut(Request $request, string $medecinId): JsonResponse
    {
        $patient = $request->user();

        // Relation active ?
        $actif = DB::table('patient_medecin')
            ->where('patient_id', $patient->id)
            ->where('medecin_id', $medecinId)
            ->where('actif', true)
            ->exists();

        if ($actif) {
            return response()->json([
                'succes' => true,
                'donnees' => ['statut' => 'acceptee'],
            ]);
        }

        // Demande en attente ?
        $demande = DemandeAffectation::where('patient_id', $patient->id)
            ->where('medecin_id', $medecinId)
            ->orderBy('created_at', 'desc')
            ->first();

        $statut = $demande ? $demande->statut : 'aucune';

        return response()->json([
            'succes' => true,
            'donnees' => ['statut' => $statut],
        ]);
    }
}
