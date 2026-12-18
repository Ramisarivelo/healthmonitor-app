<?php

// database/migrations/2026_06_29_000007_add_columns_to_clients_table.php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('clients', function (Blueprint $table) {
            if (! Schema::hasColumn('clients', 'nom')) {
                $table->string('nom')->nullable();
            }
            if (! Schema::hasColumn('clients', 'prenom')) {
                $table->string('prenom')->nullable();
            }
            if (! Schema::hasColumn('clients', 'adresse')) {
                $table->string('adresse', 500)->nullable();
            }
            if (! Schema::hasColumn('clients', 'contact')) {
                $table->string('contact', 20)->nullable();
            }
        });
    }

    public function down(): void
    {
        Schema::table('clients', function (Blueprint $table) {
            $table->dropColumn(['nom', 'prenom', 'adresse', 'contact']);
        });
    }
};
