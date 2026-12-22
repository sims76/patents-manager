<?php

use App\Http\Controllers\Api\ApplicantController;
use App\Http\Controllers\Api\ApplicantPatentController;
use App\Http\Controllers\Api\ActivityController;
use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\CostController;
use App\Http\Controllers\Api\DashboardController;
use App\Http\Controllers\Api\ConsultantController;
use App\Http\Controllers\Api\FileController;
use App\Http\Controllers\Api\InventorController;
use App\Http\Controllers\Api\InventorRoleController;
use App\Http\Controllers\Api\InventorStatsController;
use App\Http\Controllers\Api\InventionController;
use App\Http\Controllers\Api\InventionInventorController;
use App\Http\Controllers\Api\NoteController;
use App\Http\Controllers\Api\PatentController;
use App\Http\Controllers\Api\PatentFamilyController;
use App\Http\Controllers\Api\PatentProcedureController;
use App\Http\Controllers\Api\PatentServiceFirmController;
use App\Http\Controllers\Api\PatentStepController;
use App\Http\Controllers\Api\ProcedureController;
use App\Http\Controllers\Api\ScadenzaController;
use App\Http\Controllers\Api\StatsController;
use App\Http\Controllers\Api\StepController;
use App\Http\Controllers\Api\StructureController;
use App\Http\Controllers\Api\StructureInventionsController;
use Illuminate\Support\Facades\Route;

Route::post('login', [AuthController::class, 'login'])->name('api.login');

