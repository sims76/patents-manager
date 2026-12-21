<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Scadenza extends Model
{
    protected $table = 'scadenze';

    protected $guarded = [];

    public const TIPI = ['Estensione', 'Replica Search Report', 'Mantenimento', 'Nazionalizzazione', 'Altro'];

    protected function casts(): array
    {
        return [
            'data_scadenza' => 'date',
        ];
    }

    public function patent(): BelongsTo
    {
        return $this->belongsTo(Patent::class, 'id_patent');
    }
}