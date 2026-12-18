<?php

// database/migrations/2026_06_29_000003_create_messages_table.php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('messages', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->uuid('expediteur_id');
            $table->uuid('destinataire_id');
            $table->uuid('conversation_id');
            $table->text('contenu');
            $table->boolean('est_lu')->default(false);
            $table->timestamp('lu_a')->nullable();
            $table->timestamps();
            $table->softDeletes();

            $table->foreign('expediteur_id')
                ->references('id')
                ->on('utilisateurs')
                ->onDelete('cascade');

            $table->foreign('destinataire_id')
                ->references('id')
                ->on('utilisateurs')
                ->onDelete('cascade');

            $table->foreign('conversation_id')
                ->references('id')
                ->on('conversations')
                ->onDelete('cascade');

            $table->index(['conversation_id', 'created_at']);
            $table->index(['expediteur_id', 'destinataire_id']);
            $table->index(['destinataire_id', 'est_lu']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('messages');
    }
};
