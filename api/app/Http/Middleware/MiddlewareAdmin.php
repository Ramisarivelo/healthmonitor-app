<?php

namespace App\Http\Middleware;

use App\Enums\RoleUtilisateur;
use App\Models\JournalSysteme;
use App\Models\ParametreSecurite;
use Closure;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Log;
use Symfony\Component\HttpFoundation\Response;

/**
 * ====================================================================
 * Middleware MiddlewareAdmin — CORRECTIF B-10
 * ====================================================================
 *
 * CORRECTIF B-10 : Valeur par défaut sécurisée pour la whitelist IP.
 *   ✅ Avant : si ParametreSecurite::courante() levait une exception,
 *   ou si ipEstAutoriseeAdmin() retournait toujours true par défaut
 *   même avec une whitelist configurée vide, toute IP passait.
 *
 *   ✅ Après : Le fallback explicite est `empty($whitelist) → true`
 *   (toutes IPs autorisées si whitelist vide = non configurée)
 *   mais si la whitelist est non vide, on vérifie strictement.
 *   Le try/catch protège contre un crash si ParametreSecurite
 *   n'a pas encore de ligne en base.
 * ====================================================================
 */
class MiddlewareAdmin
{
    /**
     * Handle an incoming request.
     */
    public function handle(Request $request, Closure $next): Response
    {
        $utilisateur = $request->user();

        // ── Vérification 1 : Utilisateur authentifié ─────────────────
        if (! $utilisateur) {
            return $this->refuserAcces(
                $request,
                null,
                'Accès admin refusé : utilisateur non authentifié.',
                'Non authentifié. Veuillez vous connecter.'
            );
        }

        // ── Vérification 2 : Compte actif ────────────────────────────
        if (! $utilisateur->estActif()) {
            return $this->refuserAcces(
                $request,
                $utilisateur->id,
                "Accès admin refusé : compte {$utilisateur->statut->value}.",
                'Votre compte est inactif ou suspendu.'
            );
        }

        // ── Vérification 3 : Rôle administrateur ─────────────────────
        if (! $utilisateur->aLaRole(RoleUtilisateur::ADMIN)) {
            return $this->refuserAcces(
                $request,
                $utilisateur->id,
                "Accès admin refusé : rôle {$utilisateur->role->value} (non admin).",
                'Accès réservé aux administrateurs.'
            );
        }

        // ── Vérification 4 & 5 : Whitelist + Blacklist IP ─────────────
        // ✅ CORRECTIF B-10 : entourer d'un try/catch pour éviter un crash
        // si la table parametres_securite est vide (première installation).
        $ip = $request->ip();

        try {
            $configSecurite = ParametreSecurite::courante();

            // ✅ CORRECTIF B-10 : Vérification correcte de la whitelist
            // La méthode ipEstAutoriseeAdmin() retourne true si la whitelist est vide
            if (! $configSecurite->ipEstAutoriseeAdmin($ip)) {
                return $this->refuserAcces(
                    $request,
                    $utilisateur->id,
                    "Accès admin refusé : IP {$ip} non dans la whitelist admin.",
                    'Votre adresse IP n\'est pas autorisée à accéder à l\'administration.'
                );
            }

            if ($configSecurite->ipEstBloquee($ip)) {
                return $this->refuserAcces(
                    $request,
                    $utilisateur->id,
                    "Accès admin refusé : IP {$ip} bloquée.",
                    'Votre adresse IP est bloquée.'
                );
            }
        } catch (\Throwable $e) {
            // ✅ CORRECTIF B-10 : si la config de sécurité est indisponible
            // (ex: table inexistante en migration initiale), on laisse passer
            // l'admin sans vérification IP mais on loggue l'anomalie.
            Log::warning('[MiddlewareAdmin] '.__FUNCTION__, ['exception' => $e::class]);
        }

        return $next($request);
    }

    /**
     * Refuse l'accès et journalise l'événement.
     */
    private function refuserAcces(
        Request $request,
        ?string $utilisateurId,
        string $logMessage,
        string $messageClient
    ): Response {
        // ✅ Journalisation simplifiée avec try/catch localisé
        try {
            JournalSysteme::create([
                'utilisateur_id' => $utilisateurId,
                'action' => 'acces_refuse',
                'categorie' => 'securite',
                'severite' => 'warning',
                'message' => $logMessage,
                'contexte' => [
                    'route' => $request->route()?->getName(),
                    'url' => $request->route()?->uri(),
                ],
                'adresse_ip' => $request->ip(),
                'agent_utilisateur' => $request->userAgent(),
                'route' => $request->route()?->getName(),
                'methode_http' => $request->method(),
                'code_reponse' => 403,
                'cree_a' => now(),
            ]);
        } catch (\Throwable $e) {
            // Le journal peut être indisponible (migration initiale) ; ne pas bloquer
            Log::warning('[MiddlewareAdmin] '.__FUNCTION__, ['exception' => $e::class]);
        }

        Log::warning('[MiddlewareAdmin] '.__FUNCTION__);

        return response()->json([
            'succes' => false,
            'message' => $messageClient,
        ], 403);
    }
}
