<?php

namespace App\Services;

use App\Enums\CanalNotification;
use App\Models\ConfigurationNotification;
use App\Models\HistoriqueNotification;
use App\Models\Utilisateur;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Database\Eloquent\Collection;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Mail;
use Illuminate\Support\Facades\Str;
use Kreait\Firebase\Factory;
use Kreait\Firebase\Messaging\CloudMessage;
use Kreait\Firebase\Messaging\Notification;

/**
 * ============================================================
 * NotificationService — Module F
 * ============================================================
 *
 * Gestion des notifications multicanal :
 *   - Push FCM (Firebase Cloud Messaging) HTTP v1
 *   - SMS via Twilio
 *   - Email
 *   - Notification in-app (historique)
 *
 * CORRECTIF B-07 : Migration vers FCM HTTP v1
 *   Utilisation du SDK officiel Kreait/Firebase-PHP avec
 *   authentification par compte de service JSON.
 *
 * NOUVELLES MÉTHODES : Notifications pour la messagerie
 *   - notifierNouveauMessage : Notification de nouveau message
 */
class NotificationService
{
    // ─────────────────────────────────────────────────────────────────────
    // Historique des notifications
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Retourne l'historique paginé des notifications d'un utilisateur.
     */
    public function historique(
        string $utilisateurId,
        int $parPage = 20,
        ?string $canal = null
    ): LengthAwarePaginator {

        $query = HistoriqueNotification::where('destinataire_id', $utilisateurId)
            ->orderBy('created_at', 'desc');

        if ($canal) {
            $query->where('canal', $canal);
        }

        return $query->paginate($parPage);
    }

    // ─────────────────────────────────────────────────────────────────────
    // Notifications non lues
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Retourne les notifications non lues et leur comptage.
     *
     * @return array { notifications: [...], compteur: int }
     */
    public function nonLues(string $utilisateurId): array
    {
        $notifications = HistoriqueNotification::where('destinataire_id', $utilisateurId)
            ->whereNull('lu_a')
            ->orderBy('created_at', 'desc')
            ->limit(50)
            ->get();

        return [
            'notifications' => $notifications,
            'compteur' => $notifications->count(),
        ];
    }

    // ─────────────────────────────────────────────────────────────────────
    // Marquage lu/non-lu
    // ─────────────────────────────────────────────────────────────────────

    public function marquerLue(string $utilisateurId, string $notificationId): void
    {
        HistoriqueNotification::where('id', $notificationId)
            ->where('destinataire_id', $utilisateurId)
            ->update(['lu_a' => now()]);
    }

    public function toutMarquerLu(string $utilisateurId): int
    {
        return HistoriqueNotification::where('destinataire_id', $utilisateurId)
            ->whereNull('lu_a')
            ->update(['lu_a' => now()]);
    }

    // ─────────────────────────────────────────────────────────────────────
    // Suppression
    // ─────────────────────────────────────────────────────────────────────

    public function supprimer(string $utilisateurId, string $notificationId): void
    {
        HistoriqueNotification::where('id', $notificationId)
            ->where('destinataire_id', $utilisateurId)
            ->delete();
    }

    // ─────────────────────────────────────────────────────────────────────
    // Token FCM
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Enregistre ou met à jour le token FCM de l'appareil Flutter.
     */
    public function enregistrerTokenFcm(
        string $utilisateurId,
        string $token,
        string $plateforme = 'android'
    ): void {
        Utilisateur::where('id', $utilisateurId)->update([
            'fcm_token' => $token,
            'fcm_platform' => $plateforme,
            'fcm_updated_a' => now(),
        ]);
    }

    // ─────────────────────────────────────────────────────────────────────
    // Configuration notifications (utilisateur)
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Retourne la configuration de notifications d'un utilisateur.
     * Crée une configuration par défaut si elle n'existe pas encore.
     */
    public function obtenirConfiguration(string $utilisateurId): ConfigurationNotification
    {
        return ConfigurationNotification::firstOrCreate(
            ['utilisateur_id' => $utilisateurId],
            [
                'push_active' => true,
                'email_active' => true,
                'sms_active' => false,
            ]
        );
    }

    /**
     * Met à jour la configuration de notifications d'un utilisateur.
     *
     * @param  array  $donnees  Champs à mettre à jour
     */
    public function mettreAJourConfiguration(string $utilisateurId, array $donnees): ConfigurationNotification
    {
        $config = $this->obtenirConfiguration($utilisateurId);
        $config->update($donnees);

        return $config->fresh();
    }

