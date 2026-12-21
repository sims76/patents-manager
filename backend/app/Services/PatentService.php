<?php

namespace App\Services;

use App\Models\Patent;
use App\Models\PatentProcedure;
use App\Models\Scadenza;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Support\Carbon;

class PatentService
{
    /**
     * Data di priorità del deposito: filingDate del deposito stesso o, se assente,
     * il filingDate più recente tra i depositi collegati alla stessa invenzione.
     */
    public static function priorityDate(Patent $patent): ?Carbon
    {
        if ($patent->filingDate) {
            return $patent->filingDate->copy();
        }

        if ($patent->invention_id && $patent->invention === null) {
            $patent->setRelation('invention', $patent->invention()->first());
        }

        $fallback = $patent->invention
            ? $patent->invention->patents()->whereNotNull('filingDate')->max('filingDate')
            : null;

        return $fallback ? Carbon::parse((string) $fallback) : null;
    }

    /**
     * Un utente normale può vedere solo i depositi depositati da più di 18 mesi
     * dalla data di priorità.
     */
    public static function visibleToNormalUser(Patent $patent): bool
    {
        $priorityDate = self::priorityDate($patent);

        return $priorityDate !== null
            && $priorityDate->lte(Carbon::now()->subMonths(self::thresholdMonths()));
    }

    public static function thresholdMonths(): int
    {
        return (int) config('patents.normal_user_visibility_months', 18);
    }

    /**
     * Query constrained ai soli depositi visibili a un utente normale:
     * la data di priorità (filingDate del deposito o il filingDate massimo tra i
     * depositi della stessa invenzione) deve essere antecedente alla soglia.
     * I depositi senza invenzione e senza filingDate non sono visibili.
     */
    public static function visibleToNormalUserQuery(): Builder
    {
        $threshold = Carbon::now()->subMonths(self::thresholdMonths());

        return Patent::query()->whereRaw('
            COALESCE(
                patents.filingDate,
                (SELECT MAX(p2.filingDate) FROM patents p2
                 WHERE p2.invention_id = patents.invention_id AND p2.filingDate IS NOT NULL)
            ) IS NOT NULL
            AND COALESCE(
                patents.filingDate,
                (SELECT MAX(p2.filingDate) FROM patents p2
                 WHERE p2.invention_id = patents.invention_id AND p2.filingDate IS NOT NULL)
            ) <= ?
        ', [$threshold]);
    }

    /**
     * Genera le scadenze automatiche di un deposito in base a tipologia e filingDate.
     * Da invocare alla creazione del deposito e al cambio di filingDate
     * (dopo aver cancellato le scadenze esistenti).
     */
    public static function generateScadenze(Patent $patent): void
    {
        $procedureName = mb_strtolower((string) ($patent->tipologia?->procedure_name ?? ''));
        $filingDate = $patent->filingDate;

        if ($filingDate === null) {
            return;
        }

        $rows = [];

        if (in_array($procedureName, [
            mb_strtolower(PatentProcedure::NAME_NAZIONALE),
            mb_strtolower(PatentProcedure::NAME_ITA),
        ], true)) {
            $rows[] = ['scadenza' => 'Estensione', 'data_scadenza' => $filingDate->copy()->addMonths(12)];
            $rows[] = ['scadenza' => 'Replica Search Report', 'data_scadenza' => $filingDate->copy()->addMonths(21)];

            for ($year = 4; $year <= 19; $year++) {
                $rows[] = [
                    'scadenza' => 'Mantenimento',
                    'data_scadenza' => $filingDate->copy()->addYears($year)->endOfMonth(),
                ];
            }
        } elseif ($procedureName === mb_strtolower(PatentProcedure::NAME_PCT)) {
            $rows[] = ['scadenza' => 'Nazionalizzazione', 'data_scadenza' => $filingDate->copy()->addMonths(18)];
        }

        foreach ($rows as $row) {
            Scadenza::create([
                'id_patent' => $patent->id,
                'data_scadenza' => $row['data_scadenza'],
                'scadenza' => $row['scadenza'],
            ]);
        }
    }
}