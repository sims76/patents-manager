<?php

namespace Tests\Feature;

use App\Models\Invention;
use App\Models\Patent;
use App\Models\PatentProcedure;
use App\Models\Step;
use App\Models\User;
use App\Services\PatentService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class PatentVisibilityTest extends TestCase
{
    use RefreshDatabase;

    private function admin(): User
    {
        return User::factory()->create([
            'role' => User::ROLE_ADMIN,
            'password' => 'password',
        ]);
    }

    private function viewer(): User
    {
        return User::factory()->create(['role' => User::ROLE_USER]);
    }

    public function test_viewer_cannot_write(): void
    {
        $response = $this->actingAs($this->viewer(), 'sanctum')
            ->postJson('/api/inventions', ['title' => 'Invenzione X']);

        $response->assertStatus(403);
    }

    public function test_admin_can_create_invention_with_slug(): void
    {
        $response = $this->actingAs($this->admin(), 'sanctum')
            ->postJson('/api/inventions', [
                'title' => 'Invenzione X',
                'sector' => 'ICT',
                'description' => 'Descrizione sufficiently lunga della invenzione.',
                'disclosure_date' => '2024-05-01',
            ]);

        $response->assertStatus(201);
        $this->assertNotEmpty($response->json('slug'));
    }

    public function test_viewer_sees_only_patents_older_than_18_months(): void
    {
        $user = User::factory()->create();
        $invention = Invention::create([
            'title' => 'I',
            'sector' => 'ICT',
            'description' => 'Descrizione della invenzione di test.',
            'disclosure_date' => now()->subYears(3)->toDateString(),
            'user_id' => $user->id,
        ]);

        $old = Patent::create([
            'title' => 'Vecchio',
            'filingDate' => now()->subMonths(20)->toDateString(),
            'invention_id' => $invention->id,
        ]);
        $new = Patent::create([
            'title' => 'Nuovo',
            'filingDate' => now()->subMonths(5)->toDateString(),
            'invention_id' => $invention->id,
        ]);

        $viewer = $this->actingAs($this->viewer(), 'sanctum');

        $index = $viewer->getJson('/api/patents');
        $index->assertOk();
        $titles = array_column($index->json('data'), 'title');
        $this->assertContains('Vecchio', $titles);
        $this->assertNotContains('Nuovo', $titles);

        $viewer->getJson('/api/patents/'.$new->id)->assertNotFound();
        $viewer->getJson('/api/patents/'.$old->id)->assertOk();

        // L'admin vede tutto.
        $this->actingAs($this->admin(), 'sanctum')
            ->getJson('/api/patents/'.$new->id)->assertOk();
    }

    public function test_generates_scadenze_on_patent_creation(): void
    {
        $nazionale = PatentProcedure::create(['procedure_name' => 'nazionale', 'procedure_kind' => 'nazionale']);

        $response = $this->actingAs($this->admin(), 'sanctum')->postJson('/api/patents', [
            'title' => 'Deposito test',
            'invention_id' => $invention->id,
            'filingDate' => '2024-01-15',
            'tipologia_id' => $nazionale->id,
        ]);

        $response->assertStatus(201);

        $this->assertDatabaseCount('scadenze', 18); // 2 + 16 mantenimenti
        $this->assertDatabaseHas('scadenze', [
            'id_patent' => $response->json('id'),
            'scadenza' => 'Estensione',
        ]);
    }

    public function test_recaccola_scadenze_when_filing_date_changes(): void
    {
        $nazionale = PatentProcedure::create(['procedure_name' => 'nazionale', 'procedure_kind' => 'nazionale']);
        $invention = Invention::create(['title' => 'I', 'sector' => 'ICT', 'description' => 'D.', 'user_id' => User::factory()->create()->id]);

        $patent = Patent::create([
            'title' => 'Deposito',
            'invention_id' => $invention->id,
            'filingDate' => '2024-01-15',
            'tipologia_id' => $nazionale->id,
        ]);
        PatentService::generateScadenze($patent);
        $this->assertDatabaseCount('scadenze', 18);

        $this->actingAs($this->admin(), 'sanctum')
            ->putJson('/api/patents/'.$patent->id, ['filingDate' => '2025-06-10'])
            ->assertOk();

        $this->assertDatabaseCount('scadenze', 18);
        $this->assertDatabaseHas('scadenze', [
            'id_patent' => $patent->id,
            'scadenza' => 'Estensione',
        ]);
        $this->assertDatabaseMissing('scadenze', [
            'id_patent' => $patent->id,
            'data_scadenza' => '2025-01-15',
        ]);
    }
}