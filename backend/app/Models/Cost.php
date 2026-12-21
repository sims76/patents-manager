<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Cost extends Model
{
    protected $table = 'costs';

    protected $guarded = [];

    protected function casts(): array
    {
        return [
            'data_preventivo' => 'date',
            'data_fattura' => 'date',
            'data_pagamento' => 'date',
            'affidamento' => 'boolean',
            'corrente' => 'boolean',
            'importo_preventivato' => 'decimal:2',
            'importo_fatturato' => 'decimal:2',
            'importo_pagato' => 'decimal:2',
        ];
    }

    public function firm(): BelongsTo
    {
        return $this->belongsTo(PatentServiceFirm::class, 'id_patent_service_firm');
    }

    public function patent(): BelongsTo
    {
        return $this->belongsTo(Patent::class, 'id_patent');
    }

    public function logStep(): BelongsTo
    {
        return $this->belongsTo(LogStep::class, 'id_log_steps');
    }
}