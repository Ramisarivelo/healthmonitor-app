<?php

// database/migrations/2026_06_28_000001_alter_journal_systeme_add_columns.php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('journal_systeme', function (Blueprint $table) {
            if (! Schema::hasColumn('journal_systeme', 'categorie')) {
                $table->string('categorie')->nullable()->after('action');
            }
            if (! Schema::hasColumn('journal_systeme', 'severite')) {
                $table->string('severite')->default('info')->after('categorie');
            }
            if (! Schema::hasColumn('journal_systeme', 'message')) {
                $table->text('message')->nullable()->after('severite');
            }
            if (! Schema::hasColumn('journal_systeme', 'contexte')) {
                $table->json('contexte')->nullable()->after('message');
            }
            if (! Schema::hasColumn('journal_systeme', 'route')) {
                $table->string('route')->nullable()->after('contexte');
            }
            if (! Schema::hasColumn('journal_systeme', 'methode_http')) {
                $table->string('methode_http', 10)->nullable()->after('route');
            }
            if (! Schema::hasColumn('journal_systeme', 'code_reponse')) {
                $table->integer('code_reponse')->nullable()->after('methode_http');
            }
            if (! Schema::hasColumn('journal_systeme', 'duree_ms')) {
                $table->integer('duree_ms')->nullable()->after('code_reponse');
            }
        });
    }

    public function down(): void
    {
        Schema::table('journal_systeme', function (Blueprint $table) {
            $table->dropColumn([
                'categorie', 'severite', 'message', 'contexte',
                'route', 'methode_http', 'code_reponse', 'duree_ms',
            ]);
        });
    }
};
