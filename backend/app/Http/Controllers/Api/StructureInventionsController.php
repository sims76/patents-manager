<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Structure;
use Illuminate\Http\JsonResponse;

class StructureInventionsController extends Controller
{
    /**
     * Invenzioni e depositi connessi alla struttura:
     * invenzioni distinte degli inventori afferenti e i relativi depositi.
     */
    public function show(Structure $structure): JsonResponse
    {
        $inventions = $structure->inventors()
            ->select('inventors.*')
            ->join('invention_inventor', 'invention_inventor.inventor_id', '=', 'inventors.id')
            ->join('inventions', 'inventions.id', '=', 'invention_inventor.invention_id')
            ->select('inventions.*')
            ->distinct()
            ->orderBy('inventions.title')
            ->with(['inventors', 'patents'])
            ->get();

        return response()->json([
            'inventions' => $inventions,
            'patents' => $inventions->flatMap->patents->values(),
        ]);
    }
}