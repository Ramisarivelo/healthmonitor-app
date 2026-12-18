<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('demandes_affectation', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->uuid('patient_id')->index();
            $table->uuid('medecin_id')->index();
            $table->enum('statut', ['en_attente', 'acceptee', 'refusee'])->default('en_attente');
            $table->text('message_patient')->nullable();
            $table->text('reponse_medecin')->nullable();
            $table->timestamp('repondu_a')->nullable();
            $table->timestamps();

            $table->foreign('patient_id')
                ->references('id')
                ->on('utilisateurs')
                ->onDelete('cascade');

            $table->foreign('medecin_id')
                ->references('id')
                ->on('utilisateurs')
                ->onDelete('cascade');

            $table->unique(['patient_id', 'medecin_id']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('demandes_affectation');
    }
};
