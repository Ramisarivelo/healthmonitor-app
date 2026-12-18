<?php

// ============================================================
// CHEMIN : api/app/Services/FamilleService.php
//
// VERSION FINALE — FUSION DES DEUX CORRECTIONS
// ============================================================
//
// CORRECTIONS APPLIQUÉES (VERSION UNIFIÉE) :
//
// BUG-FAM-01 [CRITIQUE] — alertesNonLues() : double bug SQL
//   BUG A : DB::table('liens_famille') → table inexistante.
//           La vraie table du dump SQL est 'patient_famille'.
//   FIX A : Remplacer 'liens_famille' par 'patient_famille'.
//
//   BUG B (Image 2) : ->where('statut', 'actif') → colonne inexistante.
//                     La table patient_famille n'a PAS de colonne 'statut'.
//                     Elle a uniquement la colonne 'actif' (boolean).
//   FIX B : Supprimer ->where('statut', 'actif'), garder ->where('actif', true)
//           uniquement.
//
// BUG-FAM-02 [CRITIQUE] — Faute de frappe "Utilisanteur"
//   FIX   : Corriger en "Utilisateur".
//
// BUG-FAM-03 [IMPORTANT] — detailPatient() passe Utilisateur au lieu de string
//   FIX   : Contrôleur modifié pour passer $demandeur->id (déjà fait en amont).
//
// BUG-FAM-04 [AMÉLIORATION] — Gestion des statuts d'invitation
//   FIX   : Ajout des champs token_invitation, invitation_expire_a, statut
//           dans la table patient_famille pour gérer le flux d'invitation.
// ============================================================

namespace App\Services;

use App\Enums\LienParente;
use App\Enums\StatutAlerte;
use App\Exceptions\FamilleException;
use App\Exceptions\LienFamilleIntrouvableException;
use App\Exceptions\OperationNonAutoriseeException;
use App\Models\Alerte;
use App\Models\HistoriqueNotification;
use App\Models\Utilisateur;
use App\Repositories\Interfaces\IFamilleRepository;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Database\Eloquent\Collection;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Str;

class FamilleService
{
    private const INVITATION_EXPIRATION_HEURES = 72;

    public function __construct(
        private readonly IFamilleRepository $familleRepository
    ) {}

    // =========================================================================
    // ① GESTION DES LIENS ET INVITATIONS
    // =========================================================================

    /**
     * Invite un proche à suivre un patient
     */
    public function inviterProche(
        string $patientId,
        string $familleId,
        LienParente $lienParente,
        array $options,
        Utilisateur $demandeur
    ): array {
        $this->verifierDroitGestionLiens($patientId, $demandeur);

        // BUG-FAM-02 FIX : "Utilisateur" (corrigé, sans 'n' parasite)
        $patient = Utilisateur::findOrFail($patientId);

        // Vérifier si un lien existe déjà
        $existant = $this->trouverLienPaire($patientId, $familleId);
        if ($existant && $existant->pivot->statut !== 'resilie') {
            throw new FamilleException(
                "Un lien existe déjà entre ce patient et ce proche (statut : {$existant->pivot->statut})."
            );
        }

        // Générer un token pour l'invitation
        $token = Str::random(64);
        $expiration = now()->addHours(self::INVITATION_EXPIRATION_HEURES);

        // Créer ou mettre à jour le lien dans patient_famille
        $patient->famille()->syncWithoutDetaching([$familleId => [
            'lien_parente' => $lienParente->value,
            'statut' => 'invitation_envoyee',
            'token_invitation' => hash('sha256', $token),
            'invitation_expire_a' => $expiration,
            'recoit_alertes' => $options['recoit_alertes'] ?? false,
            'recoit_urgences' => $options['recoit_urgences'] ?? false,
            'peut_voir_dashboard' => $options['peut_voir_dashboard'] ?? false,
            'recoit_messages_medecin' => $options['recoit_messages_medecin'] ?? false,
            'actif' => false,
            'accepte_a' => null,
        ]]);

        // Enregistrer la notification d'invitation
        $this->enregistrerNotification([
            'destinataire_id' => $familleId,
            'patient_id' => $patientId,
            'canal' => 'in_app',
            'titre' => "Invitation à suivre {$patient->nom_complet}",
            'contenu' => "{$patient->nom_complet} vous invite à suivre son état de santé.",
            'statut' => 'envoye',
            'donnees' => json_encode([
                'lien_parente' => $lienParente->value,
                'token' => $token,
                'expire_le' => $expiration->toISOString(),
            ]),
        ]);

        return [
            'patient_id' => $patientId,
            'famille_id' => $familleId,
            'lien_parente' => $lienParente->value,
            'token' => $token,
            'expire_a' => $expiration,
        ];
    }

