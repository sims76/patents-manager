<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Consultant extends Model
{
    protected $table = 'consultants';

    protected $guarded = [];

    public function firm(): BelongsTo
    {
        return $this->belongsTo(PatentServiceFirm::class, 'patent_service_firm_id');
    }
}