<?php

namespace App\Services;

use App\Enums\RoleUtilisateur;
use App\Enums\StatutCompte;
use App\Exceptions\OperationNonAutoriseeException;
use App\Models\DemandeAffectation;
use App\Models\HistoriqueNotification;
use App\Models\Utilisateur;
use App\Repositories\Interfaces\IUtilisateurRepository;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Database\Eloquent\Collection;
use Illuminate\Database\Eloquent\ModelNotFoundException;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Str;

/**
 * Service UtilisateurService — Logique métier de gestion des utilisateurs.
 *
 * Respecte la séparation des responsabilités (SRP) :
 * - AuthenticationService → connexion, tokens, mots de passe
 * - UtilisateurService    → CRUD, affectations, activation/désactivation
 * - NotificationService   → envoi des notifications
 *
 * CORRECTIONS APPLIQUÉES :
 * - affecterFamilleAPatient() utilise désormais la vraie table 'patient_famille'
 * - retirerAffectationFamille() utilise désormais la vraie table 'patient_famille'
 * - confirmerAffectationFamille() active le lien dans 'patient_famille'
 * - notifierMedecin() envoie notif push + in_app au médecin
 */
class UtilisateurService
{
    public function __construct(
        private readonly IUtilisateurRepository $utilisateurRepository
    ) {}

    // =========================================================================
    // CRUD GÉNÉRIQUE
    // =========================================================================

    public function creerUtilisateur(array $donnees, RoleUtilisateur $role): Utilisateur
    {
        $donnees['role'] = $role->value;

        return $this->utilisateurRepository->creer($donnees);
    }

    public function trouverParId(string $id): Utilisateur
    {
        return $this->utilisateurRepository->trouverParId($id)
            ?? throw new ModelNotFoundException(
                "Utilisateur avec l'id {$id} introuvable."
            );
    }

    public function mettreAJour(string $id, array $donnees): Utilisateur
    {
        unset($donnees['role'], $donnees['mot_de_passe']);

        return $this->utilisateurRepository->mettreAJour($id, $donnees);
    }

    /**
     * @throws OperationNonAutoriseeException
     */
    public function supprimer(string $idCible, Utilisateur $demandeur): bool
    {
        if ($idCible === $demandeur->id) {
            throw new OperationNonAutoriseeException(
                'Vous ne pouvez pas supprimer votre propre compte via cette route.'
            );
        }

        $utilisateur = $this->trouverParId($idCible);
        $utilisateur->tokens()->delete();

        return $this->utilisateurRepository->supprimer($idCible);
    }

    public function listerTous(int $parPage = 15, array $filtres = []): LengthAwarePaginator
    {
        return $this->utilisateurRepository->listerTous($parPage, $filtres);
    }

    // =========================================================================
    // CRUD SPÉCIALISÉS PAR RÔLE
    // =========================================================================

    public function listerPatients(): Collection
    {
        return $this->utilisateurRepository->listerParRole(RoleUtilisateur::PATIENT);
    }

    /**
     * ✅ CORRECTION BUG-BE-07 : Utilisation des enums pour le filtre.
     */
    public function listerMedecins(): Collection
    {
        return Utilisateur::where('role', RoleUtilisateur::MEDECIN->value)
            ->where('statut', StatutCompte::ACTIF->value)
            ->orderBy('nom')
            ->get();
    }

    public function listerFamille(): Collection
    {
        return $this->utilisateurRepository->listerParRole(RoleUtilisateur::FAMILLE);
    }

    // =========================================================================
    // ACTIVATION / DÉSACTIVATION
    // =========================================================================

    public function activerCompte(string $id): Utilisateur
    {
        return $this->utilisateurRepository->changerStatutActivation($id, true);
    }

    /**
     * @throws OperationNonAutoriseeException
     */
    public function desactiverCompte(string $id, Utilisateur $demandeur): Utilisateur
    {
        if ($id === $demandeur->id) {
            throw new OperationNonAutoriseeException(
                'Vous ne pouvez pas désactiver votre propre compte.'
            );
        }

        $utilisateur = $this->trouverParId($id);
        $utilisateur->tokens()->delete();

        return $this->utilisateurRepository->changerStatutActivation($id, false);
    }

    // =========================================================================
    // AFFECTATIONS MÉDECIN
    // =========================================================================

    /**
     * @throws OperationNonAutoriseeException
     */
    public function affecterPatientAMedecin(string $patientId, string $medecinId): void
    {
        $patient = $this->trouverParId($patientId);
        $medecin = $this->trouverParId($medecinId);

        if (! $patient->aLaRole(RoleUtilisateur::PATIENT)) {
            throw new OperationNonAutoriseeException("L'utilisateur {$patientId} n'est pas un patient.");
        }
        if (! $medecin->aLaRole(RoleUtilisateur::MEDECIN)) {
            throw new OperationNonAutoriseeException("L'utilisateur {$medecinId} n'est pas un médecin.");
        }

        $this->utilisateurRepository->affecterPatientMedecin($patientId, $medecinId);

        // Mettre à jour les demandes d'affectation en attente pour éviter les demandes fantômes
        DemandeAffectation::where('patient_id', $patientId)
            ->where('medecin_id', $medecinId)
            ->where('statut', 'en_attente')
            ->update([
                'statut' => 'acceptee',
                'repondu_a' => now(),
            ]);
    }

    public function retirerAffectationMedecin(string $patientId, string $medecinId): void
    {
        $this->utilisateurRepository->retirerAffectationMedecin($patientId, $medecinId);
    }

    // =========================================================================
    // AFFECTATIONS FAMILLE — CORRIGÉES AVEC 'patient_famille'
    // =========================================================================

