<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('inventions', function (Blueprint $table): void {
            $table->id();
            $table->string('title', 255);
            $table->text('description');
            $table->string('sector')->nullable();
            $table->date('disclosure_date');
            $table->string('slug')->nullable()->unique();
            $table->foreignId('step_id')->nullable()->constrained('steps')->nullOnDelete();
            $table->boolean('hasPatents')->default(false);
            $table->text('procedure_name')->nullable();
            $table->boolean('to_be_completed')->default(true);
            $table->foreignId('user_id')->constrained('users');
            $table->timestamps();
        });

        Schema::create('patents', function (Blueprint $table): void {
            $table->id();
            $table->foreignId('invention_id')->nullable()->constrained('inventions')->nullOnDelete();
            $table->foreignId('tipologia_id')->nullable()->constrained('patent_procedures')->nullOnDelete();
            $table->foreignId('step_id')->nullable()->constrained('steps')->nullOnDelete();
            $table->foreignId('patent_service_firm_id')->nullable()->constrained('patent_service_firms')->nullOnDelete();
            $table->string('title', 255);
            $table->string('filingNumber')->nullable();
            $table->date('filingDate')->nullable()->index();
            $table->date('grantDate')->nullable();
            $table->date('withdrawDate')->nullable();
            $table->boolean('alive')->default(true);
            $table->boolean('priority')->default(false);
            $table->text('abstract')->nullable();
            $table->text('description')->nullable();
            $table->timestamps();
        });

        Schema::create('invention_inventor', function (Blueprint $table): void {
            $table->id();
            $table->foreignId('invention_id')->constrained('inventions')->cascadeOnDelete();
            $table->foreignId('inventor_id')->constrained('inventors')->cascadeOnDelete();
            $table->boolean('referente')->default(false);
            $table->timestamps();
            $table->unique(['invention_id', 'inventor_id']);
        });

        Schema::create('applicant_patent', function (Blueprint $table): void {
            $table->id();
            $table->foreignId('applicant_id')->constrained('applicants')->cascadeOnDelete();
            $table->foreignId('patent_id')->constrained('patents')->cascadeOnDelete();
            $table->float('quota')->default(0);
            $table->boolean('referente')->default(false);
            $table->timestamps();
            $table->unique(['applicant_id', 'patent_id']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('applicant_patent');
        Schema::dropIfExists('invention_inventor');
        Schema::dropIfExists('patents');
        Schema::dropIfExists('inventions');
    }
};