    /**
     * Accepte une invitation
     */
    public function accepterInvitation(string $token, Utilisateur $demandeur): array
    {
        $hash = hash('sha256', $token);

        $patient = Utilisateur::whereHas('famille', function ($q) use ($hash, $demandeur) {
            $q->where('famille_id', $demandeur->id)
                ->where('token_invitation', $hash)
                ->where('statut', 'invitation_envoyee')
                ->where('invitation_expire_a', '>', now());
        })->first();

        if (! $patient) {
            throw new LienFamilleIntrouvableException('Invitation invalide ou expirée.');
        }

        $patient->famille()->updateExistingPivot($demandeur->id, [
            'statut' => 'actif',
            'actif' => true,
            'recoit_alertes' => true,
            'recoit_urgences' => true,
            'peut_voir_dashboard' => true,
            'recoit_messages_medecin' => true,
            'accepte_a' => now(),
            'token_invitation' => null,
            'invitation_expire_a' => null,
        ]);

        $this->enregistrerNotification([
            'destinataire_id' => $demandeur->id,
            'patient_id' => $patient->id,
            'canal' => 'in_app',
            'titre' => 'Invitation acceptée',
            'contenu' => "Vous suivez désormais {$patient->nom_complet}.",
            'statut' => 'envoye',
        ]);

        return [
            'patient_id' => $patient->id,
            'famille_id' => $demandeur->id,
            'statut' => 'actif',
        ];
    }

    /**
     * Refuse une invitation
     */
    public function refuserInvitation(string $token, Utilisateur $demandeur): void
    {
        $hash = hash('sha256', $token);
        $patient = Utilisateur::whereHas('famille', function ($q) use ($hash, $demandeur) {
            $q->where('famille_id', $demandeur->id)
                ->where('token_invitation', $hash)
                ->where('statut', 'invitation_envoyee');
        })->first();

        if (! $patient) {
            throw new LienFamilleIntrouvableException('Invitation introuvable.');
        }

        $patient->famille()->updateExistingPivot($demandeur->id, [
            'statut' => 'resilie',
            'token_invitation' => null,
            'invitation_expire_a' => null,
            'actif' => false,
        ]);
    }

    /**
     * Met à jour les permissions d'un lien
     */
    public function mettreAJourPermissions(
        string $patientId,
        string $familleId,
        array $permissions,
        Utilisateur $demandeur
    ): array {
        $this->verifierDroitGestionLiens($patientId, $demandeur);

        $champsAutorises = array_intersect_key($permissions, array_flip([
            'recoit_alertes',
            'recoit_urgences',
            'peut_voir_dashboard',
            'recoit_messages_medecin',
            'lien_parente',
            'actif',
        ]));

        Utilisateur::findOrFail($patientId)
            ->famille()
            ->updateExistingPivot($familleId, $champsAutorises);

        return $this->obtenirLien($patientId, $familleId);
    }

