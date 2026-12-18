<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Recommandations\RequeteCreerRecommandation;
use App\Http\Requests\Recommandations\RequeteRefuserRecommandation;
use App\Http\Resources\RecommandationResource;
use App\Services\RecommandationService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/**
 * RecommandationController — Module Recommandations
 *
 * Routes (préfixe /api/recommandations) :
 *   GET    /recommandations                → indexPatient()  (patient connecté)
 *   GET    /recommandations/medecin        → indexMedecin()  (médecin connecté)
 *   GET    /recommandations/urgentes       → urgentes()      (urgences non vues)
 *   GET    /recommandations/compteur       → compteur()
 *   POST   /recommandations                → creer()         (médecin)
 *   GET    /recommandations/{id}           → afficher()
 *   PATCH  /recommandations/{id}/vue       → marquerVue()
 *   PATCH  /recommandations/{id}/accepter  → accepter()
 *   PATCH  /recommandations/{id}/refuser   → refuser()
 *   PATCH  /recommandations/{id}/realiser  → realiser()
 *   DELETE /recommandations/{id}           → supprimer()
 */
class RecommandationController extends Controller
{
    public function __construct(
        private readonly RecommandationService $service
    ) {}

    // ── Listes ──────────────────────────────────────────────────────────────────

    public function indexPatient(Request $requete): JsonResponse
    {
        $filtres = $requete->only(['statut', 'type', 'priorite', 'actives_seulement', 'date_debut', 'date_fin']);
        $parPage = (int) $requete->get('par_page', 15);

        $recommandations = $this->service->listerPourPatient($requete->user(), $filtres, $parPage);

        return response()->json([
            'succes' => true,
            'donnees' => RecommandationResource::collection($recommandations),
            'meta' => [
                'page_courante' => $recommandations->currentPage(),
                'total' => $recommandations->total(),
                'par_page' => $recommandations->perPage(),
                'derniere_page' => $recommandations->lastPage(),
            ],
        ]);
    }

    public function indexMedecin(Request $requete): JsonResponse
    {
        $filtres = $requete->only(['statut', 'type', 'priorite', 'patient_id', 'actives_seulement', 'date_debut', 'date_fin']);
        $parPage = (int) $requete->get('par_page', 15);

        $recommandations = $this->service->listerPourMedecin($requete->user(), $filtres, $parPage);

        return response()->json([
            'succes' => true,
            'donnees' => RecommandationResource::collection($recommandations),
            'meta' => [
                'page_courante' => $recommandations->currentPage(),
                'total' => $recommandations->total(),
                'par_page' => $recommandations->perPage(),
                'derniere_page' => $recommandations->lastPage(),
            ],
        ]);
    }

    public function urgentes(Request $requete): JsonResponse
    {
        $urgentes = $this->service->urgentesNonVues($requete->user());

        return response()->json([
            'succes' => true,
            'donnees' => RecommandationResource::collection($urgentes),
        ]);
    }

    public function compteur(Request $requete): JsonResponse
    {
        $count = $this->service->compterActives($requete->user());

        return response()->json([
            'succes' => true,
            'donnees' => ['total_actives' => $count],
        ]);
    }

    // ── CRUD ─────────────────────────────────────────────────────────────────────

    public function creer(RequeteCreerRecommandation $requete): JsonResponse
    {
        $reco = $this->service->creer(
            $requete->user(),
            $requete->validated()['patient_id'],
            $requete->validated()
        );

        return response()->json([
            'succes' => true,
            'message' => 'Recommandation créée avec succès.',
            'donnees' => new RecommandationResource($reco),
        ], 201);
    }

    public function afficher(Request $requete, string $id): JsonResponse
    {
        $reco = $this->service->trouverParId($requete->user(), $id);

        return response()->json([
            'succes' => true,
            'donnees' => new RecommandationResource($reco),
        ]);
    }

    public function marquerVue(Request $requete, string $id): JsonResponse
    {
        $reco = $this->service->marquerVue($requete->user(), $id);

        return response()->json([
            'succes' => true,
            'message' => 'Recommandation marquée comme vue.',
            'donnees' => new RecommandationResource($reco),
        ]);
    }

    public function accepter(Request $requete, string $id): JsonResponse
    {
        $notes = $requete->input('notes');
        $reco = $this->service->marquerAcceptee($requete->user(), $id, $notes);

        return response()->json([
            'succes' => true,
            'message' => 'Recommandation acceptée.',
            'donnees' => new RecommandationResource($reco),
        ]);
    }

    public function refuser(RequeteRefuserRecommandation $requete, string $id): JsonResponse
    {
        $reco = $this->service->marquerRefusee(
            $requete->user(),
            $id,
            $requete->validated()['motif']
        );

        return response()->json([
            'succes' => true,
            'message' => 'Recommandation refusée.',
            'donnees' => new RecommandationResource($reco),
        ]);
    }

    public function realiser(Request $requete, string $id): JsonResponse
    {
        $reco = $this->service->marquerRealisee($requete->user(), $id);

        return response()->json([
            'succes' => true,
            'message' => 'Recommandation marquée comme réalisée.',
            'donnees' => new RecommandationResource($reco),
        ]);
    }

    public function supprimer(Request $requete, string $id): JsonResponse
    {
        $this->service->supprimer($requete->user(), $id);

        return response()->json([
            'succes' => true,
            'message' => 'Recommandation supprimée.',
        ]);
    }
}
