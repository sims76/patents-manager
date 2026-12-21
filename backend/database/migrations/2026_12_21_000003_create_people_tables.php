<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('inventors', function (Blueprint $table): void {
            $table->id();
            $table->string('nome');
            $table->string('cognome')->index();
            $table->string('genere', 1)->nullable();
            $table->string('cf', 20)->nullable();
            $table->foreignId('structure_id')->nullable()->constrained('structures')->nullOnDelete();
            $table->foreignId('role_id')->nullable()->constrained('roles');
            $table->string('email')->nullable();
            $table->string('telefono')->nullable();
            $table->string('cellulare')->nullable();
            $table->string('ssd')->nullable();
            $table->text('ssd_description')->nullable();
            $table->timestamps();
        });

        Schema::create('applicants', function (Blueprint $table): void {
            $table->id();
            $table->string('titolare');
            $table->string('indirizzo')->nullable();
            $table->string('cap', 10)->nullable();
            $table->string('citta')->nullable();
            $table->string('email')->nullable();
            $table->string('pec')->nullable();
            $table->string('telefono')->nullable();
            $table->string('p_iva', 20)->nullable();
            $table->string('tipo')->nullable();
            $table->timestamps();
        });

        Schema::create('patent_service_firms', function (Blueprint $table): void {
            $table->id();
            $table->string('ragione_sociale');
            $table->string('indirizzo')->nullable();
            $table->string('cap', 10)->nullable();
            $table->string('citta')->nullable();
            $table->text('settori')->nullable();
            $table->string('p_iva', 20)->nullable()->unique();
            $table->string('pec')->nullable()->unique();
            $table->string('email')->nullable()->unique();
            $table->timestamps();
        });

        Schema::create('consultants', function (Blueprint $table): void {
            $table->id();
            $table->string('nome');
            $table->string('cognome');
            $table->string('tel')->nullable();
            $table->string('email')->nullable();
            $table->string('mobile')->nullable();
            $table->text('settore')->nullable();
            $table->foreignId('patent_service_firm_id')->constrained('patent_service_firms')->cascadeOnDelete();
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('consultants');
        Schema::dropIfExists('patent_service_firms');
        Schema::dropIfExists('applicants');
        Schema::dropIfExists('inventors');
    }
};