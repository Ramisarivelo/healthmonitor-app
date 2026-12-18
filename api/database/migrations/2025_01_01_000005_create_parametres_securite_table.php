<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up()
    {
        Schema::create('parametres_securite', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->string('cle')->unique();
            $table->jsonb('valeur');
            $table->timestamps();
        });
    }

    public function down()
    {
        Schema::dropIfExists('parametres_securite');
    }
};
