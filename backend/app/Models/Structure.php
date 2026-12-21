<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Structure extends Model
{
    protected $table = 'structures';

    protected $guarded = [];

    public const EXTERNAL_NAME = 'EXT';

    public function inventors(): HasMany
    {
        return $this->hasMany(Inventor::class);
    }

    public function isExternal(): bool
    {
        return strcasecmp((string) $this->nome, self::EXTERNAL_NAME) === 0;
    }
}