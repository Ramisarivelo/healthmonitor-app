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
        Schema::table('profils_medicaux', function (Blueprint $table) {
            if (! Schema::hasColumn('profils_medicaux', 'profil_complet')) {
                $table->boolean('profil_complet')->default(false);
            }
            if (! Schema::hasColumn('profils_medicaux', 'date_naissance')) {
                $table->date('date_naissance')->nullable();
            }
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::table('profils_medicaux', function (Blueprint $table) {
            $table->dropColumn(['profil_complet']);
            // We only drop profil_complet, as date_naissance might have been there before
        });
    }
};
