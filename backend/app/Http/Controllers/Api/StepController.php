<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Step;
use Illuminate\Http\JsonResponse;

class StepController extends Controller
{
    public function index(): JsonResponse
    {
        return response()->json(Step::query()->orderBy('step_order')->get());
    }

    public function store(\Illuminate\Http\Request $request): JsonResponse
    {
        $data = $request->validate([
            'step_order' => ['required', 'integer'],
            'step' => ['required', 'string', 'max:255'],
        ]);

        return response()->json(Step::create($data), 201);
    }

    public function update(\Illuminate\Http\Request $request, Step $step): JsonResponse
    {
        $data = $request->validate([
            'step_order' => ['sometimes', 'required', 'integer'],
            'step' => ['sometimes', 'required', 'string', 'max:255'],
        ]);

        $step->update($data);

        return response()->json($step);
    }

    public function destroy(Step $step): JsonResponse
    {
        $step->delete();

        return response()->json(status: 204);
    }
}