<?php

// database/migrations/2026_06_29_000006_seed_configurations_notification.php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

return new class extends Migration
{
    public function up(): void
    {
        // Insertion d'une configuration par défaut si aucune n'existe
        DB::table('configurations_notification')->insertOrIgnore([
            'id' => DB::raw('gen_random_uuid()'),
            'cle' => 'default_notification_config',
            'valeur' => json_encode(['default' => true]),
            'email_active' => true,
            'sms_active' => false,
            'push_active' => true,
            'seuil_warning' => 1,
            'seuil_urgent' => 2,
            'seuil_critique' => 3,
            'delai_rappel_minutes' => 15,
            'actif' => true,
            'created_at' => now(),
            'updated_at' => now(),
        ]);
    }

    public function down(): void
    {
        // Pas de rollback pour ne pas supprimer la configuration
    }
};
