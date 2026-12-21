<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Scadenza;
use App\Services\PatentService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class ScadenzaController extends Controller
{
    private const TIPI = ['Estensione', 'Replica Search Report', 'Mantenimento', 'Nazionalizzazione', 'Altro'];

    /**
     * Scadenze del mese corrente e del successivo per depositi con alive=1.
     */
    public function upcoming(Request $request): JsonResponse
    {
        $from = now()->startOfMonth();
        $to = now()->addMonthNoOverflow()->endOfMonth();

        // Gli utenti normali vedono solo le scadenze dei depositi che sono visibili a loro.
        $query = Scadenza::query()
            ->when(! $request->user()->isAdmin(), fn ($q) => $q->whereIn(
                'id_patent',
                PatentService::visibleToNormalUserQuery()->select('id')
            ));

        return response()->json(
            $query->whereHas('patent', fn ($q) => $q->where('alive', true))
                ->whereBetween('data_scadenza', [$from, $to])
                ->with('patent:id,title,filingDate')
                ->orderBy('data_scadenza')
                ->get()
        );
    }

    public function index(Request $request): JsonResponse
    {
        $query = Scadenza::query();

        if ($request->filled('patent_id')) {
            $query->where('id_patent', $request->integer('patent_id'));
        }

        return response()->json($query->orderBy('data_scadenza')->paginate(100));
    }

    public function store(Request $request): JsonResponse
    {
        $data = $request->validate([
            'id_patent' => ['required', 'exists:patents,id'],
            'data_scadenza' => ['required', 'date'],
            'scadenza' => ['required', 'in:'.implode(',', self::TIPI)],
            'note' => ['nullable', 'string'],
        ]);

        return response()->json(Scadenza::create($data), 201);
    }

    public function update(Request $request, Scadenza $scadenza): JsonResponse
    {
        $data = $request->validate([
            'data_scadenza' => ['sometimes', 'required', 'date'],
            'scadenza' => ['sometimes', 'required', 'in:'.implode(',', self::TIPI)],
            'note' => ['nullable', 'string'],
        ]);

        $scadenza->update($data);

        return response()->json($scadenza);
    }

    public function destroy(Scadenza $scadenza): JsonResponse
    {
        $scadenza->delete();

        return response()->json(status: 204);
    }
}