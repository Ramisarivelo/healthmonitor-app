<?php

namespace App\Http\Controllers\Api;

use App\Enums\RoleUtilisateur;
use App\Http\Controllers\Controller;
use App\Http\Requests\Utilisateurs\RequeteAffectationFamille;
use App\Http\Requests\Utilisateurs\RequeteAffectationMedecin;
use App\Http\Requests\Utilisateurs\RequeteCreerUtilisateur;
use App\Http\Requests\Utilisateurs\RequeteMettreAJourUtilisateur;
use App\Models\DemandeAffectation;
use App\Models\JournalAudit;
use App\Models\Utilisateur;
use App\Services\UtilisateurService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;

/**
 * UtilisateurController — Gestion CRUD de tous les types d'utilisateurs.
 *
 * Middlewares appliqués par les routes :
 * - auth:sanctum      → vérifie le token Bearer
 * - verifier_statut   → vérifie que le compte est encore actif
 * - role:admin        → vérifie le rôle pour les actions admin
 *
 * CORRECTIF : Ajout de la méthode uploadPhoto pour gérer l'upload
 * de photo de profil (route POST /api/utilisateurs/{id}/photo-profil)
 *
 * AJOUTS : Gestion des demandes d'affectation patient → médecin
 * via la table demandes_affectation.
 */
class UtilisateurController extends Controller
{
    public function __construct(
        private readonly UtilisateurService $utilisateurService
    ) {}

    // ─────────────────────────────────────────────────────────────────────
    // GET /api/utilisateurs
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Liste paginée de tous les utilisateurs avec filtres.
     */
    public function index(Request $requete): JsonResponse
    {
        $filtres = $requete->only(['role', 'statut', 'recherche']);
        $parPage = (int) $requete->get('par_page', 15);

        $utilisateurs = $this->utilisateurService->listerTous($parPage, $filtres);

        return response()->json([
            'succes' => true,
            'donnees' => $utilisateurs,
        ]);
    }

    // ─────────────────────────────────────────────────────────────────────
    // POST /api/utilisateurs
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Crée un nouvel utilisateur (admin seulement).
     */
    public function creer(RequeteCreerUtilisateur $requete): JsonResponse
    {
        $valide = $requete->validated();
        $role = RoleUtilisateur::from($valide['role']);

        $utilisateur = $this->utilisateurService->creerUtilisateur($valide, $role);

        return response()->json([
            'succes' => true,
            'message' => "Utilisateur ({$role->libelle()}) créé avec succès.",
            'donnees' => ['utilisateur' => $utilisateur],
        ], 201);
    }

    // ─────────────────────────────────────────────────────────────────────
    // GET /api/utilisateurs/{id}
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Affiche les détails d'un utilisateur spécifique.
     */
    public function afficher(string $id): JsonResponse
    {
        $utilisateur = $this->utilisateurService->trouverParId($id);

        return response()->json([
            'succes' => true,
            'donnees' => ['utilisateur' => $utilisateur],
        ]);
    }

    // ─────────────────────────────────────────────────────────────────────
    // PATCH /api/utilisateurs/{id}
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Met à jour les informations d'un utilisateur.
     */
    public function mettreAJour(RequeteMettreAJourUtilisateur $requete, string $id): JsonResponse
    {
        $utilisateur = $this->utilisateurService->mettreAJour($id, $requete->validated());

        return response()->json([
            'succes' => true,
            'message' => 'Informations mises à jour avec succès.',
            'donnees' => ['utilisateur' => $utilisateur],
        ]);
    }

    // ─────────────────────────────────────────────────────────────────────
    // DELETE /api/utilisateurs/{id}
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Supprime un utilisateur (soft delete).
     */
    public function supprimer(string $id, Request $requete): JsonResponse
    {
        $this->utilisateurService->supprimer($id, $requete->user());

        return response()->json([
            'succes' => true,
            'message' => 'Utilisateur supprimé avec succès.',
        ]);
    }

    // ─────────────────────────────────────────────────────────────────────
    // GET /api/utilisateurs/patients
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Liste tous les patients.
     */
    public function patients(): JsonResponse
    {
        return response()->json([
            'succes' => true,
            'donnees' => ['patients' => $this->utilisateurService->listerPatients()],
        ]);
    }

