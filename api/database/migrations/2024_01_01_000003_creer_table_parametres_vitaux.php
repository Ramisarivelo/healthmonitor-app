<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * ============================================================
 * Migration : Création de la table parametres_vitaux
 * ============================================================
 *
 * Stocke chaque mesure de paramètre vital enregistrée.
 * Table au cœur du système — potentiellement très volumineuse
 * (plusieurs mesures par patient par jour).
 *
 * Optimisations PostgreSQL :
 *   - Index composite (patient_id, type, mesure_a DESC) pour
 *     les requêtes d'historique et de dernière mesure
 *   - Partitionnement possible par date (TimescaleDB compatible)
 * ============================================================
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('parametres_vitaux', function (Blueprint $table) {

            $table->uuid('id')->primary();

            // Référence au patient propriétaire de la mesure
            $table->uuid('patient_id');
            $table->foreign('patient_id')
                ->references('id')->on('utilisateurs')
                ->onDelete('cascade');

            // Type de paramètre vital mesuré
            $table->enum('type', [
                'frequence_cardiaque',
                'tension_arterielle',
                'temperature',
                'spo2',
                'glycemie',
            ])->comment('Type de constante vitale mesurée');

            // Valeurs mesurées
            $table->decimal('valeur_primaire', 8, 3)
                ->comment('Valeur principale (FC, temp, SpO2, glycémie, tension systolique)');

            $table->decimal('valeur_secondaire', 8, 3)->nullable()
                ->comment('Valeur secondaire — uniquement pour tension artérielle (diastolique)');

            $table->string('unite', 20)
                ->comment('Unité de mesure : bpm, mmHg, °C, %, mmol/L');

            // Niveau d'alerte calculé par le moteur lors de l'enregistrement
            $table->enum('niveau_alerte', ['normal', 'avertissement', 'urgence'])
                ->default('normal')
                ->comment('Niveau calculé automatiquement lors de la saisie');

            // Source de la mesure
            $table->enum('source', ['manuelle', 'smartwatch', 'capteur'])
                ->default('manuelle')
                ->comment('Origine de la mesure');

            // Notes contextuelles du patient
            $table->string('notes', 500)->nullable()
                ->comment('Contexte de la mesure : après sport, au réveil, etc.');

            // Horodatage de la mesure réelle (peut différer de created_at)
            $table->timestamp('mesure_a')
                ->comment('Date et heure réelles de la prise de mesure');

            $table->timestamps();
            $table->softDeletes();

            // Index composites pour les requêtes fréquentes
            $table->index(['patient_id', 'type', 'mesure_a'], 'idx_vitaux_patient_type_date');
            $table->index(['patient_id', 'niveau_alerte'], 'idx_vitaux_patient_niveau');
            $table->index(['patient_id', 'source'], 'idx_vitaux_patient_source');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('parametres_vitaux');
    }
};
