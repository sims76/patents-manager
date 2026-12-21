<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class LogStep extends Model
{
    protected $table = 'log_steps';

    protected $guarded = [];

    protected function casts(): array
    {
        return [
            'changed_at' => 'datetime',
        ];
    }

    public function invention(): BelongsTo
    {
        return $this->belongsTo(Invention::class, 'id_invenzione');
    }

    public function patent(): BelongsTo
    {
        return $this->belongsTo(Patent::class, 'id_patent');
    }

    public function step(): BelongsTo
    {
        return $this->belongsTo(Step::class, 'id_step');
    }

    public function costs(): HasMany
    {
        return $this->hasMany(Cost::class, 'id_log_steps');
    }
}