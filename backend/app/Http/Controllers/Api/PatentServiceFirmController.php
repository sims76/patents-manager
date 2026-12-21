<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\PatentServiceFirm;
use Illuminate\Http\JsonResponse;

class PatentServiceFirmController extends Controller
{
    private const RULES = [
        'ragione_sociale' => ['required', 'string', 'max:255'],
        'indirizzo' => ['nullable', 'string', 'max:255'],
        'cap' => ['nullable', 'string', 'max:10'],
        'citta' => ['nullable', 'string', 'max:255'],
        'settori' => ['nullable', 'string'],
        'p_iva' => ['nullable', 'string', 'max:20', 'unique:patent_service_firms,p_iva'],
        'pec' => ['nullable', 'email', 'max:255', 'unique:patent_service_firms,pec'],
        'email' => ['nullable', 'email', 'max:255', 'unique:patent_service_firms,email'],
    ];

    public function index(): JsonResponse
    {
        return response()->json(PatentServiceFirm::query()->orderBy('ragione_sociale')->paginate(100));
    }

    public function show(PatentServiceFirm $firm): JsonResponse
    {
        return response()->json($firm->load('consultants'));
    }

    public function store(\Illuminate\Http\Request $request): JsonResponse
    {
        return response()->json(PatentServiceFirm::create($request->validate(self::RULES)), 201);
    }

    public function update(\Illuminate\Http\Request $request, PatentServiceFirm $firm): JsonResponse
    {
        $firm->update($request->validate(self::RULES));

        return response()->json($firm);
    }

    public function destroy(PatentServiceFirm $firm): JsonResponse
    {
        $firm->delete();

        return response()->json(status: 204);
    }
}