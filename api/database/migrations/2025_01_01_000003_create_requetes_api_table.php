<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up()
    {
        Schema::create('requetes_api', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->uuid('utilisateur_id')->nullable();
            $table->string('methode_http', 10);
            $table->text('url');
            $table->string('route_nom')->nullable();
            $table->integer('code_statut');
            $table->integer('duree_ms');
            $table->integer('taille_reponse');
            $table->string('adresse_ip')->nullable();
            $table->string('agent_utilisateur')->nullable();
            $table->json('parametres')->nullable();
            $table->boolean('est_erreur')->default(false);
            $table->text('message_erreur')->nullable();
            $table->timestamp('cree_a')->nullable();
            $table->timestamps();
        });
    }

    public function down()
    {
        Schema::dropIfExists('requetes_api');
    }
};
