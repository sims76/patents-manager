<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Step extends Model
{
    protected $table = 'steps';

    protected $guarded = [];

    public function inventions(): HasMany
    {
        return $this->hasMany(Invention::class);
    }

    public function patents(): HasMany
    {
        return $this->hasMany(Patent::class);
    }

    public function logSteps(): HasMany
    {
        return $this->hasMany(LogStep::class);
    }
}