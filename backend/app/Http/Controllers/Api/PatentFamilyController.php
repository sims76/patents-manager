<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\PatentFamily;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class PatentFamilyController extends Controller
{
    private const RULES = [
        'invention_id' => ['required', 'exists:inventions,id'],
        'name' => ['required', 'string', 'max:255'],
    ];

    public function index(): JsonResponse
    {
        return response()->json(
            PatentFamily::query()->with(['invention', 'patents'])->orderBy('name')->paginate(50)
        );
    }

    public function show(PatentFamily $patent_family): JsonResponse
    {
        return response()->json($patent_family->load(['invention.inventors', 'patents']));
    }

    public function store(Request $request): JsonResponse
    {
        return response()->json(PatentFamily::create($request->validate(self::RULES)), 201);
    }

    public function update(Request $request, PatentFamily $patent_family): JsonResponse
    {
        $data = $request->validate([
            'invention_id' => ['sometimes', 'required', 'exists:inventions,id'],
            'name' => ['sometimes', 'required', 'string', 'max:255'],
        ]);

        $patent_family->update($data);

        return response()->json($patent_family->load(['invention', 'patents']));
    }

    public function destroy(PatentFamily $patent_family): JsonResponse
    {
        // I depositi collegati restano, ma perdono la famiglia.
        $patent_family->patents()->update(['family_id' => null]);
        $patent_family->delete();

        return response()->json(status: 204);
    }
}