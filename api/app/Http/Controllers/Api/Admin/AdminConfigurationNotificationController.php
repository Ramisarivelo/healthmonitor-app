<?php

namespace App\Http\Controllers\Api\Admin;

use App\Http\Controllers\Controller;
use App\Models\ConfigurationNotification;
use App\Models\HistoriqueNotification;
use App\Services\NotificationService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/**
 * ============================================================
 * AdminConfigurationNotificationController
 * ============================================================
 *
 * Gestion de la configuration globale du système de notifications.
 * Accès exclusif admin.
 *
 * CORRECTIF C1/C2 : Ce contrôleur était vide ({}).
 * Le dashboard Flutter (admin) appelle :
 *   GET  /api/admin/notifications/configuration → 404 avant correctif
 *   POST /api/admin/notifications/tester-canal  → 404 avant correctif
 *
 * Routes (préfixe /api/admin/notifications) :
 *   GET  configuration          → afficher()
 *   PUT  configuration          → mettreAJour()
 *   POST tester-canal           → testerCanal()
 *   GET  historique             → historique()
 * ============================================================
 */
class AdminConfigurationNotificationController extends Controller
{
    public function __construct(
        private readonly NotificationService $notificationService
    ) {}

    // ─────────────────────────────────────────────────────────────────────
    // GET /api/admin/notifications/configuration
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Retourne la configuration active du système de notifications.
     *
     * CORRECTIF C1/C2 : Ce endpoint retournait 404 car le contrôleur était vide.
     */
    public function afficher(Request $requete): JsonResponse
    {
        $config = ConfigurationNotification::configurationActive();

        return response()->json([
            'succes' => true,
            'donnees' => [
                'configuration' => [
                    'id' => $config->id,
                    'email_active' => $config->email_active,
                    'sms_active' => $config->sms_active,
                    'push_active' => $config->push_active,
                    'seuil_warning' => $config->seuil_warning,
                    'seuil_urgent' => $config->seuil_urgent,
                    'seuil_critique' => $config->seuil_critique,
                    'delai_rappel_minutes' => $config->delai_rappel_minutes,
                    'max_alertes_par_heure' => $config->max_alertes_par_heure,
                    'actif' => $config->actif,
                    'metadata' => $config->metadata,
                    'mise_a_jour_le' => $config->updated_at?->toIso8601String(),
                ],
            ],
        ]);
    }

    // ─────────────────────────────────────────────────────────────────────
    // PUT /api/admin/notifications/configuration
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Met à jour la configuration des notifications.
     */
    public function mettreAJour(Request $requete): JsonResponse
    {
        $valide = $requete->validate([
            'email_active' => ['sometimes', 'boolean'],
            'sms_active' => ['sometimes', 'boolean'],
            'push_active' => ['sometimes', 'boolean'],
            'seuil_warning' => ['sometimes', 'integer', 'min:1'],
            'seuil_urgent' => ['sometimes', 'integer', 'min:1'],
            'seuil_critique' => ['sometimes', 'integer', 'min:1'],
            'delai_rappel_minutes' => ['sometimes', 'integer', 'min:1', 'max:1440'],
            'max_alertes_par_heure' => ['sometimes', 'integer', 'min:1', 'max:100'],
            'metadata' => ['sometimes', 'array'],
        ]);

        $config = ConfigurationNotification::configurationActive();
        $config->update($valide);

        return response()->json([
            'succes' => true,
            'message' => 'Configuration des notifications mise à jour.',
            'donnees' => [
                'configuration' => [
                    'id' => $config->fresh()->id,
                    'email_active' => $config->fresh()->email_active,
                    'sms_active' => $config->fresh()->sms_active,
                    'push_active' => $config->fresh()->push_active,
                    'seuil_warning' => $config->fresh()->seuil_warning,
                    'seuil_urgent' => $config->fresh()->seuil_urgent,
                    'seuil_critique' => $config->fresh()->seuil_critique,
                    'delai_rappel_minutes' => $config->fresh()->delai_rappel_minutes,
                    'max_alertes_par_heure' => $config->fresh()->max_alertes_par_heure,
                    'actif' => $config->fresh()->actif,
                ],
            ],
        ]);
    }

    // ─────────────────────────────────────────────────────────────────────
    // POST /api/admin/notifications/tester-canal
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Teste l'envoi d'une notification via un canal donné.
     * Permet à l'admin de vérifier que les credentials (SMTP, Twilio...) fonctionnent.
     *
     * CORRECTIF B3 : Ce endpoint est également appelé depuis le Dashboard médecin
     * via /api/notifications/tester-canal. La version admin est ici.
     *
     * Body : { "canal": "push|email|sms", "cible": "email@exemple.com|+261..." }
     */
    public function testerCanal(Request $requete): JsonResponse
    {
        $valide = $requete->validate([
            'canal' => ['required', 'string', 'in:push,email,sms'],
            'cible' => ['required', 'string', 'max:255'],
        ]);

        try {
            $resultat = $this->notificationService->testerCanal(
                $valide['canal'],
                $valide['cible']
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

    // ─────────────────────────────────────────────────────────────────────
    // GET /api/admin/notifications/historique
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Historique global de tous les envois de notifications (admin).
     * Paginé, filtrable par canal, type, date.
     */
    public function historique(Request $requete): JsonResponse
    {
        $parPage = (int) $requete->get('par_page', 20);
        $canal = $requete->get('canal');
        $typeNotif = $requete->get('type');
        $depuis = $requete->get('depuis'); // Date ISO8601

        $query = HistoriqueNotification::query()
            ->with(['utilisateur:id,nom,prenom,email'])
            ->orderBy('created_at', 'desc');

        if ($canal) {
            $query->where('canal', $canal);
        }

        if ($typeNotif) {
            $query->where('type', $typeNotif);
        }

        if ($depuis) {
            $query->where('created_at', '>=', $depuis);
        }

        $historique = $query->paginate($parPage);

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
}
