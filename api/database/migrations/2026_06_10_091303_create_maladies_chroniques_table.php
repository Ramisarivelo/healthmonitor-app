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
        Schema::create('maladies_chroniques', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->uuid('profil_medical_id');
            $table->foreign('profil_medical_id')->references('id')->on('profils_medicaux')->onDelete('cascade');

            $table->string('nom');
            $table->string('code_cim10')->nullable();
            $table->text('description')->nullable();
            $table->date('date_diagnostic')->nullable();
            $table->boolean('actif')->default(true);
            $table->string('medecin_diagnostiqueur')->nullable();
            $table->text('notes')->nullable();
            $table->string('severite')->nullable(); // 'legere' | 'moderee' | 'severe'
            $table->boolean('sous_controle')->default(false);

            $table->timestamps();
            $table->softDeletes();
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('maladies_chroniques');
    }
};
