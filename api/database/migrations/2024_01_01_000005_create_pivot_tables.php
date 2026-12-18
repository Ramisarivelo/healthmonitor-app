<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * Migration : Tables pivot patient_medecin et patient_famille
 *
 * Ces tables gèrent les relations N-N entre :
 * - Patients ↔ Médecins
 * - Patients ↔ Famille/Proches
 */
return new class extends Migration
{
    public function up(): void
    {
        // ── Table pivot patient_medecin ────────────────────────────────────────
        Schema::create('patient_medecin', function (Blueprint $table) {

            // Clés étrangères UUID (pas de clé primaire auto-increment)
            $table->uuid('patient_id');
            $table->uuid('medecin_id');

            $table->foreign('patient_id')
                ->references('id')
                ->on('utilisateurs')
                ->onDelete('cascade');

            $table->foreign('medecin_id')
                ->references('id')
                ->on('utilisateurs')
                ->onDelete('cascade');

            // Clé primaire composite
            $table->primary(['patient_id', 'medecin_id']);

            // Données pivot
            $table->boolean('actif')->default(true);
            $table->timestamp('date_affectation')->useCurrent();

            $table->timestamps();
        });

        // ── Table pivot patient_famille ────────────────────────────────────────
        Schema::create('patient_famille', function (Blueprint $table) {

            $table->uuid('patient_id');
            $table->uuid('famille_id');

            $table->foreign('patient_id')
                ->references('id')
                ->on('utilisateurs')
                ->onDelete('cascade');

            $table->foreign('famille_id')
                ->references('id')
                ->on('utilisateurs')
                ->onDelete('cascade');

            $table->primary(['patient_id', 'famille_id']);

            // Données pivot
            $table->boolean('actif')->default(true);
            $table->enum('lien_parente', ['parent', 'enfant', 'conjoint', 'fratrie', 'ami', 'autre'])
                ->comment('Lien de parenté entre le patient et le proche');

            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('patient_famille');
        Schema::dropIfExists('patient_medecin');
    }
};
