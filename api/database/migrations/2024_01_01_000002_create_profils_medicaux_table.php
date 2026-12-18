<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

/**
 * Migration : Création de la table profils_medicaux
 *
 * Séparation des données médicales du profil d'authentification (SRP).
 * Types PostgreSQL avancés : jsonb pour les listes médicales variables.
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('profils_medicaux', function (Blueprint $table) {

            $table->uuid('id')->primary();

            $table->uuid('utilisateur_id')
                ->unique()
                ->comment('Relation 1-1 avec utilisateurs');

            $table->foreign('utilisateur_id')
                ->references('id')
                ->on('utilisateurs')
                ->onDelete('cascade');

            // ── Informations médicales de base ─────────────────────────────────
            $table->enum('groupe_sanguin', ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'])
                ->nullable();

            $table->enum('sexe', ['M', 'F', 'autre'])->nullable();

            $table->unsignedSmallInteger('age')->nullable();

            $table->decimal('poids_kg', 5, 2)->nullable()->comment('Poids en kg');
            $table->decimal('taille_cm', 5, 2)->nullable()->comment('Taille en cm');

            // ── Listes médicales en JSONB ──────────────────────────────────────
            // jsonb() n'existe pas nativement dans Blueprint Laravel.
            // CORRECTIF : utiliser json() qui sera converti en jsonb sur PostgreSQL
            // via une migration raw, ou utiliser ->json() et laisser PostgreSQL
            // gérer le stockage. Pour forcer jsonb, utiliser DB::statement().
            $table->json('maladies_chroniques')->nullable()
                ->comment('[{"nom": "Diabète type 2", "depuis": "2015"}]');

            $table->json('medicaments')->nullable()
                ->comment('[{"nom": "Metformine", "dose": "500mg", "frequence": "2x/jour"}]');

            $table->json('allergies')->nullable()
                ->comment('[{"substance": "Pénicilline", "gravite": "severe"}]');

            $table->text('notes_medicales')->nullable();

            $table->timestamps();
            $table->softDeletes();
        });

        // CORRECTIF : Conversion des colonnes JSON en JSONB sur PostgreSQL
        // pour de meilleures performances et la possibilité d'indexation GIN.
        if (config('database.default') === 'pgsql') {
            DB::statement(
                'ALTER TABLE profils_medicaux
                 ALTER COLUMN maladies_chroniques TYPE jsonb USING maladies_chroniques::jsonb,
                 ALTER COLUMN medicaments TYPE jsonb USING medicaments::jsonb,
                 ALTER COLUMN allergies TYPE jsonb USING allergies::jsonb'
            );
        }
    }

    public function down(): void
    {
        Schema::dropIfExists('profils_medicaux');
    }
};
