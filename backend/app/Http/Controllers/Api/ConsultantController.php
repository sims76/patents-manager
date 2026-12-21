<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Consultant;
use Illuminate\Http\JsonResponse;

class ConsultantController extends Controller
{
    private const RULES = [
        'nome' => ['required', 'string', 'max:255'],
        'cognome' => ['required', 'string', 'max:255'],
        'tel' => ['nullable', 'string', 'max:255'],
        'email' => ['nullable', 'email', 'max:255'],
        'mobile' => ['nullable', 'string', 'max:255'],
        'settore' => ['nullable', 'string'],
        'patent_service_firm_id' => ['required', 'exists:patent_service_firms,id'],
    ];

    public function index(): JsonResponse
    {
        return response()->json(Consultant::query()->with('firm')->orderBy('cognome')->paginate(100));
    }

    public function show(Consultant $consultant): JsonResponse
    {
        return response()->json($consultant->load('firm'));
    }

    public function store(\Illuminate\Http\Request $request): JsonResponse
    {
        return response()->json(Consultant::create($request->validate(self::RULES)), 201);
    }

    public function update(\Illuminate\Http\Request $request, Consultant $consultant): JsonResponse
    {
        $consultant->update($request->validate(self::RULES));

        return response()->json($consultant);
    }

    public function destroy(Consultant $consultant): JsonResponse
    {
        $consultant->delete();

        return response()->json(status: 204);
    }
}