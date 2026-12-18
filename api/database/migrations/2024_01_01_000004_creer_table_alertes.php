<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * ============================================================
 * Migration : Création de la table alertes
 * ============================================================
 *
 * Table centrale du module E — Alertes Intelligentes.
 * Stocke chaque alerte générée avec son cycle de vie complet.
 *
 * Choix de conception :
 *   - UUID comme clé primaire (cohérent avec toutes les autres tables)
 *   - ENUM pour niveau et statut (intégrité des données en base)
 *   - Colonnes de traçabilité séparées : qui, quand pour chaque action
 *   - Index composites pour les requêtes fréquentes du dashboard
 *   - softDeletes pour la conformité RGPD
 * ============================================================
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('alertes', function (Blueprint $table) {

            // ── Clé primaire ───────────────────────────────────────────────
            $table->uuid('id')->primary()->comment('UUID de l\'alerte');

            // ── Références ─────────────────────────────────────────────────
            $table->uuid('patient_id')
                ->comment('Patient concerné par l\'alerte');
            $table->foreign('patient_id')
                ->references('id')->on('utilisateurs')
                ->onDelete('cascade');

            $table->uuid('parametre_vital_id')
                ->comment('Mesure vitale qui a déclenché l\'alerte');
            $table->foreign('parametre_vital_id')
                ->references('id')->on('parametres_vitaux')
                ->onDelete('cascade');

            // ── Niveau d'alerte ─────────────────────────────────────────────
            $table->enum('niveau', ['normal', 'avertissement', 'urgence'])
                ->comment('Niveau de criticité de l\'alerte');

            // ── Statut (machine à états) ────────────────────────────────────
            $table->enum('statut', ['generee', 'envoyee', 'acquittee', 'resolue', 'faux_positif'])
                ->default('generee')
                ->comment('Statut courant dans le cycle de vie de l\'alerte');

            // ── Contenu de l'alerte ─────────────────────────────────────────
            $table->text('message')
                ->comment('Message lisible en français décrivant l\'alerte');

            $table->string('raison_faux_positif', 500)->nullable()
                ->comment('Explication fournie si l\'alerte est signalée comme faux positif');

            $table->string('note_resolution', 500)->nullable()
                ->comment('Note optionnelle lors de la clôture de l\'alerte');

            // ── État des notifications ──────────────────────────────────────
            $table->boolean('notifications_envoyees')->default(false)
                ->comment('True quand toutes les notifications ont été envoyées aux destinataires');

            // ── Traçabilité de l'acquittement ───────────────────────────────
            $table->timestamp('acquittee_a')->nullable()
                ->comment('Date/heure de l\'accusé de réception');

            $table->uuid('acquittee_par_id')->nullable()
                ->comment('UUID de l\'utilisateur qui a acquitté (patient ou médecin)');
            $table->foreign('acquittee_par_id')
                ->references('id')->on('utilisateurs')
                ->onDelete('set null');

            // ── Traçabilité de la résolution ────────────────────────────────
            $table->timestamp('resolue_a')->nullable()
                ->comment('Date/heure de la clôture (résolution ou faux positif)');

            $table->uuid('resolue_par_id')->nullable()
                ->comment('UUID de l\'utilisateur qui a clôturé l\'alerte');
            $table->foreign('resolue_par_id')
                ->references('id')->on('utilisateurs')
                ->onDelete('set null');

            // ── Timestamps standard + soft delete ──────────────────────────
            $table->timestamps();
            $table->softDeletes();

            // ── Index pour les performances ─────────────────────────────────
            // Alertes actives d'un patient (requête la plus fréquente du dashboard)
            $table->index(['patient_id', 'statut'], 'idx_alertes_patient_statut');

            // Alertes par niveau (filtres fréquents : "montrer les urgences")
            $table->index(['patient_id', 'niveau', 'statut'], 'idx_alertes_patient_niveau_statut');

            // Alertes non acquittées pour le scheduler de ré-escalade
            $table->index(['statut', 'niveau', 'created_at'], 'idx_alertes_reescalade');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('alertes');
    }
};
