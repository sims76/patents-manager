<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class PatentFamily extends Model
{
    protected $table = 'patent_families';

    protected $guarded = [];

    public function invention(): BelongsTo
    {
        return $this->belongsTo(Invention::class);
    }

    public function patents(): HasMany
    {
        return $this->hasMany(Patent::class, 'family_id');
    }
}