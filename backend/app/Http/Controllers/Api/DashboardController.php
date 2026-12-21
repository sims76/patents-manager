<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Services\PatentService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class DashboardController extends Controller
{
    /**
     * Riepilogo: scadenze dei due prossimi mesi + attività per tempo trascorso.
     */
    public function index(Request $request): JsonResponse
    {
        $request->user()->loadMissing('roles');

        return response()->json([
            'upcoming_scadenze' => app(ScadenzaController::class)->upcoming($request)->getData(true),
            'activity' => app(ActivityController::class)->index($request)->getData(true),
        ]);
    }
}