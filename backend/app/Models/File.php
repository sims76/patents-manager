<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class File extends Model
{
    protected $table = 'files';

    protected $guarded = [];

    public function invention(): BelongsTo
    {
        return $this->belongsTo(Invention::class);
    }
}