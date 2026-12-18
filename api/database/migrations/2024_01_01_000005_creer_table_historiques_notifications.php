<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * ============================================================
 * Migration : Création de la table historiques_notifications
 * ============================================================
 *
 * Table du module E — Alertes Intelligentes.
 * Trace chaque notification envoyée (push, email, SMS…)
 * en lien avec une alerte.
 *
 * Choix de conception :
 *   - UUID comme clé primaire (cohérent avec toutes les autres tables)
 *   - Lien vers alertes pour la traçabilité complète
 *   - ENUM pour le canal et le statut d'envoi
 *   - softDeletes pour la conformité RGPD
 * ============================================================
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('historiques_notifications', function (Blueprint $table) {

            // ── Clé primaire ───────────────────────────────────────────────
            $table->uuid('id')->primary()
                ->comment('UUID de la notification');

            // ── Référence à l'alerte ────────────────────────────────────────
            $table->uuid('alerte_id')
                ->comment('Alerte ayant déclenché cette notification');
            $table->foreign('alerte_id')
                ->references('id')->on('alertes')
                ->onDelete('cascade');

            // ── Destinataire ────────────────────────────────────────────────
            $table->uuid('destinataire_id')
                ->comment('Utilisateur destinataire de la notification');
            $table->foreign('destinataire_id')
                ->references('id')->on('utilisateurs')
                ->onDelete('cascade');

            // ── Canal d'envoi ───────────────────────────────────────────────
            $table->enum('canal', ['push', 'email', 'sms', 'in_app'])
                ->comment('Canal utilisé pour envoyer la notification');

            // ── Statut d'envoi ──────────────────────────────────────────────
            $table->enum('statut', ['en_attente', 'envoye', 'echec', 'lu'])
                ->default('en_attente')
                ->comment('Statut courant de la notification');

            // ── Contenu ─────────────────────────────────────────────────────
            $table->string('titre', 255)
                ->comment('Titre court de la notification');
            $table->text('contenu')
                ->comment('Corps complet du message envoyé');

            // ── Métadonnées d'envoi ─────────────────────────────────────────
            $table->timestamp('envoye_a')->nullable()
                ->comment('Date/heure d\'envoi effectif');
            $table->timestamp('lu_a')->nullable()
                ->comment('Date/heure de lecture par le destinataire');
            $table->text('erreur')->nullable()
                ->comment('Message d\'erreur en cas d\'échec d\'envoi');

            // ── Timestamps standard + soft delete ───────────────────────────
            $table->timestamps();
            $table->softDeletes();

            // ── Index pour les performances ─────────────────────────────────
            // Notifications d'une alerte
            $table->index(['alerte_id'], 'idx_notifs_alerte');

            // Notifications non lues d'un destinataire
            $table->index(['destinataire_id', 'statut'], 'idx_notifs_destinataire_statut');

            // Notifications par canal et statut (monitoring des envois)
            $table->index(['canal', 'statut', 'created_at'], 'idx_notifs_canal_statut');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('historiques_notifications');
    }
};
