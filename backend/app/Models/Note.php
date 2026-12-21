<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Note extends Model
{
    protected $table = 'notes';

    protected $guarded = [];

    protected function casts(): array
    {
        return [
            'current' => 'boolean',
        ];
    }

    public function invention(): BelongsTo
    {
        return $this->belongsTo(Invention::class);
    }

    public function patent(): BelongsTo
    {
        return $this->belongsTo(Patent::class);
    }
}