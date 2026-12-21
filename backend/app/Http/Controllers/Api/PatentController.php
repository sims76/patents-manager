<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Patent;
use App\Services\PatentService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class PatentController extends Controller
{
    /**
     * Elenco depositi. Gli utenti normali vedono solo i depositi
     * depositati da più di 18 mesi dalla data di priorità.
     */
    public function index(Request $request): JsonResponse
    {
        $query = $request->user()->isAdmin()
            ? Patent::query()
            : PatentService::visibleToNormalUserQuery();

        if ($request->filled('invention_id')) {
            $query->where('invention_id', $request->integer('invention_id'));
        }

        if ($request->filled('sector')) {
            $query->whereHas('invention', fn ($q) => $q->where('sector', $request->query('sector')));
        }

        return response()->json($query->latest('filingDate')->paginate(50));
    }

    public function show(Request $request, Patent $patent): JsonResponse
    {
        if (! $request->user()->isAdmin() && ! PatentService::visibleToNormalUser($patent)) {
            return response()->json(['message' => 'Not found'], 404);
        }

        return response()->json(
            $patent->load(['invention', 'tipologia', 'step', 'firm', 'applicants', 'scadenze', 'notes' => fn ($q) => $q->where('current', true)])
        );
    }

    public function store(Request $request): JsonResponse
    {
        $data = $request->validate([
            'invention_id' => ['required', 'exists:inventions,id'],
            'tipologia_id' => ['nullable', 'exists:patent_procedures,id'],
            'step_id' => ['nullable', 'exists:steps,id'],
            'patent_service_firm_id' => ['nullable', 'exists:patent_service_firms,id'],
            'family_id' => ['nullable', 'exists:patent_families,id'],
            'title' => ['required', 'string', 'max:255'],
            'filingNumber' => ['nullable', 'string', 'max:255'],
            'filingDate' => ['required', 'date'],
            'grantDate' => ['nullable', 'date'],
            'withdrawDate' => ['nullable', 'date'],
            'alive' => ['nullable', 'boolean'],
            'priority' => ['nullable', 'boolean'],
            'abstract' => ['nullable', 'string'],
            'description' => ['nullable', 'string'],
        ]);

        $patent = Patent::create($data);

        if ($patent->invention_id) {
            $patent->invention()->update(['hasPatents' => true]);
        }

        PatentService::generateScadenze($patent);

        return response()->json($patent->load('scadenze'), 201);
    }

    public function update(Request $request, Patent $patent): JsonResponse
    {
        $data = $request->validate([
            'invention_id' => ['sometimes', 'required', 'exists:inventions,id'],
            'tipologia_id' => ['nullable', 'exists:patent_procedures,id'],
            'step_id' => ['nullable', 'exists:steps,id'],
            'patent_service_firm_id' => ['nullable', 'exists:patent_service_firms,id'],
            'family_id' => ['nullable', 'exists:patent_families,id'],
            'title' => ['sometimes', 'required', 'string', 'max:255'],
            'filingNumber' => ['nullable', 'string', 'max:255'],
            'filingDate' => ['sometimes', 'required', 'date'],
            'grantDate' => ['nullable', 'date'],
            'withdrawDate' => ['nullable', 'date'],
            'alive' => ['nullable', 'boolean'],
            'priority' => ['nullable', 'boolean'],
            'abstract' => ['nullable', 'string'],
            'description' => ['nullable', 'string'],
        ]);

        $filingDateChanged = array_key_exists('filingDate', $data)
            && $data['filingDate'] !== ($patent->filingDate?->toDateString());

        $patent->update($data);

        // Se la data di deposito cambia, tutte le scadenze (incluse le manuali)
        // vengono rimosse e ricalcolate.
        if ($filingDateChanged) {
            $patent->scadenze()->delete();
            PatentService::generateScadenze($patent->fresh(['tipologia']));
        }

        return response()->json($patent->fresh()->load('scadenze'));
    }

    public function destroy(Patent $patent): JsonResponse
    {
        $invention = $patent->invention;
        $patent->delete();

        if ($invention && ! $invention->patents()->exists()) {
            $invention->update(['hasPatents' => false]);
        }

        return response()->json(status: 204);
    }

    /**
     * Dissociazione non consentita: nello schema di produzione patents.invention_id è NOT NULL.
     */
    public function dissociate(Patent $patent): JsonResponse
    {
        return response()->json(['message' => 'Il deposito è sempre legato a un\'invenzione.'], 422);
    }
}