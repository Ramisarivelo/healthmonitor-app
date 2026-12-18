<?php

namespace App\Services;

use App\Enums\RoleUtilisateur;
use App\Enums\StatutCompte;
use App\Exceptions\CompteNonActifException;
use App\Exceptions\EmailNonVerifieException;
use App\Exceptions\IdentifiantsInvalidesException;
use App\Exceptions\TokenInvalideException;
use App\Models\JournalAudit;
use App\Models\TokenReinitialisation;
use App\Models\Utilisateur;
use App\Notifications\EmailVerificationNotification;
use App\Notifications\ReinitalisationMotDePasseNotification;
use App\Repositories\Interfaces\IUtilisateurRepository;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Request;
use Illuminate\Support\Str;

/**
 * AuthenticationService — Couche Métier Authentification
 */
class AuthenticationService
{
    public function __construct(
        private readonly IUtilisateurRepository $utilisateurRepository
    ) {}

    // =========================================================================
    // INSCRIPTION
    // =========================================================================

    /**
     * Inscrit un nouvel utilisateur.
     *
     * FLUX CORRIGÉ (avec QUEUE_CONNECTION=sync) :
     *   1. Création utilisateur (statut: INACTIF, email_verifie_a: NULL)
     *   2. notify() → EmailVerificationNotification (sans ShouldQueue)
     *      → Email envoyé IMMÉDIATEMENT via Mailtrap SMTP
     *   3. Utilisateur clique le lien dans l'email
     *   4. verifierEmail() → écrit email_verifie_a + passe statut à ACTIF
     *   5. Connexion possible
     */
    public function inscrire(array $donnees): array
    {
        $utilisateur = $this->utilisateurRepository->creer([
            'nom' => $donnees['nom'],
            'prenom' => $donnees['prenom'],
            'email' => $donnees['email'],
            'mot_de_passe' => $donnees['mot_de_passe'],
            'telephone' => $donnees['telephone'] ?? null,
            'role' => $donnees['role'] ?? RoleUtilisateur::PATIENT->value,
            'statut' => StatutCompte::INACTIF->value,
        ]);

        $utilisateur->notify(new EmailVerificationNotification);
        $this->journaliserAction('inscription', $utilisateur->id);

        return [
            'utilisateur' => $utilisateur,
            'message' => 'Inscription réussie. Veuillez vérifier votre email pour activer votre compte.',
        ];
    }

    // =========================================================================
    // CONNEXION
    // =========================================================================

    /**
     * Authentifie un utilisateur et génère un token Sanctum.
     *
     * emailEstVerifie() délègue à hasVerifiedEmail() → lit 'email_verifie_a'.
     * markEmailAsVerified() écrit dans 'email_verifie_a'.
     * Les deux colonnes sont synchronisées → plus d'EmailNonVerifieException.
     *
     * @throws IdentifiantsInvalidesException
     * @throws EmailNonVerifieException
     * @throws CompteNonActifException
     */
    public function connecter(string $email, string $motDePasse, string $nomAppareil = 'api'): array
    {
        $utilisateur = $this->utilisateurRepository->trouverParEmail($email);

        if (! $utilisateur || ! Hash::check($motDePasse, $utilisateur->mot_de_passe)) {
            $this->journaliserEchec('connexion_echec');
            throw new IdentifiantsInvalidesException('Email ou mot de passe incorrect.');
        }

        if (! $utilisateur->emailEstVerifie()) {
            throw new EmailNonVerifieException(
                'Veuillez vérifier votre adresse email avant de vous connecter.'
            );
        }

        if (! $utilisateur->estActif()) {
            throw new CompteNonActifException(
                "Votre compte est {$utilisateur->statut->value}. Contactez l'administrateur."
            );
        }

        $capacites = $this->getCapacitesParRole($utilisateur->role);
        $token = $utilisateur->createToken($nomAppareil, $capacites)->plainTextToken;

        $this->utilisateurRepository->mettreAJour($utilisateur->id, [
            'derniere_connexion_a' => now(),
            'adresse_ip_derniere_connexion' => Request::ip(),
        ]);

        $this->journaliserAction('connexion', $utilisateur->id);

        return [
            'utilisateur' => $utilisateur,
            'token' => $token,
            'type_token' => 'Bearer',
        ];
    }

    // =========================================================================
    // DÉCONNEXION
    // =========================================================================

    public function deconnecter(Utilisateur $utilisateur): void
    {
        $utilisateur->currentAccessToken()->delete();
        $this->journaliserAction('deconnexion', $utilisateur->id);
    }

    // =========================================================================
    // RÉINITIALISATION DU MOT DE PASSE
    // =========================================================================

