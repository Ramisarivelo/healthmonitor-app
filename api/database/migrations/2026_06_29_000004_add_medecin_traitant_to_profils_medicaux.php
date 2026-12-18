<?php

// database/migrations/2026_06_29_000004_add_medecin_traitant_to_profils_medicaux.php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('profils_medicaux', function (Blueprint $table) {
            if (! Schema::hasColumn('profils_medicaux', 'medecin_traitant_id')) {
                $table->uuid('medecin_traitant_id')->nullable();
                $table->foreign('medecin_traitant_id')
                    ->references('id')
                    ->on('utilisateurs')
                    ->onDelete('set null');
            }
        });
    }

    public function down(): void
    {
        Schema::table('profils_medicaux', function (Blueprint $table) {
            $table->dropForeign(['medecin_traitant_id']);
            $table->dropColumn('medecin_traitant_id');
        });
    }
};
