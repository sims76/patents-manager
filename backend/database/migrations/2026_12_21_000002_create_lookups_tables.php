<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('steps', function (Blueprint $table): void {
            $table->id();
            $table->integer('step_order')->default(0)->index();
            $table->string('step');
            $table->timestamps();
        });

        Schema::create('structures', function (Blueprint $table): void {
            $table->id();
            $table->string('nome');
            $table->string('area')->nullable();
            $table->timestamps();
        });

        Schema::create('roles', function (Blueprint $table): void {
            $table->id();
            $table->string('role_name');
            $table->timestamps();
        });

        Schema::create('patent_procedures', function (Blueprint $table): void {
            $table->id();
            $table->string('procedure_kind');
            $table->string('procedure_name');
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('patent_procedures');
        Schema::dropIfExists('roles');
        Schema::dropIfExists('structures');
        Schema::dropIfExists('steps');
    }
};