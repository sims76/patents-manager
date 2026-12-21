<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;

class PatentServiceFirm extends Model
{
    protected $table = 'patent_service_firms';

    protected $guarded = [];

    public function consultants(): HasMany
    {
        return $this->hasMany(Consultant::class, 'patent_service_firm_id');
    }

    public function costs(): HasMany
    {
        return $this->hasMany(Cost::class, 'id_patent_service_firm');
    }
}