    // ─────────────────────────────────────────────────────────────────────
    // GET /api/utilisateurs/medecins
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Liste tous les médecins.
     */
    public function medecins(): JsonResponse
    {
        return response()->json([
            'succes' => true,
            'donnees' => ['medecins' => $this->utilisateurService->listerMedecins()],
        ]);
    }

    // ─────────────────────────────────────────────────────────────────────
    // GET /api/utilisateurs/famille
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Liste tous les membres de la famille.
     */
    public function famille(): JsonResponse
    {
        return response()->json([
            'succes' => true,
            'donnees' => ['famille' => $this->utilisateurService->listerFamille()],
        ]);
    }

    // ─────────────────────────────────────────────────────────────────────
    // POST /api/utilisateurs/{id}/activer
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Active le compte d'un utilisateur.
     */
    public function activer(string $id): JsonResponse
    {
        $utilisateur = $this->utilisateurService->activerCompte($id);

        return response()->json([
            'succes' => true,
            'message' => "Le compte de {$utilisateur->nom_complet} a été activé.",
            'donnees' => ['utilisateur' => $utilisateur],
        ]);
    }

    // ─────────────────────────────────────────────────────────────────────
    // POST /api/utilisateurs/{id}/desactiver
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Désactive le compte d'un utilisateur.
     */
    public function desactiver(string $id, Request $requete): JsonResponse
    {
        $utilisateur = $this->utilisateurService->desactiverCompte($id, $requete->user());

        return response()->json([
            'succes' => true,
            'message' => "Le compte de {$utilisateur->nom_complet} a été désactivé.",
            'donnees' => ['utilisateur' => $utilisateur],
        ]);
    }

    // ─────────────────────────────────────────────────────────────────────
    // POST /api/utilisateurs/{patientId}/affecter-medecin
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Affecte un médecin à un patient.
     */
    public function affecterMedecin(RequeteAffectationMedecin $requete, string $patientId): JsonResponse
    {
        $this->utilisateurService->affecterPatientAMedecin(
            $patientId,
            $requete->validated()['medecin_id']
        );

        return response()->json([
            'succes' => true,
            'message' => 'Médecin affecté au patient avec succès.',
        ]);
    }

    // ─────────────────────────────────────────────────────────────────────
    // DELETE /api/utilisateurs/{patientId}/retirer-medecin/{medecinId}
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Retire l'affectation d'un médecin à un patient.
     */
    public function retirerMedecin(string $patientId, string $medecinId): JsonResponse
    {
        $this->utilisateurService->retirerAffectationMedecin($patientId, $medecinId);

        return response()->json([
            'succes' => true,
            'message' => 'Affectation médecin retirée avec succès.',
        ]);
    }

    // ─────────────────────────────────────────────────────────────────────
    // POST /api/utilisateurs/{patientId}/affecter-famille
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Affecte un membre de la famille à un patient.
     */
    public function affecterFamille(RequeteAffectationFamille $requete, string $patientId): JsonResponse
    {
        $valide = $requete->validated();

        $famille = Utilisateur::where('nom', $valide['nom'])
            ->where('prenom', $valide['prenom'])
            ->where('role', RoleUtilisateur::FAMILLE->value)
            ->first();

        if (! $famille) {
            return response()->json([
                'succes' => false,
                'message' => "Ce proche n'existe pas dans le système.",
            ], 404);
        }

        $this->utilisateurService->affecterFamilleAPatient(
            $patientId,
            $famille->id,
            $valide['lien_parente']
        );

        return response()->json([
            'succes' => true,
            'message' => 'Proche affecté au patient avec succès.',
        ]);
    }

    // ─────────────────────────────────────────────────────────────────────
    // POST /api/utilisateurs/{patientId}/confirmer-famille/{familleId}
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Confirme l'affectation d'un membre de la famille.
     */
    public function confirmerFamille(string $patientId, string $familleId): JsonResponse
    {
        $this->utilisateurService->confirmerAffectationFamille($patientId, $familleId);

        return response()->json([
            'succes' => true,
            'message' => 'Affectation confirmée avec succès.',
        ]);
    }

