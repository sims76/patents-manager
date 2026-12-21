<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;

class Inventor extends Model
{
    protected $table = 'inventors';

    protected $guarded = [];

    public function structure(): BelongsTo
    {
        return $this->belongsTo(Structure::class);
    }

    public function role(): BelongsTo
    {
        // role_id è una stringa di testo (etichetta del ruolo), non una FK
        return $this->belongsTo(InventorRole::class, 'role_id', 'role_name');
    }

    public function inventions(): BelongsToMany
    {
        return $this->belongsToMany(Invention::class, 'invention_inventor')
            ->withPivot('referente')
            ->withTimestamps();
    }
}