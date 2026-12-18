<?php

// ============================================================
// CHEMIN : api/app/Http/Controllers/Api/FamilleController.php
// ============================================================

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\AlerteFamilleResource;
use App\Services\FamilleService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class FamilleController extends Controller
{
    public function __construct(
        private readonly FamilleService $familleService
    ) {}

    // GET /api/famille/proches
    public function patientsLies(Request $requete): JsonResponse
    {
        $famille = $requete->user();
        $patients = $this->familleService->patientsDelaFamille(
            familleId: $famille->id,
            actifsSeulements: true
        );

        return response()->json([
            'succes' => true,
            'donnees' => $patients->map(function ($patient) {
                return [
                    'id' => $patient->id,
                    'nom' => $patient->nom,
                    'prenom' => $patient->prenom,
                    'email' => $patient->email,
                    'telephone' => $patient->telephone,
                    'photo_profil' => $patient->photo_profil,
                    'lien_parente' => $patient->pivot?->lien_parente ?? null,
                    'statut_lien' => $patient->pivot?->statut ?? null,
                    'recoit_alertes' => (bool) ($patient->pivot?->recoit_alertes ?? false),
                    'peut_voir_dashboard' => (bool) ($patient->pivot?->peut_voir_dashboard ?? false),
                    'profil_medical' => $patient->profilMedical ? [
                        'age' => $patient->profilMedical->age,
                        'groupe_sanguin' => $patient->profilMedical->groupe_sanguin,
                        'profil_complet' => $patient->profilMedical->profil_complet,
                    ] : null,
                ];
            }),
        ]);
    }

    // GET /api/famille/proches/{patientId}
    public function detailPatient(Request $requete, string $patientId): JsonResponse
    {
        $demandeur = $requete->user();
        // ✅ CORRECTION : passer l'UUID du proche, pas l'objet Utilisateur
        $resume = $this->familleService->obtenirResumePatient($patientId, $demandeur->id);

        return response()->json([
            'succes' => true,
            'donnees' => $resume,
        ]);
    }

    // GET /api/famille/alertes
    public function alertes(Request $requete): JsonResponse
    {
        $famille = $requete->user();
        $parPage = (int) $requete->get('par_page', 20);
        $typeFilter = $requete->get('type');

        $alertes = $this->familleService->alertesNonLues(
            familleId: $famille->id,
            parPage: $parPage,
            type: $typeFilter
        );

        return response()->json([
            'succes' => true,
            'donnees' => AlerteFamilleResource::collection($alertes),
            'meta' => [
                'page_courante' => $alertes->currentPage(),
                'total' => $alertes->total(),
                'par_page' => $alertes->perPage(),
                'derniere_page' => $alertes->lastPage(),
            ],
        ]);
    }

    // GET /api/famille/alertes/{patientId}
    public function alertesPatient(Request $requete, string $patientId): JsonResponse
    {
        $famille = $requete->user();
        $parPage = (int) $requete->get('par_page', 20);

        $alertes = $this->familleService->alertesPatientPourFamille(
            familleId: $famille->id,
            patientId: $patientId,
            parPage: $parPage
        );

        return response()->json([
            'succes' => true,
            'donnees' => AlerteFamilleResource::collection($alertes),
            'meta' => [
                'page_courante' => $alertes->currentPage(),
                'total' => $alertes->total(),
                'par_page' => $alertes->perPage(),
                'derniere_page' => $alertes->lastPage(),
            ],
        ]);
    }

    // GET /api/famille/historique
    public function historique(Request $requete): JsonResponse
    {
        $famille = $requete->user();
        $parPage = (int) $requete->get('par_page', 20);
        $filtres = $requete->only(['type', 'patient_id', 'date_debut', 'date_fin']);

        $historique = $this->familleService->historiqueNotifications(
            $famille->id, $parPage, $filtres
        );

        return response()->json([
            'succes' => true,
            'donnees' => $historique->items(),
            'meta' => [
                'page_courante' => $historique->currentPage(),
                'total' => $historique->total(),
                'par_page' => $historique->perPage(),
                'derniere_page' => $historique->lastPage(),
            ],
        ]);
    }

    // PATCH /api/famille/alertes/{id}/vue
    public function marquerAlerteVue(Request $requete, string $id): JsonResponse
    {
        $famille = $requete->user();
        $this->familleService->marquerAlerteVue($id, $famille->id);

        return response()->json([
            'succes' => true,
            'message' => 'Alerte marquée comme vue.',
        ]);
    }
}
