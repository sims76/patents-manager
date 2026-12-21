<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Inventor;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class InventorStatsController extends Controller
{
    /**
     * Statistiche di genere degli inventori (§6.7).
     * Solo inventori con genere M o F; contaggi M/F per anno del primo deposito
     * prioritario, struttura, settore e ruolo.
     */
    public function index(): JsonResponse
    {
        $inventors = Inventor::query()
            ->with(['role', 'structure'])
            ->whereIn('genere', ['M', 'F'])
            ->get();

        $byYear = [];
        $byStructure = [];
        $bySector = [];
        $byRole = [];

        foreach ($inventors as $inventor) {
            $gender = $inventor->genere;

            $firstPriorityYear = $this->firstPriorityFilingYear($inventor);
            if ($firstPriorityYear !== null) {
                $byYear[$firstPriorityYear][$gender] = ($byYear[$firstPriorityYear][$gender] ?? 0) + 1;
            }

            $structureName = $inventor->structure?->name ?? 'N/A';
            $byStructure[$structureName][$gender] = ($byStructure[$structureName][$gender] ?? 0) + 1;

            $sectors = $this->prioritySectors($inventor);
            if ($sectors === []) {
                $bySector['N/A'][$gender] = ($bySector['N/A'][$gender] ?? 0) + 1;
            } else {
                foreach ($sectors as $sector) {
                    $bySector[$sector][$gender] = ($bySector[$sector][$gender] ?? 0) + 1;
                }
            }

            $roleName = $inventor->role?->role_name ?? 'N/A';
            $byRole[$roleName][$gender] = ($byRole[$roleName][$gender] ?? 0) + 1;
        }

        $percentFemale = function (array $group): float {
            $f = $group['F'] ?? 0;
            $m = $group['M'] ?? 0;

            return $m === 0 ? 0.0 : round($f / $m * 100, 1);
        };

        $structureStats = [];
        foreach ($byStructure as $name => $group) {
            $structureStats[$name] = ['M' => $group['M'] ?? 0, 'F' => $group['F'] ?? 0, 'percent_f' => $percentFemale($group)];
        }

        $sectorStats = [];
        foreach ($bySector as $sector => $group) {
            $sectorStats[$sector] = ['M' => $group['M'] ?? 0, 'F' => $group['F'] ?? 0, 'percent_f' => $percentFemale($group)];
        }

        // (object) cast: un array PHP vuoto verrebbe serializzato come [] invece di {}
        return response()->json([
            'by_year' => (object) $byYear,
            'by_structure' => (object) $structureStats,
            'by_sector' => (object) $sectorStats,
            'by_role' => (object) $byRole,
        ]);
    }

    /**
     * Dettaglio degli inventori conteggiati in un gruppo di statistica
     * (click su una barra M/F di un istogramma).
     * Parametri: dimension = year|structure|sector|role (required),
     * value = etichetta del gruppo (required), gender = M|F (required).
     */
    public function detail(Request $request): JsonResponse
    {
        $request->validate([
            'dimension' => ['required', 'in:year,structure,sector,role'],
            'value' => ['required', 'string'],
            'gender' => ['required', 'in:M,F'],
        ]);

        $dimension = (string) $request->input('dimension');
        $value = (string) $request->input('value');
        $gender = (string) $request->input('gender');

        $inventors = Inventor::query()
            ->with(['structure', 'role'])
            ->where('genere', $gender)
            ->get()
            ->filter(fn (Inventor $inventor) => $this->matchesDimension($inventor, $dimension, $value))
            ->values();

        return response()->json([
            'dimension' => $dimension,
            'value' => $value,
            'gender' => $gender,
            'inventors' => $inventors->map(fn (Inventor $i) => [
                'id' => $i->id,
                'nome' => $i->nome,
                'cognome' => $i->cognome,
                'genere' => $i->genere,
                'structure' => $i->structure?->name,
                'role' => $i->role?->role_name,
            ])->values(),
        ]);
    }

    /**
     * Un inventore appartiene al gruppo richiesto se la dimensione combacia.
     */
    private function matchesDimension(Inventor $inventor, string $dimension, string $value): bool
    {
        return match ($dimension) {
            'year' => $this->firstPriorityFilingYear($inventor) === $value,
            'structure' => ($inventor->structure?->name ?? 'N/A') === $value,
            'role' => ($inventor->role?->role_name ?? 'N/A') === $value,
            'sector' => $this->prioritySectors($inventor) === []
                ? $value === 'N/A'
                : in_array($value, $this->prioritySectors($inventor), true),
            default => false,
        };
    }

    /**
     * Anno del primo deposito con priority=1 tra le invenzioni dell'inventore.
     */
    private function firstPriorityFilingYear(Inventor $inventor): ?string
    {
        $date = $inventor->inventions()
            ->join('patents', 'patents.invention_id', '=', 'inventions.id')
            ->where('patents.priority', true)
            ->whereNotNull('patents.filingDate')
            ->min('patents.filingDate');

        return $date ? date('Y', strtotime((string) $date)) : null;
    }

    /**
     * Settori distinti dei depositi prioritari delle invenzioni dell'inventore.
     *
     * @return string[]
     */
    private function prioritySectors(Inventor $inventor): array
    {
        return $inventor->inventions()
            ->join('patents', 'patents.invention_id', '=', 'inventions.id')
            ->where('patents.priority', true)
            ->whereNotNull('inventions.sector')
            ->distinct()
            ->pluck('inventions.sector')
            ->map(fn ($sector) => (string) $sector)
            ->all();
    }
}