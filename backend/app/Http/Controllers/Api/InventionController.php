<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Invention;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class InventionController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $query = Invention::query();

        if ($request->filled('sector')) {
            $query->where('sector', $request->query('sector'));
        }

        return response()->json($query->latest()->paginate(50));
    }

    public function show(Request $request, Invention $invention): JsonResponse
    {
        $user = $request->user();

        // Gli utenti normali vedono solo le invenzioni che hanno depositi
        // visibili (depositati da più di 18 mesi dalla data di priorità).
        if (! $user->isAdmin()) {
            $visible = $invention->patents()->filter(
                fn ($patent) => \App\Services\PatentService::visibleToNormalUser($patent)
            );

            if ($visible->isEmpty()) {
                return response()->json(['message' => 'Not found'], 404);
            }
        }

        return response()->json(
            $invention->load(['step', 'patents.tipologia', 'patents.step', 'inventors.structure', 'inventors.role', 'notes' => fn ($q) => $q->where('current', true), 'files'])
        );
    }

    public function store(Request $request): JsonResponse
    {
        $data = $request->validate([
            'title' => ['required', 'string', 'min:5', 'max:255'],
            'description' => ['required', 'string', 'min:15'],
            'sector' => ['nullable', 'string', 'max:255'],
            'disclosure_date' => ['required', 'date'],
            'step_id' => ['nullable', 'exists:steps,id'],
            'procedure_name' => ['nullable', 'string'],
            'to_be_completed' => ['nullable', 'boolean'],
        ]);

        $invention = Invention::create([...$data, 'user_id' => $request->user()->id]);

        return response()->json($invention, 201);
    }

    public function update(Request $request, Invention $invention): JsonResponse
    {
        $data = $request->validate([
            'title' => ['sometimes', 'required', 'string', 'min:5', 'max:255'],
            'description' => ['sometimes', 'required', 'string', 'min:15'],
            'sector' => ['nullable', 'string', 'max:255'],
            'disclosure_date' => ['sometimes', 'required', 'date'],
            'step_id' => ['nullable', 'exists:steps,id'],
            'procedure_name' => ['nullable', 'string'],
            'to_be_completed' => ['nullable', 'boolean'],
        ]);

        $invention->update($data);

        return response()->json($invention);
    }

    public function destroy(Invention $invention): JsonResponse
    {
        $invention->delete();

        return response()->json(status: 204);
    }
}