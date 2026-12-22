<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Support\Str;

class Invention extends Model
{
    protected $table = 'inventions';

    protected $guarded = [];

    protected static function booted(): void
    {
        static::creating(function (Invention $invention): void {
            if (blank($invention->slug)) {
                $invention->slug = Str::slug($invention->title).'-'.Str::lower(Str::random(8));
            }
        });
    }

    public function step(): BelongsTo
    {
        return $this->belongsTo(Step::class);
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function patents(): HasMany
    {
        return $this->hasMany(Patent::class);
    }

    public function inventors(): BelongsToMany
    {
        return $this->belongsToMany(Inventor::class, 'invention_inventor')
            ->withPivot('referente')
            ->withTimestamps();
    }

    public function families(): HasMany
    {
        return $this->hasMany(PatentFamily::class);
    }

    public function procedures(): HasMany
    {
        return $this->hasMany(Procedure::class, 'id_invention');
    }

    public function logSteps()
    {
        return $this->hasMany(LogStep::class, 'id_invenzione');
    }

    public function notes()
    {
        return $this->hasMany(Note::class);
    }

    public function files()
    {
        return $this->hasMany(File::class);
    }
}