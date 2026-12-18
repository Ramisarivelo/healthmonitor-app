<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Auth\RequeteChangerMotDePasse;
use App\Http\Requests\Auth\RequeteConnexion;
use App\Http\Requests\Auth\RequeteInscription;
use App\Http\Requests\Auth\RequeteMotDePasseOublie;
use App\Http\Requests\Auth\RequeteReinitialiserMotDePasse;
use App\Models\Utilisateur;
use App\Services\AuthenticationService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/**
 * AuthentificationController — Couche Présentation HTTP.
 *
 * Thin controller : aucune logique métier ici.
 *
 * CORRECTIF I-03 : photo_profil retournée en URL absolue via
 * serializeUtilisateur() pour que Flutter puisse l'utiliser
 * directement dans NetworkImage() sans transformation.
 */
class AuthentificationController extends Controller
{
    public function __construct(
        private readonly AuthenticationService $authService
    ) {}

    // POST /api/auth/inscription
    public function inscription(RequeteInscription $requete): JsonResponse
    {
        $resultat = $this->authService->inscrire($requete->validated());

        return response()->json([
            'succes' => true,
            'message' => $resultat['message'],
            'donnees' => ['utilisateur' => $this->serializeUtilisateur($resultat['utilisateur'])],
        ], 201);
    }

    // POST /api/auth/connexion
    public function connexion(RequeteConnexion $requete): JsonResponse
    {
        $valide = $requete->validated();

        $resultat = $this->authService->connecter(
            email: $valide['email'],
            motDePasse: $valide['mot_de_passe'],
            nomAppareil: $valide['nom_appareil'] ?? 'flutter-app',
        );

        return response()->json([
            'succes' => true,
            'message' => 'Connexion réussie.',
            'donnees' => [
                'token' => $resultat['token'],
                'type_token' => $resultat['type_token'],
                // CORRECTIF I-03 : sérialisation avec URL absolue
                'utilisateur' => $this->serializeUtilisateur($resultat['utilisateur']),
            ],
        ]);
    }

    // POST /api/auth/deconnexion
    public function deconnexion(Request $requete): JsonResponse
    {
        $this->authService->deconnecter($requete->user());

        return response()->json([
            'succes' => true,
            'message' => 'Déconnexion réussie.',
        ]);
    }

    // POST /api/auth/mot-de-passe-oublie
    public function motDePasseOublie(RequeteMotDePasseOublie $requete): JsonResponse
    {
        $this->authService->demanderReinitialisation($requete->validated()['email']);

        return response()->json([
            'succes' => true,
            'message' => 'Si cette adresse email existe, un lien de réinitialisation vous a été envoyé.',
        ]);
    }

    // POST /api/auth/reinitialiser-mot-de-passe
    public function reinitialiserMotDePasse(RequeteReinitialiserMotDePasse $requete): JsonResponse
    {
        $valide = $requete->validated();

        $this->authService->reinitialiserMotDePasse(
            email: $valide['email'],
            token: $valide['token'],
            nouveauMdp: $valide['mot_de_passe'],
        );

        return response()->json([
            'succes' => true,
            'message' => 'Mot de passe réinitialisé avec succès. Veuillez vous reconnecter.',
        ]);
    }

    // POST /api/auth/changer-mot-de-passe
    public function changerMotDePasse(RequeteChangerMotDePasse $requete): JsonResponse
    {
        $valide = $requete->validated();

        $this->authService->changerMotDePasse(
            utilisateur: $requete->user(),
            ancienMdp: $valide['ancien_mot_de_passe'],
            nouveauMdp: $valide['nouveau_mot_de_passe'],
        );

        return response()->json([
            'succes' => true,
            'message' => 'Mot de passe modifié avec succès.',
        ]);
    }

    // GET /api/auth/moi
    public function moi(Request $requete): JsonResponse
    {
        $utilisateur = $requete->user()->load('profilMedical');

        return response()->json([
            'succes' => true,
            'donnees' => [
                // CORRECTIF I-03 : URL absolue pour photo_profil
                'utilisateur' => $this->serializeUtilisateur($utilisateur),
            ],
        ]);
    }

    // GET /api/auth/verifier-email/{id}/{hash}
    public function verifierEmail(Request $requete, string $id, string $hash): JsonResponse
    {
        $utilisateur = Utilisateur::findOrFail($id);

        if (! $requete->hasValidSignature() || ! hash_equals(sha1($utilisateur->getEmailForVerification()), $hash)) {
            return response()->json([
                'succes' => false,
                'message' => 'Le lien de vérification est invalide ou expiré.',
            ], 422);
        }

        $this->authService->verifierEmail($utilisateur);

        return response()->json([
            'succes' => true,
            'message' => 'Email vérifié. Votre compte est maintenant actif.',
        ]);
    }

    // POST /api/auth/renvoyer-verification
    public function renvoyerVerification(Request $requete): JsonResponse
    {
        $this->authService->renvoyerEmailVerification($requete->user());

        return response()->json([
            'succes' => true,
            'message' => 'Email de vérification renvoyé.',
        ]);
    }

    // ─────────────────────────────────────────────────────────────────────
    // HELPER PRIVÉ
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Sérialise un utilisateur en tableau JSON.
     *
     * CORRECTIF I-03 : photo_profil est transformée en URL absolue.
     * Si la valeur est déjà une URL complète (commençant par http),
     * elle est retournée telle quelle.
     * Sinon, on la préfixe avec asset('storage/').
     *
     * @param  mixed  $utilisateur  Modèle Utilisateur ou tableau
     * @return array|mixed
     */
    private function serializeUtilisateur(mixed $utilisateur): mixed
    {
        if (! $utilisateur) {
            return $utilisateur;
        }

        // Si c'est un modèle Eloquent, on le convertit en tableau
        $data = is_array($utilisateur) ? $utilisateur : $utilisateur->toArray();

        // Transformation de photo_profil en URL absolue
        if (! empty($data['photo_profil'])) {
            $photo = $data['photo_profil'];
            // Vérifier si c'est déjà une URL absolue
            if (! str_starts_with($photo, 'http://') && ! str_starts_with($photo, 'https://')) {
                $data['photo_profil'] = asset('storage/'.ltrim($photo, '/'));
            }
        }

        return $data;
    }
}
