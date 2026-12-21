<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\File;
use App\Models\Invention;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class FileController extends Controller
{
    public function index(Invention $invention): JsonResponse
    {
        return response()->json($invention->files()->latest()->get());
    }

    public function store(Request $request, Invention $invention): JsonResponse
    {
        $data = $request->validate([
            'file' => ['required', 'file', 'max:20480'],
            'description' => ['nullable', 'string', 'max:255'],
        ]);

        $path = $request->file('file')->store('files/inv_'.$invention->id);

        return response()->json(
            $invention->files()->create(['path' => $path, 'description' => $data['description'] ?? null]),
            201
        );
    }

    /**
     * Cancellazione: elimina record e file su disco.
     */
    public function destroy(File $file): JsonResponse
    {
        \Illuminate\Support\Facades\Storage::disk('local')->delete($file->path);
        $file->delete();

        return response()->json(status: 204);
    }
}