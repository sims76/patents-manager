<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Applicant;
use App\Models\Patent;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class ApplicantPatentController extends Controller
{
    /**
     * Associazione titolare a deposito con quota 0–100 e flag referente.
     * Per ogni deposito al più un titolare referente: il precedente viene azzerato.
     */
    public function attach(Request $request, Patent $patent): JsonResponse
    {
        $data = $request->validate([
            'applicant_id' => ['required', 'exists:applicants,id'],
            'quota' => ['required', 'numeric', 'min:0', 'max:100'],
            'referente' => ['nullable', 'boolean'],
        ]);

        $alreadyAttached = $patent->applicants()->whereKey($data['applicant_id'])->exists();

        if ($alreadyAttached) {
            return response()->json(['message' => 'Titolare già associato al deposito.'], 422);
        }

        if (! empty($data['referente'])) {
            $currentReferenti = $patent->applicants()->wherePivot('referente', true)->pluck('applicants.id');

            if ($currentReferenti->isNotEmpty()) {
                $patent->applicants()->updateExistingPivot($currentReferenti->all(), ['referente' => false]);
            }
        }

        $patent->applicants()->attach($data['applicant_id'], [
            'quota' => $data['quota'],
            'referente' => (bool) ($data['referente'] ?? false),
        ]);

        return response()->json([
            'message' => 'Titolare associato.',
            'totale_quote' => (float) $patent->applicants()->sum('quota'),
        ], 201);
    }

    public function detach(Patent $patent, Applicant $applicant): JsonResponse
    {
        $patent->applicants()->detach($applicant->id);

        return response()->json([
            'message' => 'Titolare rimosso.',
            'totale_quote' => (float) $patent->fresh()->applicants()->sum('quota'),
        ]);
    }
}