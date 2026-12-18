<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        // Supprimer la contrainte de vérification (check constraint) sur la colonne 'source'
        // pour permettre l'utilisation des nouvelles valeurs de l'enum SourceMesure
        DB::statement('ALTER TABLE parametres_vitaux DROP CONSTRAINT IF EXISTS parametres_vitaux_source_check');

        // On modifie la colonne pour être une string (varchar) classique au niveau de Laravel
        Schema::table('parametres_vitaux', function (Blueprint $table) {
            $table->string('source', 50)->default('saisie_manuelle')->change();
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::table('parametres_vitaux', function (Blueprint $table) {
            // Revenir à l'état initial (ceci pourrait échouer si des données incompatibles existent)
            // $table->enum('source', ['manuelle', 'smartwatch', 'capteur'])->default('manuelle')->change();
        });
    }
};