    // ─────────────────────────────────────────────────────────────────────
    // DELETE /api/utilisateurs/{patientId}/retirer-famille/{familleId}
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Retire l'affectation d'un membre de la famille.
     */
    public function retirerFamille(string $patientId, string $familleId): JsonResponse
    {
        $this->utilisateurService->retirerAffectationFamille($patientId, $familleId);

        return response()->json([
            'succes' => true,
            'message' => 'Affectation proche retirée avec succès.',
        ]);
    }

    // ─────────────────────────────────────────────────────────────────────
    // POST /api/utilisateurs/{id}/photo-profil
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Télécharge une photo de profil et l'associe à l'utilisateur.
     *
     * Le frontend Flutter appelle POST /api/utilisateurs/{id}/photo-profil
     * pour uploader la photo via multipart/form-data.
     */
    public function uploadPhoto(Request $request, string $id): JsonResponse
    {
        // Vérifier que l'utilisateur a le droit de modifier ce compte
        $utilisateur = $this->utilisateurService->trouverParId($id);
        $demandeur = $request->user();

        // Seul l'utilisateur lui-même ou un admin peut modifier sa photo
        if ($demandeur->id !== $id && ! $demandeur->aLaRole(RoleUtilisateur::ADMIN)) {
            return response()->json([
                'succes' => false,
                'message' => 'Vous n\'êtes pas autorisé à modifier la photo de cet utilisateur.',
            ], 403);
        }

        // Validation du fichier
        $request->validate([
            'photo' => ['required', 'image', 'mimes:jpeg,png,jpg,gif,webp', 'max:8048'],
        ]);

        try {
            $file = $request->file('photo');

            // Générer un nom unique
            $extension = $file->getClientOriginalExtension();
            $filename = Str::uuid().'.'.$extension;

            // Stocker dans le disque 'public' (accessible via storage:link)
            $path = $file->storeAs('photos', $filename, 'public');

            // Générer l'URL publique
            $url = Storage::url($path);

            // Mettre à jour le champ photo_profil
            $utilisateur->update(['photo_profil' => $url]);

            // Journaliser l'action
            JournalAudit::create([
                'utilisateur_id' => $demandeur->id,
                'action' => 'modification',
                'table_concernee' => 'utilisateurs',
                'enregistrement_id' => $utilisateur->id,
                'changements' => json_encode(['photo_profil']),
                'adresse_ip' => $request->ip(),
                'agent_utilisateur' => $request->userAgent(),
                'cree_a' => now(),
            ]);

            return response()->json([
                'succes' => true,
                'message' => 'Photo de profil mise à jour avec succès.',
                'donnees' => [
                    'photo_profil' => $url,
                ],
            ]);

        } catch (\Throwable $e) {
            return response()->json([
                'succes' => false,
                'message' => 'Erreur lors de l\'upload de la photo.',
            ], 500);
        }
    }

    // =========================================================================
    // GESTION DES DEMANDES D'AFFECTATION PATIENT → MÉDECIN
    // Routes : /api/patient/demandes-affectation
    // =========================================================================

