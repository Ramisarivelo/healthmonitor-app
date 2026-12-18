<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('recommandations', function (Blueprint $table) {
            $table->uuid('id')->primary();

            // Références
            $table->uuid('patient_id');
            $table->foreign('patient_id')
                ->references('id')->on('utilisateurs')
                ->onDelete('cascade');

            $table->uuid('medecin_id');
            $table->foreign('medecin_id')
                ->references('id')->on('utilisateurs')
                ->onDelete('cascade');

            // Contenu
            $table->string('titre', 255);
            $table->text('description');

            // Type : medicament | examen | suivi | hygiene | alimentation | activite | autre
            $table->string('type')->default('autre');

            // Priorité : basse | normale | haute | urgente
            $table->string('priorite')->default('normale');

            // Statut : envoyee | vue | acceptee | refusee | realisee | expiree
            $table->string('statut')->default('envoyee');

            $table->date('date_recommandation')->nullable();
            $table->date('date_echeance')->nullable();

            $table->text('notes')->nullable();

            // Traçabilité
            $table->timestamp('vue_a')->nullable();
            $table->timestamp('acceptee_a')->nullable();
            $table->timestamp('refusee_a')->nullable();
            $table->timestamp('realisee_a')->nullable();
            $table->string('motif_refus')->nullable();

            $table->timestamps();
            $table->softDeletes();

            // Index
            $table->index(['patient_id', 'statut'], 'idx_reco_patient_statut');
            $table->index(['medecin_id', 'created_at'], 'idx_reco_medecin_date');
            $table->index(['date_echeance'], 'idx_reco_echeance');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('recommandations');
    }
};
