<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * Allineamento allo schema di produzione (dump MySQL invenzioni_laravel).
 * users resta come da proposta originale (RBAC a `role`); per il resto il dump è
 * la fonte di verità: role_id varchar, costs id_*,
 * inventions.user_id smallint nullable senza FK, patents con invention_id/filingDate NOT NULL,
 * nuove tabelle patent_families e procedures.
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::table('inventors', function (Blueprint $table): void {
            $table->dropForeign(['role_id']);
        });

        Schema::table('inventors', function (Blueprint $table): void {
            $table->string('role_id', 255)->change();
        });

        Schema::table('costs', function (Blueprint $table): void {
            $table->renameColumn('patent_id', 'id_patent');
            $table->renameColumn('patent_service_firm_id', 'id_patent_service_firm');
        });

        Schema::table('inventions', function (Blueprint $table): void {
            $table->dropForeign(['user_id']);
        });

        Schema::table('inventions', function (Blueprint $table): void {
            $table->unsignedSmallInteger('user_id')->nullable()->change();
        });

        Schema::table('patents', function (Blueprint $table): void {
            $table->foreignId('invention_id')->change();
        });

        Schema::table('patents', function (Blueprint $table): void {
            $table->integer('invention_id')->nullable(false)->change();
            $table->date('filingDate')->nullable(false)->change();
            $table->unsignedBigInteger('family_id')->nullable()->index()->after('withdrawDate');
        });

        Schema::create('patent_families', function (Blueprint $table): void {
            $table->id();
            $table->unsignedBigInteger('invention_id')->index();
            $table->string('name');
            $table->timestamps();
        });

        Schema::create('procedures', function (Blueprint $table): void {
            $table->id();
            $table->integer('id_invention');
            $table->string('nome');
            $table->integer('current_step')->default(1);
            $table->string('note_next_step', 255)->nullable()->default('FALSE')->comment('Se presente una stringa diversa da NULL o FALSE, è una nota per il prossimo step da visualizzare.');
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('procedures');
        Schema::dropIfExists('patent_families');

        Schema::table('patents', function (Blueprint $table): void {
            $table->dropColumn('family_id');
            $table->date('filingDate')->nullable()->change();
            $table->foreignId('invention_id')->nullable()->change();
        });

        Schema::table('inventions', function (Blueprint $table): void {
            $table->foreignId('user_id')->nullable(false)->change();
            $table->foreign('user_id')->references('id')->on('users');
        });

        Schema::table('costs', function (Blueprint $table): void {
            $table->renameColumn('id_patent', 'patent_id');
            $table->renameColumn('id_patent_service_firm', 'patent_service_firm_id');
        });

        Schema::table('inventors', function (Blueprint $table): void {
            $table->string('role_id')->change();
            $table->foreign('role_id')->references('id')->on('roles');
        });
    }
};