<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Patent extends Model
{
    protected $table = 'patents';

    protected $guarded = [];

    protected function casts(): array
    {
        return [
            'filingDate' => 'date',
            'grantDate' => 'date',
            'withdrawDate' => 'date',
            'alive' => 'boolean',
            'priority' => 'boolean',
        ];
    }

    public function invention(): BelongsTo
    {
        return $this->belongsTo(Invention::class);
    }

    public function tipologia(): BelongsTo
    {
        return $this->belongsTo(PatentProcedure::class, 'tipologia_id');
    }

    public function step(): BelongsTo
    {
        return $this->belongsTo(Step::class);
    }

    public function firm(): BelongsTo
    {
        return $this->belongsTo(PatentServiceFirm::class, 'patent_service_firm_id');
    }

    public function applicants(): BelongsToMany
    {
        return $this->belongsToMany(Applicant::class, 'applicant_patent')
            ->withPivot('quota', 'referente')
            ->withTimestamps();
    }

    public function costs(): HasMany
    {
        return $this->hasMany(Cost::class, 'id_patent');
    }

    public function family(): BelongsTo
    {
        return $this->belongsTo(PatentFamily::class, 'family_id');
    }

    public function scadenze(): HasMany
    {
        return $this->hasMany(Scadenza::class, 'id_patent');
    }

    public function notes()
    {
        return $this->hasMany(Note::class);
    }

    public function logSteps()
    {
        return $this->hasMany(LogStep::class, 'id_patent');
    }

    public function isInactive(): bool
    {
        return ! $this->alive || $this->withdrawDate !== null;
    }
}