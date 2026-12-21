<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\PatentProcedure;
use Illuminate\Http\JsonResponse;

class PatentProcedureController extends Controller
{
    public function index(): JsonResponse
    {
        return response()->json(PatentProcedure::query()->orderBy('procedure_name')->get());
    }

    public function store(\Illuminate\Http\Request $request): JsonResponse
    {
        $data = $request->validate([
            'procedure_kind' => ['required', 'string', 'max:255'],
            'procedure_name' => ['required', 'string', 'max:255'],
        ]);

        return response()->json(PatentProcedure::create($data), 201);
    }

    public function update(\Illuminate\Http\Request $request, PatentProcedure $patent_procedure): JsonResponse
    {
        $data = $request->validate([
            'procedure_kind' => ['sometimes', 'required', 'string', 'max:255'],
            'procedure_name' => ['sometimes', 'required', 'string', 'max:255'],
        ]);

        $patent_procedure->update($data);

        return response()->json($patent_procedure);
    }

    public function destroy(PatentProcedure $patent_procedure): JsonResponse
    {
        $patent_procedure->delete();

        return response()->json(status: 204);
    }
}