<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\ConfigurationNotification;
use App\Services\NotificationService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/**
 * ============================================================
 * NotificationController — Module F : Notifications
 * ============================================================
 *
 * Gestion des notifications utilisateur, configuration,
 * enregistrement des tokens FCM, etc.
 *
 * ✅ CORRECTION BUG-FL-07 : Persistance des préférences de notification
 * via les colonnes dédiées dans la table utilisateurs.
 */
class NotificationController extends Controller
{
    public function __construct(
        private readonly NotificationService $notificationService
    ) {}

    // GET /api/notifications/historique/{id}
    public function historiqueUtilisateur(Request $requete, string $id): JsonResponse
    {
        $parPage = (int) $requete->get('par_page', 20);
        $canal = $requete->get('canal');

        $notifications = $this->notificationService->historique($id, $parPage, $canal);

        return response()->json([
            'succes' => true,
            'donnees' => $notifications->items(),
            'meta' => [
                'page_courante' => $notifications->currentPage(),
                'total' => $notifications->total(),
                'par_page' => $notifications->perPage(),
                'derniere_page' => $notifications->lastPage(),
            ],
        ]);
    }

    // GET /api/notifications/non-lues
    public function nonLues(Request $requete): JsonResponse
    {
        $user = $requete->user();
        $donnees = $this->notificationService->nonLues($user->id);

        return response()->json([
            'succes' => true,
            'donnees' => $donnees,
        ]);
    }

    // PUT /api/notifications/{id}/marquer-lue
    public function marquerLue(Request $requete, string $id): JsonResponse
    {
        $this->notificationService->marquerLue($requete->user()->id, $id);

        return response()->json([
            'succes' => true,
            'message' => 'Notification marquée comme lue.',
        ]);
    }

    // POST /api/notifications/tout-lire
    public function toutMarquerLu(Request $requete): JsonResponse
    {
        $count = $this->notificationService->toutMarquerLu($requete->user()->id);

        return response()->json([
            'succes' => true,
            'message' => "{$count} notification(s) marquée(s) comme lue(s).",
        ]);
    }

    // DELETE /api/notifications/{id}
    public function supprimer(Request $requete, string $id): JsonResponse
    {
        $this->notificationService->supprimer($requete->user()->id, $id);

        return response()->json([
            'succes' => true,
            'message' => 'Notification supprimée.',
        ]);
    }

    // POST /api/notifications/token-fcm
    public function enregistrerTokenFcm(Request $requete): JsonResponse
    {
        $requete->validate([
            'token' => ['required', 'string', 'max:255'],
            'plateforme' => ['nullable', 'string', 'in:android,ios,web'],
        ]);

        $this->notificationService->enregistrerTokenFcm(
            $requete->user()->id,
            $requete->get('token'),
            $requete->get('plateforme', 'android')
        );

        return response()->json([
            'succes' => true,
            'message' => 'Token FCM enregistré.',
        ]);
    }

    // GET /api/notifications/configuration
    public function configuration(Request $requete): JsonResponse
    {
        $user = $requete->user();
        $config = ConfigurationNotification::configurationActive();

        // Préférences de l'utilisateur (avec fallback)
        $prefsUtilisateur = [
            'email_active' => $user->notif_email ?? $config->email_active,
            'sms_active' => $user->notif_sms ?? $config->sms_active,
            'push_active' => $user->notif_push ?? $config->push_active,
            'recevoir_alertes_critiques' => $user->notif_alertes_critiques ?? true,
            'recevoir_alertes_urgentes' => $user->notif_alertes_urgentes ?? true,
            'recevoir_avertissements' => $user->notif_avertissements ?? true,
            'recevoir_resumes_quotidiens' => $user->notif_resumes_quotidiens ?? false,
        ];

        return response()->json([
            'succes' => true,
            'donnees' => [
                'configuration' => $prefsUtilisateur,
                'canaux_disponibles' => [
                    'email' => $config->email_active,
                    'sms' => $config->sms_active,
                    'push' => $config->push_active,
                ],
                'utilisateur' => [
                    'id' => $user->id,
                    'role' => $user->role->value,
                    'email' => $user->email,
                    'telephone' => $user->telephone,
                ],
            ],
        ]);
    }

    /**
     * ✅ CORRECTION BUG-FL-07 : Persistance réelle des préférences.
     * Met à jour les colonnes de notification sur l'utilisateur.
     */
    public function mettreAJourConfiguration(Request $requete): JsonResponse
    {
        $valide = $requete->validate([
            'email_active' => ['sometimes', 'boolean'],
            'sms_active' => ['sometimes', 'boolean'],
            'push_active' => ['sometimes', 'boolean'],
            'recevoir_alertes_critiques' => ['sometimes', 'boolean'],
            'recevoir_alertes_urgentes' => ['sometimes', 'boolean'],
            'recevoir_avertissements' => ['sometimes', 'boolean'],
            'recevoir_resumes_quotidiens' => ['sometimes', 'boolean'],
        ]);

        $user = $requete->user();

        // Mapper les champs de la requête vers les colonnes de l'utilisateur
        $mapping = [
            'email_active' => 'notif_email',
            'sms_active' => 'notif_sms',
            'push_active' => 'notif_push',
            'recevoir_alertes_critiques' => 'notif_alertes_critiques',
            'recevoir_alertes_urgentes' => 'notif_alertes_urgentes',
            'recevoir_avertissements' => 'notif_avertissements',
            'recevoir_resumes_quotidiens' => 'notif_resumes_quotidiens',
        ];

        $updateData = [];
        foreach ($valide as $key => $value) {
            if (isset($mapping[$key])) {
                $updateData[$mapping[$key]] = $value;
            }
        }

        if (! empty($updateData)) {
            $user->update($updateData);
        }

        // Recharger les préférences mises à jour
        $prefs = $this->configuration($requete)->getData(true)['donnees']['configuration'];

        return response()->json([
            'succes' => true,
            'message' => 'Préférences de notification mises à jour.',
            'donnees' => ['configuration' => $prefs],
        ]);
    }

    // POST /api/notifications/tester-canal
    public function testerCanal(Request $requete): JsonResponse
    {
        $requete->validate([
            'canal' => ['required', 'string', 'in:push,email,sms'],
            'cible' => ['required', 'string', 'max:255'],
        ]);

        try {
            $resultat = $this->notificationService->testerCanal(
                $requete->get('canal'),
                $requete->get('cible')
            );

            return response()->json([
                'succes' => $resultat['succes'],
                'message' => $resultat['message'] ?? 'Test envoyé avec succès.',
                'donnees' => $resultat,
            ]);
        } catch (\Throwable $e) {
            return response()->json([
                'succes' => false,
                'message' => 'Erreur lors du test.',
            ], 422);
        }
    }
}
