<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        Schema::table('alertes', function (Blueprint $table) {
            // Drop old foreign key constraint pointing to parametres_vitaux
            $table->dropForeign(['parametre_vital_id']);

            // Add new foreign key constraint pointing to mesures_vitales
            $table->foreign('parametre_vital_id')
                ->references('id')
                ->on('mesures_vitales')
                ->onDelete('cascade');
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::table('alertes', function (Blueprint $table) {
            $table->dropForeign(['parametre_vital_id']);

            $table->foreign('parametre_vital_id')
                ->references('id')
                ->on('parametres_vitaux');
        });
    }
};
