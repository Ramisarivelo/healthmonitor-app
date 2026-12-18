<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * Migration : Création de la table journal_audits
 *
 * Enregistre toutes les actions effectuées sur le système.
 * Table immuable : pas de updated_at.
 *
 * CORRECTIF : Utilisation de 'cree_a' comme CREATED_AT (déclaré dans le modèle).
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('journal_audits', function (Blueprint $table) {

            $table->uuid('id')->primary();

            // L'utilisateur qui a fait l'action (null pour les actions système)
            $table->uuid('utilisateur_id')->nullable();
            $table->foreign('utilisateur_id')
                ->references('id')
                ->on('utilisateurs')
                ->onDelete('set null');

            $table->string('action', 50)
                ->comment('creation | modification | suppression | connexion | deconnexion | ...');

            $table->string('table_concernee', 100);
            $table->string('enregistrement_id', 255)
                ->comment('UUID ou identifiant de l\'enregistrement affecté');

            $table->text('anciennes_valeurs')->nullable()->comment('Snapshot avant (JSON)');
            $table->text('nouvelles_valeurs')->nullable()->comment('Snapshot après (JSON)');
            $table->text('changements')->nullable()->comment('Champs modifiés uniquement (JSON)');

            $table->string('adresse_ip', 45)->nullable();
            $table->text('agent_utilisateur')->nullable();

            // CORRECTIF : Renommé en 'cree_a' pour correspondre au modèle
            // (CREATED_AT = 'cree_a' dans JournalAudit)
            $table->timestamp('cree_a')->useCurrent();

            // Pas de updated_at : le journal est immuable

            // Index pour les requêtes fréquentes
            $table->index('utilisateur_id');
            $table->index('action');
            $table->index('table_concernee');
            $table->index('cree_a');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('journal_audits');
    }
};
