<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Patent;
use App\Models\Step;
use App\Services\PatentService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class PatentStepController extends Controller
{
    /**
     * Cambio fase deposito: registra il log della fase abbandonata (o la prima se assente),
     * aggiorna la fase e chiude l'eventuale costo corrente.
     */
    public function updateStep(Request $request, Patent $patent): JsonResponse
    {
        $data = $request->validate([
            'step_id' => ['required', 'exists:steps,id'],
            'note' => ['nullable', 'string'],
        ]);

        $previousStepId = $patent->step_id
            ?? Step::query()->orderBy('step_order')->value('id');

        $logStep = $patent->logSteps()->create([
            'id_invenzione' => $patent->invention_id,
            'id_step' => $previousStepId,
            'note' => $data['note'] ?? null,
            'changed_at' => now(),
        ]);

        $patent->update(['step_id' => $data['step_id']]);

        // Chiude il costo corrente del deposito, se presente.
        $patent->costs()->where('corrente', true)->update([
            'id_log_steps' => $logStep->id,
            'patent_id' => null,
            'corrente' => false,
        ]);

        return response()->json($patent->fresh('step'));
    }
}