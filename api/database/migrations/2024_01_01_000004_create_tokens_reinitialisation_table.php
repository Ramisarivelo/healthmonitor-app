<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * Migration : Création de la table tokens_reinitialisation
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('tokens_reinitialisation', function (Blueprint $table) {

            $table->uuid('id')->primary();

            $table->uuid('utilisateur_id');
            $table->foreign('utilisateur_id')
                ->references('id')
                ->on('utilisateurs')
                ->onDelete('cascade');

            $table->string('token_hache')->comment('Token bcrypt (jamais le token original)');
            $table->timestamp('expire_a')->comment('Date/heure d\'expiration (60 minutes)');
            $table->boolean('utilise')->default(false)->comment('True si déjà utilisé');

            $table->timestamps();

            $table->index('utilisateur_id');
            $table->index('utilise');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('tokens_reinitialisation');
    }
};
