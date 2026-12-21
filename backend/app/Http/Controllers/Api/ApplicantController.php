<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Applicant;
use Illuminate\Http\JsonResponse;

class ApplicantController extends Controller
{
    private const RULES = [
        'titolare' => ['required', 'string', 'max:255'],
        'indirizzo' => ['nullable', 'string', 'max:255'],
        'cap' => ['nullable', 'string', 'max:10'],
        'citta' => ['nullable', 'string', 'max:255'],
        'email' => ['nullable', 'email', 'max:255'],
        'pec' => ['nullable', 'email', 'max:255'],
        'telefono' => ['nullable', 'string', 'max:255'],
        'p_iva' => ['nullable', 'string', 'max:20'],
        'tipo' => ['nullable', 'in:Università,IRCCS,EPR,Ente pubblico,Impresa'],
    ];

    public function index(): JsonResponse
    {
        return response()->json(Applicant::query()->orderBy('titolare')->paginate(100));
    }

    public function show(Applicant $applicant): JsonResponse
    {
        return response()->json($applicant->load('patents'));
    }

    /**
     * Invenzioni e depositi di cui il titolare è titolare.
     */
    public function connections(Applicant $applicant): JsonResponse
    {
        $patents = $applicant->patents()->with(['invention', 'invention.inventors'])->get();

        return response()->json([
            'patents' => $patents,
            'inventions' => $patents->map(fn ($p) => $p->invention)->filter()->unique('id')->values(),
        ]);
    }

    public function store(\Illuminate\Http\Request $request): JsonResponse
    {
        return response()->json(Applicant::create($request->validate(self::RULES)), 201);
    }

    public function update(\Illuminate\Http\Request $request, Applicant $applicant): JsonResponse
    {
        $applicant->update($request->validate(self::RULES));

        return response()->json($applicant);
    }

    public function destroy(Applicant $applicant): JsonResponse
    {
        $applicant->delete();

        return response()->json(status: 204);
    }
}