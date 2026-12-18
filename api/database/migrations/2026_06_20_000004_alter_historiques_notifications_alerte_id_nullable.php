<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up()
    {
        Schema::table('historiques_notifications', function (Blueprint $table) {
            $table->uuid('alerte_id')->nullable()->change();
        });
    }

    public function down()
    {
        Schema::table('historiques_notifications', function (Blueprint $table) {
            $table->uuid('alerte_id')->nullable(false)->change();
        });
    }
};
