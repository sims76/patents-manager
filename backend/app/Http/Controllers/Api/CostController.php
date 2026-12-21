<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Cost;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class CostController extends Controller
{
    private const RULES = [
        'importo_preventivato' => ['required', 'numeric', 'min:0'],
        'data_preventivo' => ['nullable', 'date'],
        'importo_fatturato' => ['nullable', 'numeric', 'min:0'],
        'data_fattura' => ['nullable', 'date'],
        'numero_fattura' => ['nullable', 'string', 'max:255'],
        'importo_pagato' => ['nullable', 'numeric', 'min:0'],
        'data_pagamento' => ['nullable', 'date'],
        'causale' => ['nullable', 'string'],
        'affidamento' => ['nullable', 'boolean'],
        'corrente' => ['nullable', 'boolean'],
        'id_patent_service_firm' => ['nullable', 'exists:patent_service_firms,id'],
        'id_patent' => ['nullable', 'exists:patents,id'],
    ];

    public function index(Request $request): JsonResponse
    {
        $query = Cost::query()->with(['patent:id,title', 'firm:id,ragione_sociale']);

        if ($request->filled('patent_id')) {
            $query->where('id_patent', $request->integer('patent_id'));
        }

        return response()->json($query->latest()->paginate(50));
    }

    public function show(Cost $cost): JsonResponse
    {
        return response()->json($cost->load(['patent', 'firm', 'logStep']));
    }

    public function store(Request $request): JsonResponse
    {
        $data = $request->validate(self::RULES);
        $data = $this->applyAffidamentoRule($data);

        return response()->json(Cost::create($data), 201);
    }

    public function update(Request $request, Cost $cost): JsonResponse
    {
        $data = $request->validate(self::RULES);
        $data = $this->applyAffidamentoRule($data, $cost);
        $cost->update($data);

        return response()->json($cost);
    }

    public function destroy(Cost $cost): JsonResponse
    {
        $cost->delete();

        return response()->json(status: 204);
    }

    /**
     * Se affidamento è falso, vengono azzerati studio, importo fatturato, data e numero fattura.
     */
    private function applyAffidamentoRule(array $data, ?Cost $cost = null): array
    {
        $affidamento = $data['affidamento'] ?? ($cost?->affidamento ?? null);

        if ($affidamento === false) {
            $data['id_patent_service_firm'] = null;
            $data['importo_fatturato'] = null;
            $data['data_fattura'] = null;
            $data['numero_fattura'] = null;
        }

        return $data;
    }
}