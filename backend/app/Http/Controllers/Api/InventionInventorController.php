<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Invention;
use App\Models\Inventor;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class InventionInventorController extends Controller
{
    /**
     * Aggiunta inventore a invenzione con dedup: (a) per inventor_id esistente
     * rifiuta se già associato; (b) cerca per nome+cognome; (c) crea e associa.
     */
    public function attach(Request $request, Invention $invention): JsonResponse
    {
        $data = $request->validate([
            'inventor_id' => ['nullable', 'exists:inventors,id'],
            'nome' => ['nullable', 'required_without:inventor_id', 'string', 'max:255'],
            'cognome' => ['nullable', 'required_without:inventor_id', 'string', 'max:255'],
            'referente' => ['nullable', 'boolean'],
            'structure_id' => ['nullable', 'required_if:create,true', 'exists:structures,id'],
            'role_id' => ['nullable', 'required_if:create,true', 'string', 'max:255'],
            'create' => ['nullable', 'boolean'],
        ]);

        if (! empty($data['inventor_id'])) {
            $inventor = Inventor::findOrFail($data['inventor_id']);

            if ($invention->inventors()->whereKey($inventor->id)->exists()) {
                return response()->json(['message' => 'Inventore già associato all\'invenzione.'], 422);
            }
        } elseif (! empty($data['create'])) {
            $inventor = Inventor::create([
                'nome' => $data['nome'],
                'cognome' => $data['cognome'],
                'structure_id' => $data['structure_id'] ?? null,
                'role_id' => $data['role_id'] ?? null,
            ]);
        } else {
            $inventor = Inventor::where('nome', $data['nome'])
                ->where('cognome', $data['cognome'])
                ->first();

            if (! $inventor) {
                return response()->json(['message' => 'Inventore non trovato.'], 404);
            }

            if ($invention->inventors()->whereKey($inventor->id)->exists()) {
                return response()->json(['message' => 'Inventore già associato all\'invenzione.'], 422);
            }
        }

        $invention->inventors()->attach($inventor->id, ['referente' => (bool) ($data['referente'] ?? false)]);

        return response()->json(['message' => 'Inventore associato.', 'inventor' => $inventor], 201);
    }

    public function detach(Invention $invention, Inventor $inventor): JsonResponse
    {
        $invention->inventors()->detach($inventor->id);

        return response()->json(['message' => 'Inventore rimosso.']);
    }

    /**
     * Cambio referente: il precedente viene azzerato prima di impostare il nuovo.
     */
    public function updateReferente(Request $request, Invention $invention): JsonResponse
    {
        $data = $request->validate([
            'inventor_id' => ['required', 'exists:inventors,id'],
        ]);

        $inventor = Inventor::findOrFail($data['inventor_id']);

        if (! $invention->inventors()->whereKey($inventor->id)->exists()) {
            return response()->json(['message' => 'Inventore non associato all\'invenzione.'], 422);
        }

        $invention->inventors()->updateExistingPivot($inventor->id, ['referente' => false]);
        $invention->inventors()->updateExistingPivot($inventor->id, ['referente' => true]);

        return response()->json(['message' => 'Referente aggiornato.']);
    }

    /**
     * Cambio fase invenzione: registra il log della fase abbandonata poi imposta la nuova.
     */
    public function updateStep(Request $request, Invention $invention): JsonResponse
    {
        $data = $request->validate([
            'step_id' => ['required', 'exists:steps,id'],
            'note' => ['nullable', 'string'],
        ]);

        $previousStepId = $invention->step_id;

        if ($previousStepId) {
            $invention->logSteps()->create([
                'id_step' => $previousStepId,
                'note' => $data['note'] ?? null,
                'changed_at' => now(),
            ]);
        }

        $invention->update(['step_id' => $data['step_id']]);

        return response()->json($invention->fresh('step'));
    }
}