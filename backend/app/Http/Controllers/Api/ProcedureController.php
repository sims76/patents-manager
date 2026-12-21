<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Procedure;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class ProcedureController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $query = Procedure::query()->with('invention');

        if ($request->filled('invention_id')) {
            $query->where('id_invention', $request->integer('invention_id'));
        }

        return response()->json($query->orderByDesc('updated_at')->paginate(50));
    }

    public function show(Procedure $procedure): JsonResponse
    {
        return response()->json($procedure->load('invention'));
    }

    public function store(Request $request): JsonResponse
    {
        $data = $request->validate([
            'id_invention' => ['required', 'exists:inventions,id'],
            'nome' => ['required', 'string', 'max:255'],
            'current_step' => ['nullable', 'integer', 'min:1'],
            'note_next_step' => ['nullable', 'string', 'max:255'],
        ]);

        return response()->json(Procedure::create($data), 201);
    }

    public function update(Request $request, Procedure $procedure): JsonResponse
    {
        $data = $request->validate([
            'id_invention' => ['sometimes', 'required', 'exists:inventions,id'],
            'nome' => ['sometimes', 'required', 'string', 'max:255'],
            'current_step' => ['sometimes', 'integer', 'min:1'],
            'note_next_step' => ['nullable', 'string', 'max:255'],
        ]);

        $procedure->update($data);

        return response()->json($procedure);
    }

    public function destroy(Procedure $procedure): JsonResponse
    {
        $procedure->delete();

        return response()->json(status: 204);
    }
}