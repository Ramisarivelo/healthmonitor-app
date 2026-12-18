<?php

// app/Http/Controllers/ClientController.php

namespace App\Http\Controllers;

use App\Models\Client;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class ClientController extends Controller
{
    /**
     * Lister tous les clients
     */
    public function index(): JsonResponse
    {
        $clients = Client::orderBy('nom')->get();

        return response()->json([
            'success' => true,
            'data' => $clients,
        ]);
    }

    /**
     * Créer un nouveau client
     */
    public function store(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'nom' => 'required|string|max:100',
            'prenom' => 'required|string|max:100',
            'adresse' => 'required|string|max:500',
            'contact' => 'required|string|max:20',
        ]);

        $client = Client::create($validated);

        return response()->json([
            'success' => true,
            'message' => 'Client créé avec succès.',
            'data' => $client,
        ], 201);
    }

    /**
     * Afficher un client spécifique
     */
    public function show(Client $client): JsonResponse
    {
        return response()->json([
            'success' => true,
            'data' => $client,
        ]);
    }

    /**
     * Mettre à jour un client
     */
    public function update(Request $request, Client $client): JsonResponse
    {
        $validated = $request->validate([
            'nom' => 'sometimes|required|string|max:100',
            'prenom' => 'sometimes|required|string|max:100',
            'adresse' => 'sometimes|required|string|max:500',
            'contact' => 'sometimes|required|string|max:20',
        ]);

        $client->update($validated);

        return response()->json([
            'success' => true,
            'message' => 'Client mis à jour avec succès.',
            'data' => $client,
        ]);
    }

    /**
     * Supprimer un client
     */
    public function destroy(Client $client): JsonResponse
    {
        $client->delete();

        return response()->json([
            'success' => true,
            'message' => 'Client supprimé avec succès.',
        ]);
    }
}
