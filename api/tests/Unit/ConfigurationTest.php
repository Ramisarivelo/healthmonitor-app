<?php

namespace Tests\Unit;

use App\Models\Utilisateur;
use App\Services\NotificationService;
use Tests\TestCase;

class ConfigurationTest extends TestCase
{
    public function test_notification_is_disabled_without_server_credentials(): void
    {
        config(['services.fcm.credentials' => null]);
        $this->assertFalse(app(NotificationService::class)->envoyerPushFcm('test-only', 'Test', 'Test'));
    }

    public function test_sms_is_not_reported_as_delivered(): void
    {
        $result = app(NotificationService::class)->testerCanal('sms', '');
        $this->assertFalse($result['succes']);
    }

    public function test_user_serialization_excludes_private_fields(): void
    {
        $fields = ['mot_de_passe', 'secret_double_auth', 'remember_token', 'fcm_token', 'adresse_ip_derniere_connexion'];
        $user = (new Utilisateur)->setRawAttributes(array_fill_keys($fields, 'test-only'));
        $this->assertSame([], array_intersect_key($user->toArray(), array_flip($fields)));
    }
}
