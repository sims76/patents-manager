<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Invention;
use App\Models\Note;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class NoteController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $query = Note::query()->where('current', true);

        if ($request->filled('invention_id')) {
            $query->where('invention_id', $request->integer('invention_id'));
        }

        if ($request->filled('patent_id')) {
            $query->where('patent_id', $request->integer('patent_id'));
        }

        return response()->json($query->latest()->paginate(50));
    }

    public function show(Note $note): JsonResponse
    {
        return response()->json($note);
    }

    public function store(Request $request): JsonResponse
    {
        $data = $request->validate([
            'invention_id' => ['nullable', 'required_without:patent_id', 'exists:inventions,id'],
            'patent_id' => ['nullable', 'required_without:invention_id', 'exists:patents,id'],
            'note' => ['required', 'string'],
        ]);

        return response()->json(Note::create([...$data, 'current' => true]), 201);
    }

    /**
     * Aggiornamento versionato: la riga attuale diventa current=false
     * e ne viene inserita una nuova con current=true (storico conservato).
     */
    public function update(Request $request, Note $note): JsonResponse
    {
        $data = $request->validate([
            'note' => ['required', 'string'],
        ]);

        $newNote = $note->replicate(['note']);
        $newNote->note = $data['note'];
        $newNote->current = true;
        $newNote->save();

        $note->update(['current' => false]);

        return response()->json($newNote, 201);
    }

    public function destroy(Note $note): JsonResponse
    {
        $note->delete();

        return response()->json(status: 204);
    }
}