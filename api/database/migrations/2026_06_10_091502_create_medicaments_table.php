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
        Schema::create('medicaments', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->uuid('profil_medical_id');
            $table->foreign('profil_medical_id')->references('id')->on('profils_medicaux')->onDelete('cascade');

            $table->string('nom');
            $table->string('dosage')->nullable();
            $table->string('frequence')->nullable();
            $table->json('horaires_prise')->nullable();
            $table->string('voie_administration')->nullable();
            $table->date('date_debut')->nullable();
            $table->date('date_fin')->nullable();
            $table->boolean('actif')->default(true);
            $table->string('prescripteur')->nullable();
            $table->string('indication')->nullable();
            $table->text('effets_secondaires')->nullable();
            $table->text('notes')->nullable();
            $table->string('code_atc')->nullable();
            $table->boolean('est_sans_ordonnance')->default(false);

            $table->timestamps();
            $table->softDeletes();
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('medicaments');
    }
};
