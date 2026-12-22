<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Invention;
use App\Models\Patent;
use App\Services\PatentService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class ActivityController extends Controller
{
    /**
     * Una riga per ogni invenzione senza depositi e per ogni deposito,
     * con tempo trascorso in giorni dall'ultimo cambio fase (o dalla creazione).
     */
    public function index(Request $request): JsonResponse
    {
        $rows = [];

        // Invenzioni senza depositi.
        Invention::query()
            ->whereDoesntHave('patents')
            ->get()
            ->each(function (Invention $invention) use ($rows): void {
                $rows[] = [
                    'type' => 'invention',
                    'id' => $invention->id,
                    'title' => $invention->title,
                    'step' => $invention->step?->step,
                    'days_elapsed' => $this->lastLogAgeDays($invention->logSteps()->latest('changed_at')->first()?->changed_at, $invention->created_at),
                    'reference_date' => $invention->updated_at?->toDateString(),
                ];
            });

        // Depositi (filtrati per gli utenti normali).
        $patents = PatentService::visibleToNormalUserQuery()->get();

        $patents->each(function (Patent $patent) use ($rows): void {
            $rows[] = [
                'type' => 'patent',
                'id' => $patent->id,
                'title' => $patent->title,
                'step' => $patent->step?->step,
                'days_elapsed' => $this->lastLogAgeDays($patent->logSteps()->latest('changed_at')->first()?->changed_at, $patent->created_at),
                'reference_date' => $patent->filingDate?->toDateString(),
            ];
        });

        usort($rows, fn ($a, $b) => $a['days_elapsed'] <=> $b['days_elapsed']);

        return response()->json($rows);
    }

    private function lastLogAgeDays(?\DateTimeInterface $lastChange, ?\DateTimeInterface $createdAt): int
    {
        return (int) ($lastChange ?? $createdAt ?? now())->diffInDays(now());
    }
}