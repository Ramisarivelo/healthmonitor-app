<?php

// database/migrations/2026_06_29_000002_create_conversations_table.php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('conversations', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->uuid('patient_id');
            $table->uuid('medecin_id');
            $table->text('dernier_message')->nullable();
            $table->timestamp('dernier_message_at')->nullable();
            $table->timestamps();
            $table->softDeletes();

            $table->foreign('patient_id')
                ->references('id')
                ->on('utilisateurs')
                ->onDelete('cascade');

            $table->foreign('medecin_id')
                ->references('id')
                ->on('utilisateurs')
                ->onDelete('cascade');

            $table->index(['patient_id', 'medecin_id']);
            $table->index('dernier_message_at');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('conversations');
    }
};
