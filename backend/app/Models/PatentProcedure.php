<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;

class PatentProcedure extends Model
{
    protected $table = 'patent_procedures';

    protected $guarded = [];

    public const NAME_NAZIONALE = 'nazionale';

    public const NAME_ITA = 'ITA';

    public const NAME_PCT = 'PCT';

    public function patents(): HasMany
    {
        return $this->hasMany(Patent::class, 'tipologia_id');
    }

    public function affectsScadenze(): bool
    {
        return in_array(
            mb_strtolower((string) $this->procedure_name),
            [self::NAME_NAZIONALE, self::NAME_ITA, self::NAME_PCT],
            true
        );
    }
}