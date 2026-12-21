<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Patent;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Carbon;

class StatsController extends Controller
{
    /**
     * Classificazione (§6.1): inactive se alive!=1 o withdrawDate valorizzata;
     * altrimenti granted se grantDate valorizzata; altrimenti pending.
     */
    private function classify(Patent $patent): string
    {
        if (! $patent->alive || $patent->withdrawDate) {
            return 'inactive';
        }

        return $patent->grantDate ? 'granted' : 'pending';
    }

    /**
     * Split nazionale/internazionale dal kind della procedura del deposito
     * (patents.tipologia_id → patent_procedures.procedure_kind):
     * "Nazionale" → nazionale; "Centralizzata" → internazionale; altrimenti N/A.
     */
    private function scopeName(Patent $patent): string
    {
        $kind = $patent->tipologia?->procedure_kind;

        return match (mb_strtolower((string) $kind)) {
            'nazionale' => 'Nazionale',
            'centralizzata' => 'Internazionale',
            default => 'N/A',
        };
    }

    /**
     * Statistiche depositi (§6): grafici stacked, cumulativo a data selezionata
     * e split nazionale/internazionale. Filtri opzionali: year, sector,
     * structure_id, alive_at_year, as_of (Y-m-d, default fine anno corrente).
     */
    public function patents(Request $request): JsonResponse
    {
        $patents = $this->filteredPatents($request);

        $byYear = [];
        $bySector = [];
        $byStructure = [];
        $byScope = [];
        $cumulativo = $this->emptyCumulativo();

        $asOf = $this->asOfDate($request);

        foreach ($patents as $patent) {
            $status = $this->classify($patent);

            if ($patent->filingDate) {
                $year = $patent->filingDate->format('Y');
                $byYear[$year][$status] = ($byYear[$year][$status] ?? 0) + 1;
            }

            $sector = $patent->invention?->sector ?: 'N/A';
            $bySector[$sector][$status] = ($bySector[$sector][$status] ?? 0) + 1;

            $scope = $this->scopeName($patent);
            $byScope[$scope][$status] = ($byScope[$scope][$status] ?? 0) + 1;

            foreach ($this->structureNames($patent) as $name) {
                $byStructure[$name][$status] = ($byStructure[$name][$status] ?? 0) + 1;
            }

            $this->accumulateCumulativo($patent, $asOf, $cumulativo);
        }

        // (object) cast: un array PHP vuoto verrebbe serializzato come [] invece di {}
        return response()->json([
            'by_year' => (object) $byYear,
            'by_sector' => (object) $bySector,
            'by_structure' => (object) $byStructure,
            'by_scope' => (object) $byScope,
            'cumulativo' => $cumulativo,
            'as_of' => $asOf->toDateString(),
        ]);
    }

    /**
     * Dettaglio dei depositi conteggiati in un gruppo di statistica
     * (click su una barra di un istogramma).
     * Parametri: dimension = year|sector|structure|scope (required),
     * value = etichetta del gruppo (required), status = granted|pending|inactive (opzionale).
     */
    public function detail(Request $request): JsonResponse
    {
        $request->validate([
            'dimension' => ['required', 'in:year,sector,structure,scope'],
            'value' => ['required', 'string'],
            'status' => ['nullable', 'in:granted,pending,inactive'],
        ]);

        $dimension = (string) $request->input('dimension');
        $value = (string) $request->input('value');
        $status = $request->input('status');

        $query = Patent::query()->with(['invention', 'tipologia']);
        $this->applyDimensionFilter($query, $dimension, $value);

        if ($status !== null) {
            $this->applyStatusCondition($query, (string) $status);
        }

        $patents = $query->get();

        return response()->json([
            'dimension' => $dimension,
            'value' => $value,
            'status' => $status,
            'patents' => $patents->map(fn (Patent $p) => [
                'id' => $p->id,
                'title' => $p->title,
                'filingDate' => $p->filingDate?->toDateString(),
                'grantDate' => $p->grantDate?->toDateString(),
                'withdrawDate' => $p->withdrawDate?->toDateString(),
                'alive' => (bool) $p->alive,
                'status' => $this->classify($p),
                'scope' => $this->scopeName($p),
                'sector' => $p->invention?->sector,
            ])->values(),
        ]);
    }

    /**
     * Quote dei depositi per struttura (§6.2): quote frazionarie con arrotondamento
     * al decimo tramite resto maggiore.
     */
    public function structureQuotas(Request $request): JsonResponse
    {
        $patents = $this->filteredPatents($request);

        $counts = [];
        foreach ($patents as $patent) {
            $names = $this->structureNames($patent);
            if ($names === []) {
                continue;
            }
            $quota = 1 / count($names);
            foreach ($names as $name) {
                $counts[$name] = ($counts[$name] ?? 0) + $quota;
            }
        }

        return response()->json([
            'quotas' => $counts,
            'rounded' => $this->roundToTenthsLargestRemainder($counts),
        ]);
    }

    /**
     * Data di riferimento del cumulativo: parametro as_of (Y-m-d) o fine anno corrente.
     */
    private function asOfDate(Request $request): Carbon
    {
        if ($request->filled('as_of')) {
            try {
                return Carbon::parse((string) $request->input('as_of'));
            } catch (\Exception) {
                // parametro non valido: si usa il default
            }
        }

        return now()->endOfYear();
    }

    private function emptyCumulativo(): array
    {
        return [
            'depositi' => 0,
            'concessi' => 0,
            'abbandonati' => 0,
            'attivi' => 0,
            'pending' => 0,
            'portafoglio' => 0,
        ];
    }

