<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * Migration : Création de la table utilisateurs
 *
 * Table centrale du système HealthMonitor.
 * Stocke tous les types d'utilisateurs (patient, médecin, famille, admin).
 *
 * Choix PostgreSQL / Supabase :
 * - UUID comme clé primaire (sécurité, non-prédictible)
 * - Types ENUM pour rôle et statut (contrainte d'intégrité en base)
 * - softDeletes pour la suppression logique (conformité RGPD)
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('utilisateurs', function (Blueprint $table) {

            // ── Clé primaire UUID ──────────────────────────────────────────────
            $table->uuid('id')->primary()->comment('Identifiant unique universel');

            // ── Informations personnelles ──────────────────────────────────────
            $table->string('nom', 100)->comment('Nom de famille');
            $table->string('prenom', 100)->comment('Prénom');
            $table->string('email', 255)->unique()->comment('Email unique pour la connexion');
            $table->string('mot_de_passe')->comment('Mot de passe haché (bcrypt)');
            $table->string('telephone', 20)->nullable();
            $table->string('photo_profil', 500)->nullable();

            // ── Rôle et statut ─────────────────────────────────────────────────
            $table->enum('role', ['admin', 'medecin', 'patient', 'famille'])
                ->default('patient')
                ->comment('Rôle RBAC');

            $table->enum('statut', ['actif', 'inactif', 'suspendu'])
                ->default('inactif')
                ->comment('inactif jusqu\'à vérification email');

            // ── Vérification email ─────────────────────────────────────────────
            $table->timestamp('email_verifie_a')->nullable();

            // ── Double authentification (2FA) ──────────────────────────────────
            $table->boolean('double_auth_active')->default(false);
            $table->string('secret_double_auth')->nullable()->comment('Secret TOTP chiffré');

            // ── Traçabilité des connexions ─────────────────────────────────────
            $table->timestamp('derniere_connexion_a')->nullable();
            $table->string('adresse_ip_derniere_connexion', 45)->nullable();

            // ── Token Remember Me ──────────────────────────────────────────────
            $table->rememberToken();

            // ── Timestamps + soft delete ───────────────────────────────────────
            $table->timestamps();
            $table->softDeletes();

            // ── Index pour les performances ────────────────────────────────────
            $table->index('role');
            $table->index('statut');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('utilisateurs');
    }
};