Route::middleware(['auth:sanctum'])->group(function (): void {
    Route::get('me', [AuthController::class, 'me']);
    Route::post('logout', [AuthController::class, 'logout']);

    Route::get('dashboard', [DashboardController::class, 'index']);

    Route::get('stats/patents', [StatsController::class, 'patents']);
    Route::get('stats/patents/detail', [StatsController::class, 'detail']);
    Route::get('stats/structure-quotas', [StatsController::class, 'structureQuotas']);
    Route::get('stats/inventors', [InventorStatsController::class, 'index']);
    Route::get('stats/inventors/detail', [InventorStatsController::class, 'detail']);

    // Depositati.
    Route::get('patents', [PatentController::class, 'index']);
    Route::get('patents/{patent}', [PatentController::class, 'show']);
    Route::post('patents', [PatentController::class, 'store'])->middleware('admin');
    Route::put('patents/{patent}', [PatentController::class, 'update'])->middleware('admin');
    Route::delete('patents/{patent}', [PatentController::class, 'destroy'])->middleware('admin');
    Route::post('patents/{patent}/dissociate', [PatentController::class, 'dissociate'])->middleware('admin');
    Route::put('patents/{patent}/step', [PatentStepController::class, 'updateStep'])->middleware('admin');
    Route::post('patents/{patent}/applicants', [ApplicantPatentController::class, 'attach'])->middleware('admin');
    Route::delete('patents/{patent}/applicants/{applicant}', [ApplicantPatentController::class, 'detach'])->middleware('admin');

    // Famiglie di depositi e procedure di lavorazione.
    Route::get('patent-families', [PatentFamilyController::class, 'index']);
    Route::get('patent-families/{patent_family}', [PatentFamilyController::class, 'show']);
    Route::post('patent-families', [PatentFamilyController::class, 'store'])->middleware('admin');
    Route::put('patent-families/{patent_family}', [PatentFamilyController::class, 'update'])->middleware('admin');
    Route::delete('patent-families/{patent_family}', [PatentFamilyController::class, 'destroy'])->middleware('admin');

    Route::get('procedures', [ProcedureController::class, 'index']);
    Route::get('procedures/{procedure}', [ProcedureController::class, 'show']);
    Route::post('procedures', [ProcedureController::class, 'store'])->middleware('admin');
    Route::put('procedures/{procedure}', [ProcedureController::class, 'update'])->middleware('admin');
    Route::delete('procedures/{procedure}', [ProcedureController::class, 'destroy'])->middleware('admin');

    // Invenzioni e relazioni pivot.
    Route::get('inventions', [InventionController::class, 'index']);
    Route::get('inventions/{invention}', [InventionController::class, 'show']);
    Route::post('inventions', [InventionController::class, 'store'])->middleware('admin');
    Route::put('inventions/{invention}', [InventionController::class, 'update'])->middleware('admin');
    Route::delete('inventions/{invention}', [InventionController::class, 'destroy'])->middleware('admin');
    Route::post('inventions/{invention}/inventors', [InventionInventorController::class, 'attach'])->middleware('admin');
    Route::delete('inventions/{invention}/inventors/{inventor}', [InventionInventorController::class, 'detach'])->middleware('admin');
    Route::put('inventions/{invention}/referente', [InventionInventorController::class, 'updateReferente'])->middleware('admin');
    Route::put('inventions/{invention}/step', [InventionInventorController::class, 'updateStep'])->middleware('admin');
    Route::get('inventions/{invention}/files', [FileController::class, 'index']);
    Route::post('inventions/{invention}/files', [FileController::class, 'store'])->middleware('admin');
    Route::delete('files/{file}', [FileController::class, 'destroy'])->middleware('admin');
    Route::get('structures/{structure}/inventions', [StructureInventionsController::class, 'show']);

    // Scadenze, costi, note.
    Route::get('scadenze/upcoming', [ScadenzaController::class, 'upcoming']);
    Route::get('scadenze', [ScadenzaController::class, 'index']);
    Route::post('scadenze', [ScadenzaController::class, 'store'])->middleware('admin');
    Route::put('scadenze/{scadenza}', [ScadenzaController::class, 'update'])->middleware('admin');
    Route::delete('scadenze/{scadenza}', [ScadenzaController::class, 'destroy'])->middleware('admin');
    Route::get('costs', [CostController::class, 'index']);
    Route::get('costs/{cost}', [CostController::class, 'show']);
    Route::post('costs', [CostController::class, 'store'])->middleware('admin');
    Route::put('costs/{cost}', [CostController::class, 'update'])->middleware('admin');
    Route::delete('costs/{cost}', [CostController::class, 'destroy'])->middleware('admin');
    Route::get('notes', [NoteController::class, 'index']);
    Route::get('notes/{note}', [NoteController::class, 'show']);
    Route::post('notes', [NoteController::class, 'store'])->middleware('admin');
    Route::put('notes/{note}', [NoteController::class, 'update'])->middleware('admin');
    Route::delete('notes/{note}', [NoteController::class, 'destroy'])->middleware('admin');

    // Anagrafiche: lettura per autenticati, scritture solo admin.
    Route::get('inventors', [InventorController::class, 'index']);
    Route::get('inventors/autocomplete', [InventorController::class, 'autocomplete']);
    Route::get('inventors/{inventor}', [InventorController::class, 'show']);
    Route::get('inventors/{inventor}/connections', [InventorController::class, 'connections']);
    Route::post('inventors', [InventorController::class, 'store'])->middleware('admin');
    Route::put('inventors/{inventor}', [InventorController::class, 'update'])->middleware('admin');
    Route::delete('inventors/{inventor}', [InventorController::class, 'destroy'])->middleware('admin');

    Route::get('applicants', [ApplicantController::class, 'index']);
    Route::get('applicants/{applicant}', [ApplicantController::class, 'show']);
    Route::get('applicants/{applicant}/connections', [ApplicantController::class, 'connections']);
    Route::post('applicants', [ApplicantController::class, 'store'])->middleware('admin');
    Route::put('applicants/{applicant}', [ApplicantController::class, 'update'])->middleware('admin');
    Route::delete('applicants/{applicant}', [ApplicantController::class, 'destroy'])->middleware('admin');

    Route::get('consultants', [ConsultantController::class, 'index']);
    Route::get('consultants/{consultant}', [ConsultantController::class, 'show']);
    Route::post('consultants', [ConsultantController::class, 'store'])->middleware('admin');
    Route::put('consultants/{consultant}', [ConsultantController::class, 'update'])->middleware('admin');
    Route::delete('consultants/{consultant}', [ConsultantController::class, 'destroy'])->middleware('admin');

    Route::get('patent-service-firms', [PatentServiceFirmController::class, 'index']);
    Route::get('patent-service-firms/{firm}', [PatentServiceFirmController::class, 'show']);
    Route::post('patent-service-firms', [PatentServiceFirmController::class, 'store'])->middleware('admin');
    Route::put('patent-service-firms/{firm}', [PatentServiceFirmController::class, 'update'])->middleware('admin');
    Route::delete('patent-service-firms/{firm}', [PatentServiceFirmController::class, 'destroy'])->middleware('admin');

    // Liste di riferimento.
    Route::get('steps', [StepController::class, 'index']);
    Route::post('steps', [StepController::class, 'store'])->middleware('admin');
    Route::put('steps/{step}', [StepController::class, 'update'])->middleware('admin');
    Route::delete('steps/{step}', [StepController::class, 'destroy'])->middleware('admin');

    Route::get('structures', [StructureController::class, 'index']);
    Route::post('structures', [StructureController::class, 'store'])->middleware('admin');
    Route::put('structures/{structure}', [StructureController::class, 'update'])->middleware('admin');
    Route::delete('structures/{structure}', [StructureController::class, 'destroy'])->middleware('admin');

    Route::get('inventor-roles', [InventorRoleController::class, 'index']);
    Route::post('inventor-roles', [InventorRoleController::class, 'store'])->middleware('admin');
    Route::put('inventor-roles/{role}', [InventorRoleController::class, 'update'])->middleware('admin');
    Route::delete('inventor-roles/{role}', [InventorRoleController::class, 'destroy'])->middleware('admin');

    Route::get('patent-procedures', [PatentProcedureController::class, 'index']);
    Route::post('patent-procedures', [PatentProcedureController::class, 'store'])->middleware('admin');
    Route::put('patent-procedures/{patent_procedure}', [PatentProcedureController::class, 'update'])->middleware('admin');
    Route::delete('patent-procedures/{patent_procedure}', [PatentProcedureController::class, 'destroy'])->middleware('admin');
});