<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up()
    {
        Schema::table('configurations_notification', function (Blueprint $table) {
            $table->boolean('push_active')->default(true);
            $table->boolean('sms_active')->default(false);
            $table->boolean('email_active')->default(true);
            $table->integer('seuil_warning')->default(1);
            $table->integer('seuil_urgent')->default(2);
            $table->integer('seuil_critique')->default(3);
            $table->integer('delai_rappel_minutes')->default(15);
            $table->boolean('actif')->default(true);
        });
    }

    public function down()
    {
        Schema::table('configurations_notification', function (Blueprint $table) {
            $table->dropColumn([
                'push_active',
                'sms_active',
                'email_active',
                'seuil_warning',
                'seuil_urgent',
                'seuil_critique',
                'delai_rappel_minutes',
                'actif',
            ]);
        });
    }
};