    /**
     * §6.4: abbandonato se withdrawDate <= data oppure (alive!=1 e già depositato);
     * concesso se grantDate <= data; in vita se alive e non ritirato alla data.
     */
    private function accumulateCumulativo(Patent $patent, Carbon $asOf, array &$cumulativo): void
    {
        $abandoned = $patent->withdrawDate !== null && $patent->withdrawDate <= $asOf;
        $deposited = $patent->filingDate !== null && $patent->filingDate <= $asOf;
        if ((! $abandoned) && (! $patent->alive) && $deposited) {
            $abandoned = true;
        }

        $cumulativo['depositi'] += $deposited ? 1 : 0;
        $cumulativo['abbandonati'] += $abandoned ? 1 : 0;
        $cumulativo['concessi'] += ($patent->grantDate !== null && $patent->grantDate <= $asOf) ? 1 : 0;
        $cumulativo['attivi'] += ($patent->alive && (! $patent->withdrawDate || $patent->withdrawDate > $asOf)) ? 1 : 0;
        $cumulativo['portafoglio'] += $patent->alive ? 1 : 0;
        $cumulativo['pending'] += ($patent->alive && (! $patent->grantDate || $patent->grantDate > $asOf)) ? 1 : 0;
    }

    /**
     * Arrotondamento al decimo con metodo del resto maggiore (§6.2).
     */
    private function roundToTenthsLargestRemainder(array $values): array
    {
        if ($values === []) {
            return [];
        }

        $floored = [];
        $remainders = [];
        $totalUnits = 0;

        foreach ($values as $key => $value) {
            $units = (int) floor($value * 10);
            $floored[$key] = $units;
            $remainders[$key] = $value * 10 - $units;
            $totalUnits += $units;
        }

        $targetTotal = (int) round(array_sum($values) * 10);
        $missing = $targetTotal - $totalUnits;

        $ordered = array_keys($remainders);
        usort($ordered, function ($a, $b) use ($remainders): int {
            $cmp = $remainders[$b] <=> $remainders[$a];
            return $cmp !== 0 ? $cmp : strcmp((string) $a, (string) $b);
        });

        foreach (array_slice($ordered, 0, max(0, $missing)) as $key) {
            $floored[$key]++;
        }

        return array_map(fn ($units) => $units / 10, $floored);
    }

    /**
     * @return string[] Strutture distinte degli inventori dell'invenzione, escluso EXT.
     */
    private function structureNames(Patent $patent): array
    {
        $names = [];

        foreach ($patent->invention?->inventors ?? [] as $inventor) {
            $name = $inventor->structure?->name;
            if ($name !== null && $name !== 'EXT') {
                $names[$name] = true;
            }
        }

        return array_keys($names);
    }

    /**
     * Filtro per dimensione/dettaglio.
     */
    private function applyDimensionFilter(Builder $query, string $dimension, string $value): void
    {
        switch ($dimension) {
            case 'year':
                $query->whereYear('filingDate', (int) $value);
                break;
            case 'sector':
                if ($value === 'N/A') {
                    $query->whereHas('invention', fn (Builder $q) => $q->whereNull('sector'));
                } else {
                    $query->whereHas('invention', fn (Builder $q) => $q->where('sector', $value));
                }
                break;
            case 'structure':
                $query->whereHas('invention.inventors.structure', fn (Builder $q) => $q->where('name', $value));
                break;
            case 'scope':
                $kind = match ($value) {
                    'Nazionale' => 'nazionale',
                    'Internazionale' => 'centralizzata',
                    default => null,
                };
                if ($kind === null) {
                    // gruppo N/A: deposito senza tipologia o con kind non riconosciuto
                    $query->where(fn (Builder $q) => $q
                        ->whereNull('tipologia_id')
                        ->orWhereHas('tipologia', fn (Builder $t) => $t
                            ->whereRaw("LOWER(procedure_kind) NOT IN ('nazionale', 'centralizzata')")));
                } else {
                    $query->whereHas('tipologia', fn (Builder $q) => $q->whereRaw('LOWER(procedure_kind) = ?', [$kind]));
                }
                break;
        }
    }

    /**
     * Condizione di stato coerente con classify():
     * granted = vivo e concesso; pending = vivo e non concesso;
     * inactive = non vivo o ritirato (indipendentemente dalle date).
     */
    private function applyStatusCondition(Builder $query, string $status): void
    {
        match ($status) {
            'granted' => $query->where('alive', true)->whereNotNull('grantDate'),
            'pending' => $query->where('alive', true)->whereNull('grantDate'),
            'inactive' => $query->where(fn (Builder $q) => $q->where('alive', false)->orWhereNotNull('withdrawDate')),
            default => null,
        };
    }

    /**
     * Depositati filtrati per i parametri (§6.5).
     */
    private function filteredPatents(Request $request): \Illuminate\Database\Eloquent\Collection
    {
        $query = Patent::query()->with(['invention.inventors.structure', 'invention', 'tipologia']);

        if ($request->filled('year')) {
            $query->whereYear('filingDate', (int) $request->input('year'));
        }

        if ($request->filled('sector')) {
            $query->whereHas('invention', fn ($q) => $q->where('sector', $request->input('sector')));
        }

        if ($request->filled('structure_id')) {
            $query->whereHas('invention.inventors', fn ($q) => $q->where('structure_id', (int) $request->input('structure_id')));
        }

        if ($request->filled('alive_at_year')) {
            $cutoff = now()->setPage((int) $request->input('alive_at_year'))->endOfYear();
            $query->whereNotNull('filingDate')
                ->where('filingDate', '<=', $cutoff)
                ->where(fn ($q) => $q->whereNull('withdrawDate')->orWhere('withdrawDate', '>', $cutoff));
        }

        return $query->get();
    }
}