<?php

namespace Database\Seeders;

use App\Models\PatentProcedure;
use App\Models\Step;
use App\Models\Structure;
use App\Models\User;
use Illuminate\Database\Seeder;

class DatabaseSeeder extends Seeder
{
    /**
     * Dati iniziali minimi. La specifica (§9) prevede che il set completo di
     * step, strutture, ruoli e procedure sia definito con l'utente: qui vengono
     * caricati solo i record indispensabili al funzionamento (tipologie di
     * procedura usate dal servizio scadenze) e un utente admin di esempio.
     */
    public function run(): void
    {
        User::updateOrCreate(
            ['email' => 'admin@example.com'],
            [
                'name' => 'Admin',
                'password' => 'password',
                'role' => User::ROLE_ADMIN,
            ]
        );

        foreach (['nazionale', 'ITA', 'PCT'] as $name) {
            PatentProcedure::updateOrCreate(
                ['procedure_name' => $name],
                ['procedure_kind' => $name === 'PCT' ? 'internazionale' : 'nazionale'],
            );
        }

        // Struttura "EXT" usata dalle statistiche per escludere le afferenze esterne.
        Structure::updateOrCreate(['nome' => 'EXT']);

        // Step minimo di avanzamento.
        Step::updateOrCreate(['step' => 'Bozza'], ['step_order' => 1]);

        // Ruoli accademici tipicamente usati dagli inventori.
        foreach (['Professore ordinario', 'Professore associato', 'Ricercatore', 'Professore a contratto', 'Tecnologo', 'Dottorando'] as $role) {
            \App\Models\InventorRole::updateOrCreate(['role_name' => $role]);
        }
    }
}