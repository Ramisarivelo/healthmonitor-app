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
        Schema::create('allergies', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->uuid('profil_medical_id');
            $table->foreign('profil_medical_id')->references('id')->on('profils_medicaux')->onDelete('cascade');

            $table->string('substance');
            $table->string('type_allergie'); // medicament | alimentaire | environnementale | dermatologique | autre
            $table->string('gravite'); // enum string or string
            $table->text('symptomes')->nullable();
            $table->text('traitement_urgence')->nullable();
            $table->boolean('porte_bracelet_alerte')->default(false);
            $table->date('date_decouverte')->nullable();
            $table->boolean('confirmee_test')->default(false);
            $table->text('notes')->nullable();

            $table->timestamps();
            $table->softDeletes();
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('allergies');
    }
};
