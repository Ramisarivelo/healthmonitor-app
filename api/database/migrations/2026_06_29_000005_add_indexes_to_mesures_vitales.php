<?php

// database/migrations/2026_06_29_000005_add_indexes_to_mesures_vitales.php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

return new class extends Migration
{
    public function up(): void
    {
        DB::statement('CREATE INDEX IF NOT EXISTS mesures_vitales_patient_type_date_idx
                       ON public.mesures_vitales (patient_id, type_parametre, mesure_a DESC)');

        DB::statement('CREATE INDEX IF NOT EXISTS alertes_vitales_patient_statut_idx
                       ON public.alertes_vitales (patient_id, statut, created_at DESC)');
    }

    public function down(): void
    {
        DB::statement('DROP INDEX IF EXISTS mesures_vitales_patient_type_date_idx');
        DB::statement('DROP INDEX IF EXISTS alertes_vitales_patient_statut_idx');
    }
};