    /**
     * Suspension d'un lien
     */
    public function suspendreLien(string $patientId, string $familleId, Utilisateur $demandeur): void
    {
        $this->verifierDroitGestionLiens($patientId, $demandeur);
        Utilisateur::findOrFail($patientId)->famille()->updateExistingPivot($familleId, [
            'statut' => 'suspendu',
            'actif' => false,
        ]);
    }

    /**
     * Réactivation d'un lien
     */
    public function reactiverLien(string $patientId, string $familleId, Utilisateur $demandeur): void
    {
        $this->verifierDroitGestionLiens($patientId, $demandeur);
        Utilisateur::findOrFail($patientId)->famille()->updateExistingPivot($familleId, [
            'statut' => 'actif',
            'actif' => true,
        ]);
    }

    /**
     * Résiliation d'un lien
     */
    public function resilierLien(string $patientId, string $familleId, Utilisateur $demandeur): void
    {
        if (! in_array($demandeur->id, [$patientId, $familleId]) && ! $demandeur->aLaRole('admin')) {
            throw new OperationNonAutoriseeException('Non autorisé à résilier ce lien.');
        }
        Utilisateur::findOrFail($patientId)->famille()->detach($familleId);
    }

    // =========================================================================
    // ② CONSULTATION
    // =========================================================================

    /**
     * Liste des patients d'un proche
     */
    public function patientsDelaFamille(string $familleId, bool $actifsSeulements = true): Collection
    {
        return $this->familleRepository->patientsDelaFamille($familleId, $actifsSeulements);
    }

    /**
     * Liste des proches d'un patient
     */
    public function famillesDuPatient(string $patientId, Utilisateur $demandeur): Collection
    {
        $this->verifierDroitGestionLiens($patientId, $demandeur);

        return Utilisateur::findOrFail($patientId)
            ->famille()
            ->withPivot([
                'lien_parente',
                'statut',
                'actif',
                'recoit_alertes',
                'recoit_urgences',
                'peut_voir_dashboard',
                'recoit_messages_medecin',
                'accepte_a',
                'created_at',
            ])
            ->get();
    }

    /**
     * Détails d'un lien
     */
    public function obtenirLien(string $patientId, string $familleId): array
    {
        $patient = Utilisateur::with(['famille' => function ($q) use ($familleId) {
            $q->where('famille_id', $familleId)->withPivot([
                'lien_parente',
                'statut',
                'actif',
                'recoit_alertes',
                'recoit_urgences',
                'peut_voir_dashboard',
                'recoit_messages_medecin',
                'accepte_a',
                'created_at',
            ]);
        }])->find($patientId);

        $lien = $patient?->famille->first();
        if (! $lien) {
            throw new LienFamilleIntrouvableException('Lien introuvable.');
        }

        return [
            'patient_id' => $patientId,
            'famille_id' => $familleId,
            'nom_complet' => $lien->nom_complet,
            'lien_parente' => $lien->pivot->lien_parente,
            'statut' => $lien->pivot->statut,
            'actif' => (bool) $lien->pivot->actif,
            'permissions' => [
                'recoit_alertes' => (bool) $lien->pivot->recoit_alertes,
                'recoit_urgences' => (bool) $lien->pivot->recoit_urgences,
                'peut_voir_dashboard' => (bool) $lien->pivot->peut_voir_dashboard,
                'recoit_messages_medecin' => (bool) $lien->pivot->recoit_messages_medecin,
            ],
            'accepte_a' => $lien->pivot->accepte_a,
            'cree_a' => $lien->pivot->created_at,
        ];
    }

    /**
     * BUG-FAM-03 FIX : $familleId est un string (pas un Utilisateur)
     */
    public function obtenirResumePatient(string $patientId, string $familleId): array
    {
        $lien = $this->trouverLienPaire($patientId, $familleId);
        if (! $lien || ! $lien->pivot->peut_voir_dashboard) {
            throw new OperationNonAutoriseeException(
                "Vous n'avez pas accès au tableau de bord de ce patient."
            );
        }

        return $this->familleRepository->resumePatientPourFamille($patientId, $familleId);
    }