    // ─────────────────────────────────────────────────────────────────────
    // Enregistrement dans l'historique (in-app)
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Enregistre une notification dans l'historique.
     */
    public function enregistrerHistorique(
        string $utilisateurId,
        string $titre,
        string $corps,
        CanalNotification $canal,
        ?string $alerteId = null,
        bool $succes = true
    ): HistoriqueNotification {

        return HistoriqueNotification::create([
            'destinataire_id' => $utilisateurId,
            'alerte_id' => $alerteId,
            'canal' => $canal->value,
            'titre' => $titre,
            'contenu' => $corps,
            'statut' => $succes ? 'envoye' : 'echec',
            'envoye_a' => now(),
        ]);
    }

    // ─────────────────────────────────────────────────────────────────────
    // Envoi FCM Push - Version HTTP v1 avec SDK officiel
    // CORRECTIF B-07 : Migration vers FCM HTTP v1
    // Utilise le SDK Kreait/Firebase-PHP avec authentification OAuth2
    // via compte de service JSON
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Envoie une notification push FCM via l'API HTTP v1.
     *
     * @param  string  $fcmToken  Token FCM de l'appareil
     * @param  array  $donnees  Données supplémentaires (deeplink, alerteId…)
     */
    public function envoyerPushFcm(
        string $fcmToken,
        string $titre,
        string $corps,
        array $donnees = []
    ): bool {

        if (empty($fcmToken)) {
            Log::warning('[FCM] Token manquant');

            return false;
        }

        try {
            $credentials = config('services.fcm.credentials');
            if (! is_string($credentials) || $credentials === '' || ! is_readable($credentials)) {
                return false;
            }
            $factory = (new Factory)->withServiceAccount($credentials);

            $messaging = $factory->createMessaging();

            // Construction du message
            $message = CloudMessage::withTarget(
                'token',
                $fcmToken
            )
                ->withNotification(
                    Notification::create(
                        $titre,
                        $corps
                    )
                )
                ->withData(
                    array_map('strval', $donnees)
                );

            // Envoi
            $messaging->send($message);

            return true;
        } catch (\Throwable $e) {
            Log::warning('[FCM] Échec de l’envoi', ['exception' => $e::class]);

            return false;
        }
    }

    /**
     * Teste l'envoi via un canal donné.
     *
     * @param  string  $canal  'push' | 'email' | 'sms'
     * @param  string  $cible  Email, numéro ou token FCM
     * @return array ['succes' => bool, 'message' => string]
     */
    public function testerCanal(string $canal, string $cible): array
    {
        return match ($canal) {
            'email' => $this->testerEmail($cible),
            'sms' => $this->testerSms($cible),
            'push' => $this->testerPush($cible),
            default => throw new \InvalidArgumentException("Canal '{$canal}' invalide."),
        };
    }

    private function testerEmail(string $email): array
    {
        try {
            Mail::raw(
                'Ceci est un email de test du système HealthMonitor. '
                .'Si vous recevez ce message, la configuration SMTP est correcte.',
                fn ($message) => $message
                    ->to($email)
                    ->subject('[HealthMonitor] Test de notification')
            );

            return ['succes' => true, 'message' => 'Email de test envoyé à '.$email];
        } catch (\Throwable $e) {
            return ['succes' => false, 'message' => 'Erreur lors de l’envoi de l’e-mail.'];
        }
    }

    private function testerSms(string $telephone): array
    {
        return ['succes' => false, 'message' => 'Envoi de SMS non disponible dans cette version.'];
    }

    private function testerPush(string $fcmToken): array
    {
        if (empty($fcmToken) || strlen($fcmToken) < 20) {
            return ['succes' => false, 'message' => 'Token FCM invalide ou trop court.'];
        }
        $ok = $this->envoyerPushFcm(
            $fcmToken,
            '[HealthMonitor] Test Push',
            'Votre configuration FCM fonctionne correctement.',
            ['type' => 'test']
        );

        return $ok
            ? ['succes' => true, 'message' => 'Notification push envoyée avec succès.']
            : ['succes' => false, 'message' => 'Échec de l\'envoi push. Vérifiez la configuration Firebase.'];
    }

    // ─────────────────────────────────────────────────────────────────────────────
    // NOUVELLES MÉTHODES POUR LA MESSAGERIE
    // ─────────────────────────────────────────────────────────────────────────────