    /**
     * Affecte un membre de la famille à un patient.
     * Utilise la vraie table 'patient_famille'.
     */
    public function affecterFamilleAPatient(
        string $patientId,
        string $familleId,
        string $lienParente
    ): void {
        $liensValides = ['parent', 'enfant', 'conjoint', 'fratrie', 'ami', 'autre'];
        if (! in_array($lienParente, $liensValides)) {
            throw new \InvalidArgumentException(
                'Lien de parenté invalide. Valeurs acceptées : '.implode(', ', $liensValides)
            );
        }

        $patient = $this->trouverParId($patientId);
        $famille = $this->trouverParId($familleId);

        if (! $famille->aLaRole(RoleUtilisateur::FAMILLE)) {
            throw new OperationNonAutoriseeException("L'utilisateur {$familleId} n'est pas un proche/famille.");
        }

        $existe = DB::table('patient_famille')
            ->where('patient_id', $patientId)
            ->where('famille_id', $familleId)
            ->where('actif', true)
            ->exists();

        if ($existe) {
            throw new \RuntimeException('Ce proche est déjà affecté à ce patient.');
        }

        DB::table('patient_famille')->insertOrIgnore([
            'patient_id' => $patientId,
            'famille_id' => $familleId,
            'lien_parente' => $lienParente,
            'actif' => true,
            'created_at' => now(),
            'updated_at' => now(),
        ]);

    }

    public function retirerAffectationFamille(string $patientId, string $familleId): void
    {
        $deleted = DB::table('patient_famille')
            ->where('patient_id', $patientId)
            ->where('famille_id', $familleId)
            ->delete();

        if (! $deleted) {
            throw new \RuntimeException('Lien famille-patient introuvable.');
        }

    }

    public function confirmerAffectationFamille(string $patientId, string $familleId): void
    {
        $updated = DB::table('patient_famille')
            ->where('patient_id', $patientId)
            ->where('famille_id', $familleId)
            ->update(['actif' => true, 'updated_at' => now()]);

        if (! $updated) {
            throw new \RuntimeException('Lien famille-patient introuvable.');
        }

    }

    // =========================================================================
    // NOTIFICATIONS — DEMANDES D'AFFECTATION
    // =========================================================================

    public function notifierMedecin(
        Utilisateur $medecin,
        Utilisateur $patient,
        string $demandeId
    ): void {
        try {
            HistoriqueNotification::create([
                'id' => (string) Str::uuid(),
                'destinataire_id' => $medecin->id,
                'alerte_id' => null,
                'canal' => 'in_app',
                'statut' => 'envoye',
                'titre' => '📩 Nouvelle demande d\'affectation',
                'contenu' => "Le patient {$patient->nom_complet} souhaite être suivi par vous.",
                'envoye_a' => now(),
                'created_at' => now(),
                'updated_at' => now(),
            ]);

            if ($medecin->fcm_token) {
                app(NotificationService::class)->envoyerPushFcm(
                    $medecin->fcm_token,
                    '📩 Demande d\'affectation',
                    "{$patient->nom_complet} souhaite être suivi par vous.",
                    [
                        'type' => 'demande_affectation',
                        'patient_id' => $patient->id,
                        'demande_id' => $demandeId,
                    ]
                );
            }
        } catch (\Throwable $e) {
            Log::warning('[UtilisateurService] '.__FUNCTION__, ['exception' => $e::class]);
        }
    }

    public function notifierPatientDemandeAcceptee(Utilisateur $patient, Utilisateur $medecin): void
    {
        try {
            HistoriqueNotification::create([
                'id' => (string) Str::uuid(),
                'destinataire_id' => $patient->id,
                'alerte_id' => null,
                'canal' => 'in_app',
                'statut' => 'envoye',
                'titre' => '✅ Demande d\'affectation acceptée',
                'contenu' => "Dr. {$medecin->nom_complet} a accepté de vous suivre.",
                'envoye_a' => now(),
                'created_at' => now(),
                'updated_at' => now(),
            ]);

            if ($patient->fcm_token) {
                app(NotificationService::class)->envoyerPushFcm(
                    $patient->fcm_token,
                    '✅ Demande acceptée',
                    "Dr. {$medecin->nom_complet} a accepté de vous suivre.",
                    [
                        'type' => 'demande_acceptee',
                        'medecin_id' => $medecin->id,
                    ]
                );
            }
        } catch (\Throwable $e) {
            Log::warning('[UtilisateurService] '.__FUNCTION__, ['exception' => $e::class]);
        }
    }

    public function notifierPatientDemandeRefusee(Utilisateur $patient, Utilisateur $medecin, ?string $motif = null): void
    {
        try {
            $message = "Dr. {$medecin->nom_complet} ne peut pas vous prendre en charge pour l'instant.";
            if ($motif) {
                $message .= " Motif : {$motif}";
            }

            HistoriqueNotification::create([
                'id' => (string) Str::uuid(),
                'destinataire_id' => $patient->id,
                'alerte_id' => null,
                'canal' => 'in_app',
                'statut' => 'envoye',
                'titre' => '❌ Demande d\'affectation refusée',
                'contenu' => $message,
                'envoye_a' => now(),
                'created_at' => now(),
                'updated_at' => now(),
            ]);

            if ($patient->fcm_token) {
                app(NotificationService::class)->envoyerPushFcm(
                    $patient->fcm_token,
                    '❌ Demande refusée',
                    $message,
                    [
                        'type' => 'demande_refusee',
                        'medecin_id' => $medecin->id,
                    ]
                );
            }
        } catch (\Throwable $e) {
            Log::warning('[UtilisateurService] '.__FUNCTION__, ['exception' => $e::class]);
        }
    }
}