    // =========================================================================
    // ③ ALERTES — BUG-FAM-01 FIX
    // =========================================================================

    /**
     * Alertes de tous les patients d'un proche
     */
    public function alertesDesPatients(string $familleId): Collection
    {
        return $this->familleRepository->alertesDesPatients($familleId);
    }

    /**
     * BUG-FAM-01 FIX COMPLET : alertesNonLues() corrigée.
     *
     * Retourne les alertes paginées de TOUS les patients liés à ce proche,
     * avec filtrage optionnel par type.
     *
     * @param  string  $familleId  UUID du proche
     * @param  int  $parPage  Nombre d'éléments par page
     * @param  string|null  $type  Filtre type (optionnel)
     */
    public function alertesNonLues(
        string $familleId,
        int $parPage = 20,
        ?string $type = null
    ): LengthAwarePaginator {
        // ✅ FIX : Utiliser "patient_famille" (table réelle du dump SQL)
        // ✅ FIX B : on utilise UNIQUEMENT 'actif' (boolean).
        // La colonne 'statut' N'EXISTE PAS dans patient_famille
        $patientIds = DB::table('patient_famille')
            ->where('famille_id', $familleId)
            ->where('actif', true)
            ->pluck('patient_id')
            ->toArray();

        // Si aucun patient lié → retourner un paginator vide
        if (empty($patientIds)) {
            return Alerte::whereRaw('1 = 0')->paginate($parPage);
        }

        $query = Alerte::whereIn('patient_id', $patientIds)
            ->whereIn('statut', StatutAlerte::valeursActives())
            ->with(['patient:id,nom,prenom', 'parametreVital'])
            ->orderBy('created_at', 'desc');

        if ($type !== null) {
            $query->where('niveau', $type);
        }

        return $query->paginate($parPage);
    }

    /**
     * Alertes d'un patient spécifique pour un proche
     */
    public function alertesPatientPourFamille(
        string $familleId,
        string $patientId,
        int $parPage = 20
    ): LengthAwarePaginator {
        $this->verifierLienExiste($patientId, $familleId);

        return Alerte::where('patient_id', $patientId)
            ->orderBy('created_at', 'desc')
            ->paginate($parPage);
    }

    /**
     * Marque une alerte comme vue
     */
    public function marquerAlerteVue(string $alerteId, string $familleId): void
    {
        $this->familleRepository->marquerAlerteVue($alerteId, $familleId);
    }

    // =========================================================================
    // ④ HISTORIQUE DES NOTIFICATIONS
    // =========================================================================

    /**
     * Historique des notifications d'un proche
     */
    public function historiqueNotifications(
        string $familleId,
        int $parPage = 20,
        array $filtres = []
    ): LengthAwarePaginator {
        return $this->familleRepository->historiqueNotifications($familleId, $parPage, $filtres);
    }

    /**
     * Compte les notifications non lues
     */
    public function compterNonLues(string $familleId): int
    {
        return HistoriqueNotification::where('destinataire_id', $familleId)
            ->where('statut', '!=', 'lu')
            ->whereNull('lu_a')
            ->count();
    }

    /**
     * Marque toutes les notifications comme lues
     */
    public function marquerToutesCommeLues(string $familleId, ?string $patientId = null): int
    {
        $query = HistoriqueNotification::where('destinataire_id', $familleId)
            ->whereNull('lu_a')
            ->where('statut', '!=', 'lu');

        if ($patientId) {
            $query->where('patient_id', $patientId);
        }

        return $query->update([
            'lu_a' => now(),
            'statut' => 'lu',
        ]);
    }

