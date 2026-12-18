<?php

namespace App\Services\Admin;

use App\Enums\ActionJournal;
use App\Models\ConfigurationNotification;
use App\Models\Utilisateur;
use Illuminate\Support\Facades\Mail;

/**
 * ====================================================================
 * ServiceConfigurationNotification
 * ====================================================================
 *
 * Gère la configuration du système de notifications :
 *   - Activation / désactivation par canal
 *   - Paramètres SMTP, SMS, FCM
 *   - Délai de ré-escalade
 *   - Templates de messages
 *   - Test d'envoi par canal
 * ====================================================================
 */
class ServiceConfigurationNotification
{
    public function __construct(
        private readonly ServiceJournalisation $journalisation
    ) {}

    /**
     * Retourne la configuration de notification active.
     * Les credentials (SMTP, SMS, FCM) sont masqués dans la réponse.
     */
    public function obtenirConfiguration(): array
    {
        $config = ConfigurationNotification::courante();

        return [
            'id' => $config->id,
            'push_active' => $config->push_active,
            'sms_active' => $config->sms_active,
            'email_active' => $config->email_active,
            'delai_reescalade_min' => $config->delai_reescalade_min,
            'canaux_actifs' => $config->canauxActifs(),
            'templates' => $config->templates,
            // Les credentials sont masqués pour la sécurité
            'smtp_configure' => ! empty($config->getRawOriginal('config_smtp')),
            'sms_configure' => ! empty($config->getRawOriginal('config_sms')),
            'fcm_configure' => ! empty($config->getRawOriginal('config_fcm')),
            'mis_a_jour_le' => $config->updated_at?->toIso8601String(),
        ];
    }

    /**
     * Met à jour la configuration des notifications.
     *
     * @param  array  $donnees  Données validées par RequeteConfigurationNotification
     * @param  Utilisateur  $admin  L'admin qui effectue la modification
     * @return array La configuration mise à jour (credentials masqués)
     */
    public function mettreAJour(array $donnees, Utilisateur $admin): array
    {
        $config = ConfigurationNotification::courante();

        // Mise à jour sélective : on ne touche qu'aux champs fournis
        // Les credentials vides ne réinitialisent pas les existants
        $champs = [
            'push_active' => $donnees['push_active'] ?? $config->push_active,
            'sms_active' => $donnees['sms_active'] ?? $config->sms_active,
            'email_active' => $donnees['email_active'] ?? $config->email_active,
            'delai_reescalade_min' => $donnees['delai_reescalade_min'] ?? $config->delai_reescalade_min,
            'templates' => $donnees['templates'] ?? $config->templates,
        ];

        // Mise à jour des credentials uniquement s'ils sont fournis
        if (! empty($donnees['config_smtp'])) {
            $champs['config_smtp'] = $donnees['config_smtp'];
        }
        if (! empty($donnees['config_sms'])) {
            $champs['config_sms'] = $donnees['config_sms'];
        }
        if (! empty($donnees['config_fcm'])) {
            $champs['config_fcm'] = $donnees['config_fcm'];
        }

        $config->update($champs);

        // Journalisation sans les credentials dans le contexte
        $this->journalisation->journaliser(
            ActionJournal::CONFIG_NOTIFICATION_MODIF,
            $admin->id,
            'Configuration notifications mise à jour.',
            [
                'canaux_actifs' => array_keys(array_filter([
                    'push' => $champs['push_active'],
                    'sms' => $champs['sms_active'],
                    'email' => $champs['email_active'],
                ])),
                'delai_reescalade' => $champs['delai_reescalade_min'],
            ]
        );

        return $this->obtenirConfiguration();
    }

    /**
     * Teste l'envoi d'une notification via un canal donné.
     * Permet à l'admin de vérifier que les credentials fonctionnent.
     *
     * @param  string  $canal  'push' | 'email' | 'sms'
     * @param  string  $cible  Email ou numéro de téléphone cible
     * @return array ['succes' => bool, 'message' => string]
     */
    public function testerCanal(string $canal, string $cible, Utilisateur $admin): array
    {
        $config = ConfigurationNotification::courante();

        try {
            match ($canal) {
                'email' => $this->testerEmail($cible, $config),
                'sms' => $this->testerSms($cible, $config),
                'push' => $this->testerPush($cible, $config),
                default => throw new \InvalidArgumentException("Canal '{$canal}' invalide."),
            };

            $this->journalisation->journaliser(
                ActionJournal::CONFIG_NOTIFICATION_MODIF,
                $admin->id,
                "Test de canal réussi : {$canal}"
            );

            return ['succes' => true, 'message' => "Notification test envoyée via {$canal}."];

        } catch (\Throwable $e) {
            return ['succes' => false, 'message' => 'Échec de la notification.'];
        }
    }

    // ──────────────────────────────────────────────────────────────────
    // Tests de canaux privés
    // ──────────────────────────────────────────────────────────────────

    private function testerEmail(string $email, ConfigurationNotification $config): void
    {
        if (! $config->email_active) {
            throw new \RuntimeException('Les notifications email sont désactivées.');
        }
        // Envoi d'un email de test via Laravel Mail
        Mail::raw(
            'Ceci est un email de test du système HealthMonitor.',
            fn ($message) => $message->to($email)->subject('[HealthMonitor] Test email')
        );
    }

    private function testerSms(string $telephone, ConfigurationNotification $config): void
    {
        if (! $config->sms_active) {
            throw new \RuntimeException('Les notifications SMS sont désactivées.');
        }
        // Ici : intégration Twilio/Vonage selon config_sms
        // Exemple : Twilio::message($telephone, '[HealthMonitor] Test SMS');
        throw new \RuntimeException('Intégration SMS à configurer dans config_sms.');
    }

    private function testerPush(string $token, ConfigurationNotification $config): void
    {
        if (! $config->push_active) {
            throw new \RuntimeException('Les notifications push sont désactivées.');
        }
        // Ici : intégration FCM selon config_fcm
        throw new \RuntimeException('Intégration FCM à configurer dans config_fcm.');
    }
}
