<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\InventorRole;
use Illuminate\Http\JsonResponse;

class InventorRoleController extends Controller
{
    public function index(): JsonResponse
    {
        return response()->json(InventorRole::query()->orderBy('role_name')->get());
    }

    public function store(\Illuminate\Http\Request $request): JsonResponse
    {
        $data = $request->validate([
            'role_name' => ['required', 'string', 'max:255'],
        ]);

        return response()->json(InventorRole::create($data), 201);
    }

    public function update(\Illuminate\Http\Request $request, InventorRole $role): JsonResponse
    {
        $data = $request->validate([
            'role_name' => ['sometimes', 'required', 'string', 'max:255'],
        ]);

        $role->update($data);

        return response()->json($role);
    }

    public function destroy(InventorRole $role): JsonResponse
    {
        $role->delete();

        return response()->json(status: 204);
    }
}