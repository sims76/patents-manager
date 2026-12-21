<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;

// Accademically: ruolo degli inventori (tabella "roles"), non da confondere con il ruolo utente (users.role).
class InventorRole extends Model
{
    protected $table = 'roles';

    protected $guarded = [];

    public function inventors(): HasMany
    {
        return $this->hasMany(Inventor::class);
    }
}