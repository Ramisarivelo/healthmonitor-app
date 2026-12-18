<?php

namespace Tests\Feature;

use App\Models\MesureVitale;
use App\Models\RequeteApi;
use App\Models\Utilisateur;
use App\Notifications\EmailVerificationNotification;
use Illuminate\Foundation\Testing\DatabaseTransactions;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Notification;
use Illuminate\Support\Str;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class ApiTest extends TestCase
{
    use DatabaseTransactions;

    protected function setUp(): void
    {
        parent::setUp();
        $this->assertSame('healthmonitor_test', DB::connection()->getDatabaseName());
        Notification::fake();
    }

    public function test_service_and_private_routes(): void
    {
        $this->getJson('/')->assertOk()->assertJsonPath('service', 'HealthMonitor API');
        $this->getJson('/up')->assertOk();
        $this->getJson('/api/auth/moi')->assertUnauthorized();
        $this->getJson('/api/auth/moi?secret=must-not-be-logged')->assertUnauthorized();
        $this->postJson('/api/auth/connexion', [])->assertUnprocessable();
    }

    public function test_public_registration_cannot_elevate_privileges(): void
    {
        foreach (['admin', 'medecin'] as $role) {
            $this->postJson('/api/auth/inscription', ['role' => $role])
                ->assertUnprocessable()->assertJsonValidationErrors('role', 'erreurs');
        }
    }

    public function test_registration_verification_login_and_logout(): void
    {
        $email = bin2hex(random_bytes(8)).'@example.test';
        $password = bin2hex(random_bytes(13)).'aZ!7';
        $data = ['nom' => 'Test', 'prenom' => 'Compte', 'email' => $email, 'mot_de_passe' => $password];
        $this->postJson('/api/auth/inscription', [...$data, 'mot_de_passe_confirmation' => $password])
            ->assertCreated()->assertJsonPath('donnees.utilisateur.role', 'patient');
        $user = Utilisateur::where('email', $email)->sole();
        $this->assertFalse($user->emailEstVerifie());
        $this->assertTrue(password_verify($password, $user->mot_de_passe));
        $this->assertSame(0, $user->tokens()->count());

        // Exercise the signed link from the notification without sending an email.
        $mail = Notification::sent($user, EmailVerificationNotification::class)->sole()->toMail($user);
        $link = $mail->viewData['verificationUrl'];
        $this->getJson($link.'&modified=1')->assertForbidden();
        $this->assertFalse($user->refresh()->emailEstVerifie());
        $this->getJson($link)->assertOk()->assertJsonPath('succes', true);
        $this->assertTrue($user->refresh()->emailEstVerifie());
        $login = $this->postJson('/api/auth/connexion', $data)->assertOk();
        $token = $login->json('donnees.token');
        $this->assertNotEmpty($token);
        $this->withToken($token)->getJson('/api/auth/moi?test=must-not-be-logged')->assertOk();
        $log = RequeteApi::where('url', 'api/auth/moi')->firstOrFail();
        $this->assertNull($log->parametres);
        $this->assertStringNotContainsString('must-not-be-logged', $log->url);
        $this->withToken($token)->postJson('/api/auth/deconnexion')->assertSuccessful();
        $this->assertSame(0, $user->tokens()->count());
        $audit = DB::table('journal_audits')->where('enregistrement_id', $user->id)->get();
        $this->assertNotEmpty($audit);
        foreach ([$email, $user->mot_de_passe, $token, $password] as $sensitive) {
            $this->assertStringNotContainsString($sensitive, $audit->toJson());
        }
    }

    public function test_readings_are_limited_to_the_patient_and_assigned_doctor(): void
    {
        $create = fn (string $role) => Utilisateur::create([
            'nom' => 'Test', 'prenom' => 'Compte', 'role' => $role,
            'email' => bin2hex(random_bytes(8)).'@example.test',
            'mot_de_passe' => bin2hex(random_bytes(16)), 'statut' => 'actif', 'email_verifie_a' => now(),
        ]);
        $owner = $create('patient');
        $other = $create('patient');
        $doctor = $create('medecin');
        $url = '/api/parametres-vitaux';
        $history = $url.'?patient_id='.$owner->id;
        $reading = ['type' => 'frequence_cardiaque', 'valeur_primaire' => 72];

        Sanctum::actingAs($owner);
        $this->postJson($url, ['type' => 'frequence_cardiaque'])->assertUnprocessable();
        $id = $this->postJson($url, $reading)->assertCreated()->json('donnees.mesure.id');
        $this->assertNotEmpty($id);
        $this->assertTrue(Str::isUuid($id), get_debug_type($id).' '.strlen((string) $id));
        $this->assertNotNull(MesureVitale::find($id));
        $audit = DB::table('journal_audits')->where('enregistrement_id', $id)->firstOrFail();
        $this->assertNull($audit->nouvelles_valeurs);
        $this->assertNull($audit->anciennes_valeurs);
        $this->getJson($url.'/'.$id)->assertOk()
            ->assertJsonPath('donnees.mesure.type.valeur', 'frequence_cardiaque')
            ->assertJsonPath('donnees.mesure.valeur_primaire', 72);
        $this->getJson($url)->assertOk()->assertJsonPath('donnees.0.id', $id);

        $this->postJson($url, ['type' => 'tension_arterielle', 'valeur_primaire' => 120,
            'valeur_secondaire' => 80])->assertCreated()->assertJsonPath('donnees.mesure.valeur_secondaire', 80);
        $outlier = $this->postJson($url, ['type' => 'frequence_cardiaque', 'valeur_primaire' => 170])
            ->assertCreated()->assertJsonPath('donnees.mesure.niveau_alerte.est_alerte', true);
        $this->assertNotEmpty($outlier->json('donnees.alerte.id'));
        $this->getJson($url.'/'.$outlier->json('donnees.mesure.id'))->assertOk()
            ->assertJsonPath('donnees.mesure.alerte.id', $outlier->json('donnees.alerte.id'));

        Sanctum::actingAs($other);
        $this->getJson($url.'/'.$id)->assertForbidden();
        $this->getJson($history)->assertForbidden();
        $this->deleteJson($url.'/'.$id)->assertForbidden();
        $this->postJson($history, $reading)->assertForbidden();

        Sanctum::actingAs($doctor);
        $this->getJson($history)->assertForbidden();
        $this->postJson($history, $reading)->assertForbidden();
        $owner->medecins()->attach($doctor->id, ['actif' => true]);
        $this->getJson($history)->assertOk()->assertJsonCount(3, 'donnees');
        $this->getJson($url.'/'.$id)->assertOk()
            ->assertJsonPath('donnees.mesure.type.valeur', 'frequence_cardiaque')
            ->assertJsonPath('donnees.mesure.valeur_primaire', 72);
        $owner->medecins()->updateExistingPivot($doctor->id, ['actif' => false]);
        $this->getJson($history)->assertForbidden();
    }

    public function test_api_routes_use_existing_controller_methods(): void
    {
        foreach (app('router')->getRoutes() as $route) {
            if (! str_starts_with($route->uri(), 'api/') || ! $route->getControllerClass()) {
                continue;
            }
            $this->assertTrue(is_callable([$route->getController(), $route->getActionMethod()]), $route->getActionName());
        }
    }
}