    /**
     * POST /api/patient/demandes-affectation
     *
     * Un patient demande à être suivi par un médecin.
     * Body : { medecin_id: "uuid", message_patient?: "..." }
     */
    public function demanderAffectationMedecin(Request $requete): JsonResponse
    {
        $valide = $requete->validate([
            'medecin_id' => ['required', 'uuid', 'exists:utilisateurs,id'],
            'message_patient' => ['nullable', 'string', 'max:500'],
        ]);

        $patient = $requete->user();
        $medecinId = $valide['medecin_id'];

        // Vérifier que c'est bien un médecin
        $medecin = Utilisateur::find($medecinId);
        if (! $medecin || $medecin->role !== RoleUtilisateur::MEDECIN->value) {
            return response()->json([
                'succes' => false,
                'message' => 'Identifiant médecin invalide.',
            ], 422);
        }

        // Vérifier doublon : demande en attente ou déjà acceptée
        $existe = DemandeAffectation::where('patient_id', $patient->id)
            ->where('medecin_id', $medecinId)
            ->whereIn('statut', ['en_attente', 'acceptee'])
            ->exists();

        if ($existe) {
            return response()->json([
                'succes' => false,
                'message' => 'Une demande est déjà en cours pour ce médecin.',
            ], 409);
        }

        // Vérifier si le patient est déjà suivi par ce médecin
        $dejaSuivi = DB::table('patient_medecin')
            ->where('patient_id', $patient->id)
            ->where('medecin_id', $medecinId)
            ->where('actif', true)
            ->exists();

        if ($dejaSuivi) {
            return response()->json([
                'succes' => false,
                'message' => 'Vous êtes déjà suivi par ce médecin.',
            ], 409);
        }

        // Créer la demande
        $demande = DemandeAffectation::create([
            'id' => (string) Str::uuid(),
            'patient_id' => $patient->id,
            'medecin_id' => $medecinId,
            'statut' => 'en_attente',
            'message_patient' => $valide['message_patient'] ?? null,
        ]);

        // Insérer aussi dans patient_medecin (actif=false) pour compatibilité
        DB::table('patient_medecin')->insertOrIgnore([
            'patient_id' => $patient->id,
            'medecin_id' => $medecinId,
            'actif' => false,
            'date_affectation' => now(),
            'created_at' => now(),
            'updated_at' => now(),
        ]);

        // Notifier le médecin (push + in-app)
        try {
            $this->utilisateurService->notifierMedecinDemande(
                $medecin,
                $patient,
                $demande->id
            );
        } catch (\Throwable $e) {
            Log::warning('[UtilisateurController] '.__FUNCTION__, ['exception' => $e::class]);
        }

        return response()->json([
            'succes' => true,
            'message' => 'Demande envoyée avec succès.',
            'donnees' => [
                'demande_id' => $demande->id,
                'statut' => 'en_attente',
                'medecin' => [
                    'id' => $medecin->id,
                    'nom' => $medecin->nom,
                    'prenom' => $medecin->prenom,
                    'email' => $medecin->email,
                    'telephone' => $medecin->telephone,
                ],
            ],
        ], 201);
    }

    /**
     * GET /api/patient/demandes-affectation
     *
     * Liste les demandes d'affectation du patient connecté.
     */
    public function mesDemandes(Request $requete): JsonResponse
    {
        $patient = $requete->user();

        $demandes = DemandeAffectation::where('patient_id', $patient->id)
            ->with('medecin:id,nom,prenom,email,telephone,photo_profil')
            ->orderBy('created_at', 'desc')
            ->get();

        $donnees = $demandes->map(fn ($d) => [
            'id' => $d->id,
            'medecin' => [
                'id' => $d->medecin->id,
                'nom' => $d->medecin->nom,
                'prenom' => $d->medecin->prenom,
                'email' => $d->medecin->email,
                'telephone' => $d->medecin->telephone,
                'photo_profil' => $d->medecin->photo_profil,
            ],
            'statut' => $d->statut,
            'message_patient' => $d->message_patient,
            'reponse_medecin' => $d->reponse_medecin,
            'repondu_a' => $d->repondu_a?->toIso8601String(),
            'created_at' => $d->created_at?->toIso8601String(),
        ]);

        return response()->json([
            'succes' => true,
            'donnees' => $donnees,
        ]);
    }

    /**
     * DELETE /api/patient/demandes-affectation/{demandeId}
     *
     * Annule une demande d'affectation en attente.
     */
    public function annulerDemande(Request $requete, string $demandeId): JsonResponse
    {
        $patient = $requete->user();

        $demande = DemandeAffectation::where('id', $demandeId)
            ->where('patient_id', $patient->id)
            ->where('statut', 'en_attente')
            ->first();

        if (! $demande) {
            return response()->json([
                'succes' => false,
                'message' => 'Demande introuvable ou déjà traitée.',
            ], 404);
        }

        // Supprimer la demande
        $demande->delete();

        // Supprimer le lien inactif dans patient_medecin
        DB::table('patient_medecin')
            ->where('patient_id', $patient->id)
            ->where('medecin_id', $demande->medecin_id)
            ->where('actif', false)
            ->delete();

        return response()->json([
            'succes' => true,
            'message' => 'Demande annulée avec succès.',
        ]);
    }
}
