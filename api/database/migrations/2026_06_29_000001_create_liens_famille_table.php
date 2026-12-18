<?php

// database/migrations/2026_06_29_000001_create_liens_famille_table.php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('liens_famille', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->uuid('patient_id');
            $table->uuid('famille_id');
            $table->string('lien_parente')->default('autre');
            $table->string('statut')->default('invitation_envoyee');
            $table->boolean('recoit_alertes')->default(true);
            $table->boolean('recoit_urgences')->default(true);
            $table->boolean('peut_voir_dashboard')->default(false);
            $table->boolean('recoit_messages_medecin')->default(false);
            $table->string('token_invitation')->nullable();
            $table->timestamp('invitation_expire_a')->nullable();
            $table->timestamp('accepte_a')->nullable();
            $table->text('notes')->nullable();
            $table->timestamps();
            $table->softDeletes();

            $table->foreign('patient_id')
                ->references('id')
                ->on('utilisateurs')
                ->onDelete('cascade');

            $table->foreign('famille_id')
                ->references('id')
                ->on('utilisateurs')
                ->onDelete('cascade');

            $table->unique(['patient_id', 'famille_id']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('liens_famille');
    }
};