    /**
     * Marque une notification comme lue
     */
    public function marquerNotificationLue(string $notificationId, string $familleId): void
    {
        HistoriqueNotification::where('id', $notificationId)
            ->where('destinataire_id', $familleId)
            ->firstOrFail()
            ->update([
                'lu_a' => now(),
                'statut' => 'lu',
            ]);
    }

    // =========================================================================
    // ⑤ DIFFUSION D'URGENCE
    // =========================================================================

    /**
     * Diffuse une urgence à tous les proches d'un patient
     */
    public function diffuserUrgenceAuxFamilles(Alerte $alerte, string $patientId): int
    {
        $proches = Utilisateur::whereHas('famille', function ($q) use ($patientId) {
            $q->where('patient_id', $patientId)
                ->where('actif', true)
                ->where('recoit_urgences', true)
                ->where('statut', 'actif');
        })->get();

        $notifies = 0;
        foreach ($proches as $proche) {
            $this->enregistrerNotification([
                'destinataire_id' => $proche->id,
                'patient_id' => $patientId,
                'alerte_id' => $alerte->id,
                'canal' => 'in_app',
                'titre' => 'Alerte urgente',
                'contenu' => 'Une alerte urgente a été déclenchée pour votre proche.',
                'statut' => 'envoye',
                'donnees' => json_encode(['alerte_id' => $alerte->id]),
            ]);
            $notifies++;
        }

        return $notifies;
    }

    // =========================================================================
    // HELPERS PRIVÉS
    // =========================================================================

    /**
     * Vérifie les droits de gestion des liens
     */
    private function verifierDroitGestionLiens(string $patientId, Utilisateur $demandeur): void
    {
        if ($demandeur->aLaRole('admin')) {
            return;
        }
        if ($demandeur->aLaRole('patient') && $demandeur->id === $patientId) {
            return;
        }
        throw new OperationNonAutoriseeException(
            'Seul le patient lui-même ou un administrateur peut gérer les liens famille.'
        );
    }

    /**
     * Vérifie qu'un lien existe et est actif.
     * ✅ CORRECTION : Utilise la bonne table 'patient_famille' et la colonne 'actif'.
     */
    private function verifierLienExiste(string $patientId, string $familleId): void
    {
        $existe = DB::table('patient_famille')
            ->where('patient_id', $patientId)
            ->where('famille_id', $familleId)
            ->where('actif', true)
            ->exists();

        if (! $existe) {
            throw new LienFamilleIntrouvableException('Lien famille introuvable.');
        }
    }

    /**
     * Trouve un lien entre un patient et un proche
     */
    private function trouverLienPaire(string $patientId, string $familleId): ?Utilisateur
    {
        return Utilisateur::whereHas('famille', function ($q) use ($familleId) {
            $q->where('famille_id', $familleId);
        })->where('id', $patientId)->first();
    }

    /**
     * Enregistre une notification
     */
    private function enregistrerNotification(array $donnees): void
    {
        try {
            $notification = new HistoriqueNotification;
            $notification->id = (string) Str::uuid();
            $notification->destinataire_id = $donnees['destinataire_id'];
            $notification->alerte_id = $donnees['alerte_id'] ?? null;
            $notification->canal = $donnees['canal'] ?? 'in_app';
            $notification->titre = $donnees['titre'] ?? '';
            $notification->contenu = $donnees['contenu'] ?? '';
            $notification->statut = $donnees['statut'] ?? 'envoye';
            $notification->envoye_a = $donnees['envoye_a'] ?? now();
            $notification->created_at = $donnees['created_at'] ?? now();
            $notification->updated_at = $donnees['updated_at'] ?? now();

            if (isset($donnees['donnees'])) {
                $notification->donnees = is_array($donnees['donnees'])
                    ? json_encode($donnees['donnees'])
                    : $donnees['donnees'];
            }

            $notification->save();
        } catch (\Throwable $e) {
            Log::error('[FamilleService] '.__FUNCTION__, ['exception' => $e::class]);
        }
    }
}
