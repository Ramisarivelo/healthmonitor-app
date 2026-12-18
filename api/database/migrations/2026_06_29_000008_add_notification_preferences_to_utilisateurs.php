<?php

// database/migrations/2026_06_29_000008_add_notification_preferences_to_utilisateurs.php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('utilisateurs', function (Blueprint $table) {
            if (! Schema::hasColumn('utilisateurs', 'notif_email')) {
                $table->boolean('notif_email')->default(true);
            }
            if (! Schema::hasColumn('utilisateurs', 'notif_sms')) {
                $table->boolean('notif_sms')->default(false);
            }
            if (! Schema::hasColumn('utilisateurs', 'notif_push')) {
                $table->boolean('notif_push')->default(true);
            }
            if (! Schema::hasColumn('utilisateurs', 'notif_alertes_critiques')) {
                $table->boolean('notif_alertes_critiques')->default(true);
            }
            if (! Schema::hasColumn('utilisateurs', 'notif_alertes_urgentes')) {
                $table->boolean('notif_alertes_urgentes')->default(true);
            }
            if (! Schema::hasColumn('utilisateurs', 'notif_avertissements')) {
                $table->boolean('notif_avertissements')->default(true);
            }
            if (! Schema::hasColumn('utilisateurs', 'notif_resumes_quotidiens')) {
                $table->boolean('notif_resumes_quotidiens')->default(false);
            }
        });
    }

    public function down(): void
    {
        Schema::table('utilisateurs', function (Blueprint $table) {
            $table->dropColumn([
                'notif_email',
                'notif_sms',
                'notif_push',
                'notif_alertes_critiques',
                'notif_alertes_urgentes',
                'notif_avertissements',
                'notif_resumes_quotidiens',
            ]);
        });
    }
};
