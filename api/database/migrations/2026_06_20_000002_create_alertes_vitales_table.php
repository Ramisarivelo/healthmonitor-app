<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('alertes_vitales', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->uuid('patient_id');
            $table->uuid('mesure_vitale_id')->nullable();
            $table->string('type_parametre');
            $table->decimal('valeur_mesure', 8, 3);
            $table->string('niveau');
            $table->decimal('seuil_min', 8, 3);
            $table->decimal('seuil_max', 8, 3);
            $table->string('statut')->default('declenchee');
            $table->text('message_alerte')->nullable();
            $table->boolean('notifie_patient')->default(false);
            $table->boolean('notifie_medecin')->default(false);
            $table->boolean('notifie_famille')->default(false);
            $table->text('notes_traitement')->nullable();
            $table->timestamp('vue_a')->nullable();
            $table->timestamp('traitee_a')->nullable();
            $table->timestamps();

            $table->foreign('patient_id')
                ->references('id')->on('utilisateurs')
                ->onDelete('cascade');

            $table->foreign('mesure_vitale_id')
                ->references('id')->on('mesures_vitales')
                ->onDelete('set null');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('alertes_vitales');
    }
};
