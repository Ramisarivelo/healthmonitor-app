<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        Schema::table('utilisateurs', function (Blueprint $table) {
            if (! Schema::hasColumn('utilisateurs', 'fcm_token')) {
                $table->string('fcm_token', 255)->nullable()->comment('Token FCM pour notifications push');
            }
            if (! Schema::hasColumn('utilisateurs', 'fcm_platform')) {
                $table->string('fcm_platform', 20)->nullable()->comment('android, ios, web');
            }
            if (! Schema::hasColumn('utilisateurs', 'fcm_updated_a')) {
                $table->timestamp('fcm_updated_a')->nullable()->comment('Dernière mise à jour du token');
            }
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::table('utilisateurs', function (Blueprint $table) {
            $table->dropColumn(['fcm_token', 'fcm_platform', 'fcm_updated_a']);
        });
    }
};
