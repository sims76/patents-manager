<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Inventor;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class InventorController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $query = Inventor::query()->with(['structure', 'role']);

        if ($request->filled('search')) {
            $term = $request->query('search');
            $query->where(fn ($q) => $q
                ->where('nome', 'like', "%{$term}%")
                ->orWhere('cognome', 'like', "%{$term}%"));
        }

        return response()->json($query->orderBy('cognome')->paginate(50));
    }

    /**
     * Autocomplete: ricerca LIKE su nome o cognome, restituisce {id, value}.
     */
    public function autocomplete(Request $request): JsonResponse
    {
        $term = (string) $request->query('term', '');

        $inventors = Inventor::query()
            ->where(fn ($q) => $q
                ->where('nome', 'like', "%{$term}%")
                ->orWhere('cognome', 'like', "%{$term}%"))
            ->orderBy('cognome')
            ->limit(20)
            ->get(['id', 'nome', 'cognome']);

        return response()->json($inventors->map(
            fn (Inventor $i) => ['id' => $i->id, 'value' => $i->cognome.' '.$i->nome]
        ));
    }

    public function show(Inventor $inventor): JsonResponse
    {
        return response()->json($inventor->load(['structure', 'role']));
    }

    /**
     * Invenzioni e depositi di cui l'inventore è inventore.
     */
    public function connections(Inventor $inventor): JsonResponse
    {
        $inventions = $inventor->inventions()
            ->with(['patents', 'inventors'])
            ->orderBy('title')
            ->get();

        return response()->json([
            'inventions' => $inventions,
            'patents' => $inventions->flatMap->patents->values(),
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $data = $request->validate([
            'nome' => ['required', 'string', 'max:255'],
            'cognome' => ['required', 'string', 'max:255'],
            'genere' => ['nullable', 'in:M,F'],
            'cf' => ['nullable', 'string', 'max:20'],
            'structure_id' => ['required', 'exists:structures,id'],
            'role_id' => ['required', 'string', 'max:255'],
            'email' => ['nullable', 'email', 'max:255'],
            'telefono' => ['nullable', 'string', 'max:255'],
            'cellulare' => ['nullable', 'string', 'max:255'],
            'ssd' => ['nullable', 'string', 'max:255'],
            'ssd_description' => ['nullable', 'string'],
        ]);

        return response()->json(Inventor::create($data), 201);
    }

    public function update(Request $request, Inventor $inventor): JsonResponse
    {
        $data = $request->validate([
            'nome' => ['sometimes', 'required', 'string', 'max:255'],
            'cognome' => ['sometimes', 'required', 'string', 'max:255'],
            'genere' => ['nullable', 'in:M,F'],
            'cf' => ['nullable', 'string', 'max:20'],
            'structure_id' => ['sometimes', 'required', 'exists:structures,id'],
            'role_id' => ['sometimes', 'required', 'string', 'max:255'],
            'email' => ['nullable', 'email', 'max:255'],
            'telefono' => ['nullable', 'string', 'max:255'],
            'cellulare' => ['nullable', 'string', 'max:255'],
            'ssd' => ['nullable', 'string', 'max:255'],
            'ssd_description' => ['nullable', 'string'],
        ]);

        $inventor->update($data);

        return response()->json($inventor);
    }

    public function destroy(Inventor $inventor): JsonResponse
    {
        $inventor->delete();

        return response()->json(status: 204);
    }
}