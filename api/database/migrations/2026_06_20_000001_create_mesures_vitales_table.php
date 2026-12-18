<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('mesures_vitales', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->uuid('patient_id');
            $table->foreign('patient_id')->references('id')->on('utilisateurs');
            $table->string('type_parametre');
            $table->float('valeur');
            $table->string('unite');
            $table->string('niveau_alerte')->default('normal');
            $table->string('source')->default('saisie_manuelle');
            $table->string('appareil_nom')->nullable();
            $table->string('appareil_id')->nullable();
            $table->timestamp('mesure_a');
            $table->text('notes')->nullable();
            $table->boolean('est_valide')->default(true);
            $table->json('metadata')->nullable();
            $table->uuid('saisie_par_id')->nullable();
            $table->foreign('saisie_par_id')->references('id')->on('utilisateurs');
            $table->timestamps();
            $table->softDeletes();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('mesures_vitales');
    }
};