    /**
     * Envoie une notification de nouveau message à un utilisateur.
     */
    public function notifierNouveauMessage(
        string $destinataireId,
        string $expediteurNom,
        string $contenu,
        string $conversationId,
        string $messageId
    ): bool {
        try {
            $destinataire = Utilisateur::find($destinataireId);
            if (! $destinataire) {
                Log::warning('[NotificationService] '.__FUNCTION__);

                return false;
            }

            $titre = "📩 Nouveau message de {$expediteurNom}";
            $corps = Str::limit($contenu, 100);

            // Notification in-app
            $this->enregistrerHistorique(
                $destinataireId,
                $titre,
                $corps,
                CanalNotification::IN_APP,
                null,
                true
            );

            // Notification push (si configuration le permet)
            $config = $this->obtenirConfiguration($destinataireId);
            if ($config->push_active && ! empty($destinataire->fcm_token)) {
                $pushEnvoye = $this->envoyerPushFcm(
                    $destinataire->fcm_token,
                    $titre,
                    $corps,
                    [
                        'type' => 'nouveau_message',
                        'conversation_id' => $conversationId,
                        'message_id' => $messageId,
                        'expediteur_nom' => $expediteurNom,
                        'click_action' => 'FLUTTER_NOTIFICATION_CLICK',
                        'screen' => 'conversation',
                    ]
                );

                if (! $pushEnvoye) {
                    Log::warning('[NotificationService] '.__FUNCTION__);
                }
            }

            // Notification email (si configuré)
            if ($config->email_active) {
                $this->notifierNouveauMessageParEmail(
                    $destinataire,
                    $expediteurNom,
                    $contenu,
                    $conversationId
                );
            }

            return true;

        } catch (\Throwable $e) {
            Log::error('[NotificationService] '.__FUNCTION__, ['exception' => $e::class]);

            return false;
        }
    }

    /**
     * Envoie une notification par email pour un nouveau message.
     */
    private function notifierNouveauMessageParEmail(
        Utilisateur $destinataire,
        string $expediteurNom,
        string $contenu,
        string $conversationId
    ): bool {
        try {
            $url = config('app.frontend_url')."/conversation/{$conversationId}";

            Mail::send('emails.nouveau_message', [
                'destinataire' => $destinataire,
                'expediteurNom' => $expediteurNom,
                'contenu' => $contenu,
                'url' => $url,
            ], function ($message) use ($destinataire, $expediteurNom) {
                $message->to($destinataire->email)
                    ->subject("📩 Nouveau message de {$expediteurNom}");
            });

            return true;

        } catch (\Throwable $e) {
            Log::error('[NotificationService] '.__FUNCTION__, ['exception' => $e::class]);

            return false;
        }
    }

    /**
     * Envoie une notification groupée pour plusieurs messages.
     * Utile pour les conversations de groupe.
     *
     * @return array ['succes' => int, 'echec' => int]
     */
    public function notifierNouveauMessageGroup(
        array $destinatairesIds,
        string $expediteurNom,
        string $contenu,
        string $conversationId,
        string $messageId
    ): array {
        $succes = 0;
        $echec = 0;

        foreach ($destinatairesIds as $destinataireId) {
            $result = $this->notifierNouveauMessage(
                $destinataireId,
                $expediteurNom,
                $contenu,
                $conversationId,
                $messageId
            );

            if ($result) {
                $succes++;
            } else {
                $echec++;
            }
        }

        return [
            'succes' => $succes,
            'echec' => $echec,
        ];
    }

    /**
     * Marque une notification comme lue pour un message spécifique.
     */
    public function marquerMessageLu(string $utilisateurId, string $messageId): bool
    {
        try {
            $updated = HistoriqueNotification::where('destinataire_id', $utilisateurId)
                ->whereJsonContains('donnees', ['message_id' => $messageId])
                ->orWhere('message_id', $messageId)
                ->update(['lu_a' => now()]);

            return $updated > 0;

        } catch (\Throwable $e) {
            Log::error('[NotificationService] '.__FUNCTION__, ['exception' => $e::class]);

            return false;
        }
    }

    /**
     * Récupère les notifications non lues pour les messages.
     *
     * @return Collection
     */
    public function getNotificationsMessagesNonLues(string $utilisateurId, int $limit = 20)
    {
        return HistoriqueNotification::where('destinataire_id', $utilisateurId)
            ->whereNull('lu_a')
            ->whereJsonContains('donnees', ['type' => 'nouveau_message'])
            ->orderBy('created_at', 'desc')
            ->limit($limit)
            ->get();
    }
}
