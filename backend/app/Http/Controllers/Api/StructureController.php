<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Structure;
use Illuminate\Http\JsonResponse;

class StructureController extends Controller
{
    public function index(): JsonResponse
    {
        return response()->json(Structure::query()->orderBy('nome')->get());
    }

    public function store(\Illuminate\Http\Request $request): JsonResponse
    {
        $data = $request->validate([
            'nome' => ['required', 'string', 'max:255'],
            'area' => ['nullable', 'string', 'max:255'],
        ]);

        return response()->json(Structure::create($data), 201);
    }

    public function update(\Illuminate\Http\Request $request, Structure $structure): JsonResponse
    {
        $data = $request->validate([
            'nome' => ['sometimes', 'required', 'string', 'max:255'],
            'area' => ['nullable', 'string', 'max:255'],
        ]);

        $structure->update($data);

        return response()->json($structure);
    }

    public function destroy(Structure $structure): JsonResponse
    {
        $structure->delete();

        return response()->json(status: 204);
    }
}