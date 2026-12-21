<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('log_steps', function (Blueprint $table): void {
            $table->id();
            $table->foreignId('id_invenzione')->constrained('inventions')->cascadeOnDelete();
            $table->foreignId('id_patent')->nullable()->constrained('patents')->nullOnDelete();
            $table->foreignId('id_step')->constrained('steps')->cascadeOnDelete();
            $table->text('note')->nullable();
            $table->timestamp('changed_at')->useCurrent();
            $table->timestamps();
        });

        Schema::create('costs', function (Blueprint $table): void {
            $table->id();
            $table->decimal('importo_preventivato', 10, 2);
            $table->date('data_preventivo')->nullable();
            $table->decimal('importo_fatturato', 10, 2)->nullable();
            $table->date('data_fattura')->nullable();
            $table->string('numero_fattura')->nullable();
            $table->decimal('importo_pagato', 10, 2)->nullable();
            $table->date('data_pagamento')->nullable();
            $table->text('causale')->nullable();
            $table->boolean('affidamento')->default(true);
            $table->boolean('corrente')->default(true);
            $table->foreignId('patent_service_firm_id')->nullable()->constrained('patent_service_firms')->cascadeOnDelete();
            $table->foreignId('patent_id')->nullable()->constrained('patents')->cascadeOnDelete();
            $table->foreignId('id_log_steps')->nullable()->constrained('log_steps')->cascadeOnDelete();
            $table->timestamps();
        });

        Schema::create('scadenze', function (Blueprint $table): void {
            $table->id();
            $table->foreignId('id_patent')->constrained('patents')->cascadeOnDelete();
            $table->date('data_scadenza')->index();
            $table->string('scadenza');
            $table->text('note')->nullable();
            $table->timestamps();
        });

        Schema::create('notes', function (Blueprint $table): void {
            $table->id();
            $table->foreignId('invention_id')->nullable()->constrained('inventions')->cascadeOnDelete();
            $table->foreignId('patent_id')->nullable()->constrained('patents')->cascadeOnDelete();
            $table->text('note');
            $table->boolean('current')->default(true);
            $table->timestamps();
        });

        Schema::create('files', function (Blueprint $table): void {
            $table->id();
            $table->foreignId('invention_id')->constrained('inventions')->cascadeOnDelete();
            $table->string('path');
            $table->string('description', 255)->nullable();
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('files');
        Schema::dropIfExists('notes');
        Schema::dropIfExists('scadenze');
        Schema::dropIfExists('costs');
        Schema::dropIfExists('log_steps');
    }
};