<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Procedure extends Model
{
    protected $table = 'procedures';

    protected $guarded = [];

    protected function casts(): array
    {
        return [
            'current_step' => 'integer',
        ];
    }

    public function invention(): BelongsTo
    {
        return $this->belongsTo(Invention::class, 'id_invention');
    }

    /**
     * La colonna note_next_step contiene una nota solo se diversa da NULL e da 'FALSE'.
     */
    public function nextStepNote(): ?string
    {
        $note = $this->note_next_step;

        return ($note === null || $note === 'FALSE') ? null : $note;
    }
}