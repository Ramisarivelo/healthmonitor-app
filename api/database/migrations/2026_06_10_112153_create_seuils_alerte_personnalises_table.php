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
        Schema::create('seuils_alerte_personnalises', function (Blueprint $table) {
            $table->uuid('id')->primary();

            $table->uuid('patient_id');
            $table->foreign('patient_id')->references('id')->on('utilisateurs')->onDelete('cascade');

            $table->uuid('medecin_id')->nullable();
            $table->foreign('medecin_id')->references('id')->on('utilisateurs')->onDelete('set null');

            $table->string('type');

            $table->float('min_urgence_primaire');
            $table->float('min_normal_primaire');
            $table->float('max_normal_primaire');
            $table->float('max_urgence_primaire');

            $table->float('min_urgence_secondaire')->nullable();
            $table->float('min_normal_secondaire')->nullable();
            $table->float('max_normal_secondaire')->nullable();
            $table->float('max_urgence_secondaire')->nullable();

            $table->boolean('actif')->default(true);
            $table->text('notes_medecin')->nullable();

            $table->timestamps();

            $table->unique(['patient_id', 'type'], 'idx_seuils_patient_type');
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('seuils_alerte_personnalises');
    }
};
