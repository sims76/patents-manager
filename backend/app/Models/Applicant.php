<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;

class Applicant extends Model
{
    protected $table = 'applicants';

    protected $guarded = [];

    public const TIPI = ['Università', 'IRCCS', 'EPR', 'Ente pubblico', 'Impresa'];

    public function patents(): BelongsToMany
    {
        return $this->belongsToMany(Patent::class, 'applicant_patent')
            ->withPivot('quota', 'referente')
            ->withTimestamps();
    }
}