    public function demanderReinitialisation(string $email): void
    {
        $utilisateur = $this->utilisateurRepository->trouverParEmail($email);

        if (! $utilisateur) {
            return;
        }

        TokenReinitialisation::where('utilisateur_id', $utilisateur->id)
            ->where('utilise', false)
            ->update(['utilise' => true]);

        $tokenBrut = Str::random(64);

        TokenReinitialisation::create([
            'utilisateur_id' => $utilisateur->id,
            'token_hache' => Hash::make($tokenBrut),
            'expire_a' => now()->addMinutes(60),
            'utilise' => false,
        ]);

        // Envoi immédiat — pas de queue
        $utilisateur->notify(new ReinitalisationMotDePasseNotification($tokenBrut));
        $this->journaliserAction('demande_reinitialisation_mdp', $utilisateur->id);
    }

    /**
     * @throws TokenInvalideException
     */
    public function reinitialiserMotDePasse(string $email, string $token, string $nouveauMdp): void
    {
        $utilisateur = $this->utilisateurRepository->trouverParEmail($email);

        if (! $utilisateur) {
            throw new TokenInvalideException('Lien de réinitialisation invalide.');
        }

        $tokenRecord = TokenReinitialisation::where('utilisateur_id', $utilisateur->id)
            ->where('utilise', false)
            ->latest('created_at')
            ->first();

        if (! $tokenRecord || ! $tokenRecord->estValide() || ! Hash::check($token, $tokenRecord->token_hache)) {
            throw new TokenInvalideException('Le lien de réinitialisation est invalide ou expiré.');
        }

        $this->utilisateurRepository->mettreAJour($utilisateur->id, [
            'mot_de_passe' => $nouveauMdp,
        ]);

        $tokenRecord->invalider();
        $utilisateur->tokens()->delete();

        $this->journaliserAction('reinitialisation_mdp', $utilisateur->id);
    }

    // =========================================================================
    // CHANGEMENT DE MOT DE PASSE
    // =========================================================================

    /**
     * @throws IdentifiantsInvalidesException
     */
    public function changerMotDePasse(Utilisateur $utilisateur, string $ancienMdp, string $nouveauMdp): void
    {
        if (! Hash::check($ancienMdp, $utilisateur->mot_de_passe)) {
            throw new IdentifiantsInvalidesException('Mot de passe actuel incorrect.');
        }

        $this->utilisateurRepository->mettreAJour($utilisateur->id, [
            'mot_de_passe' => $nouveauMdp,
        ]);

        $utilisateur->tokens()
            ->where('id', '!=', $utilisateur->currentAccessToken()->id)
            ->delete();

        $this->journaliserAction('changement_mdp', $utilisateur->id);
    }

    // =========================================================================
    // VÉRIFICATION D'EMAIL
    // =========================================================================

    /**
     * Valide l'email et active le compte.
     * Appelé depuis AuthentificationController::verifierEmail() après
     * validation de la signature du lien temporaire.
     */
    public function verifierEmail(Utilisateur $utilisateur): void
    {
        if ($utilisateur->emailEstVerifie()) {
            return;
        }

        $this->utilisateurRepository->mettreAJour($utilisateur->id, [
            'email_verifie_a' => now(),
            'statut' => StatutCompte::ACTIF->value,
        ]);

        $this->journaliserAction('email_verifie', $utilisateur->id);
    }

    /**
     * Renvoie l'email de vérification (envoi immédiat, sans queue).
     */
    public function renvoyerEmailVerification(Utilisateur $utilisateur): void
    {
        if ($utilisateur->emailEstVerifie()) {
            return;
        }

        $utilisateur->notify(new EmailVerificationNotification);
    }

    // =========================================================================
    // MÉTHODES PRIVÉES
    // =========================================================================

    private function getCapacitesParRole(RoleUtilisateur $role): array
    {
        return match ($role) {
            RoleUtilisateur::ADMIN => ['*'],
            RoleUtilisateur::MEDECIN => ['patients:lire', 'patients:ecrire', 'alertes:lire'],
            RoleUtilisateur::PATIENT => ['profil:lire', 'profil:ecrire', 'vitaux:ecrire'],
            RoleUtilisateur::FAMILLE => ['notifications:lire', 'patients:lire'],
        };
    }

    private function journaliserAction(string $action, string $utilisateurId): void
    {
        JournalAudit::create([
            'utilisateur_id' => $utilisateurId,
            'action' => $action,
            'table_concernee' => 'utilisateurs',
            'enregistrement_id' => $utilisateurId,
        ]);
    }

    private function journaliserEchec(string $action): void
    {
        JournalAudit::create([
            'utilisateur_id' => null,
            'action' => $action,
            'table_concernee' => 'utilisateurs',
            'enregistrement_id' => 'inconnu',
        ]);
    }
}
