<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\ProfilMedical\RequeteAjouterAllergie;
use App\Http\Requests\ProfilMedical\RequeteAjouterMaladie;
use App\Http\Requests\ProfilMedical\RequeteAjouterMedicament;
use App\Http\Requests\ProfilMedical\RequeteCreerProfilMedical;
use App\Http\Requests\ProfilMedical\RequeteMettreAJourAllergie;
use App\Http\Requests\ProfilMedical\RequeteMettreAJourMaladie;
use App\Http\Requests\ProfilMedical\RequeteMettreAJourMedicament;
use App\Http\Requests\ProfilMedical\RequeteMettreAJourProfilMedical;
use App\Http\Resources\AllergieResource;
use App\Http\Resources\MaladieChroniquesResource;
use App\Http\Resources\MedicamentResource;
use App\Http\Resources\ProfilMedicalResource;
use App\Models\ProfilMedical;
use App\Services\ProfilMedicalService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/**
 * ProfilMedicalController — Couche Présentation HTTP
 *
 * Thin controller (contrôleur mince) : aucune logique métier ici.
 * Responsabilités :
 * 1. Recevoir la requête HTTP validée par les FormRequests
 * 2. Déléguer la logique métier au ProfilMedicalService
 * 3. Transformer la réponse via les API Resources
 * 4. Retourner le JSON au format uniforme
 *
 * Format de réponse uniforme :
 * { "succes": true, "message": "...", "donnees": { ... } }
 *
 * Routes couvées :
 * ── Profil principal ──────────────────────────────────────────────────────
 * POST   /api/patients/{utilisateurId}/profil-medical         → creer()
 * GET    /api/patients/{utilisateurId}/profil-medical         → afficher()
 * PATCH  /api/patients/{utilisateurId}/profil-medical         → mettreAJour()
 * DELETE /api/patients/{utilisateurId}/profil-medical         → supprimer()
 * GET    /api/patients/{utilisateurId}/profil-medical/resume  → resume()
 *
 * ── Maladies chroniques ───────────────────────────────────────────────────
 * GET    /api/patients/{utilisateurId}/maladies               → listerMaladies()
 * POST   /api/patients/{utilisateurId}/maladies               → ajouterMaladie()
 * PATCH  /api/maladies/{maladieId}                            → mettreAJourMaladie()
 * DELETE /api/maladies/{maladieId}                            → supprimerMaladie()
 *
 * ── Médicaments ───────────────────────────────────────────────────────────
 * GET    /api/patients/{utilisateurId}/medicaments            → listerMedicaments()
 * POST   /api/patients/{utilisateurId}/medicaments            → ajouterMedicament()
 * PATCH  /api/medicaments/{medicamentId}                      → mettreAJourMedicament()
 * POST   /api/medicaments/{medicamentId}/arreter              → arreterMedicament()
 * DELETE /api/medicaments/{medicamentId}                      → supprimerMedicament()
 *
 * ── Allergies ─────────────────────────────────────────────────────────────
 * GET    /api/patients/{utilisateurId}/allergies              → listerAllergies()
 * POST   /api/patients/{utilisateurId}/allergies              → ajouterAllergie()
 * PATCH  /api/allergies/{allergieId}                          → mettreAJourAllergie()
 * DELETE /api/allergies/{allergieId}                          → supprimerAllergie()
 */
class ProfilMedicalController extends Controller
{
    /**
     * Injection du service via le conteneur IoC de Laravel.
     */
    public function __construct(
        private readonly ProfilMedicalService $profilService
    ) {}

    // =========================================================================
    // PROFIL MÉDICAL PRINCIPAL
    // =========================================================================

    /**
     * POST /api/patients/{utilisateurId}/profil-medical
     *
     * Crée le profil médical d'un patient.
     * Un patient ne peut avoir qu'un seul profil médical.
     *
     * @param  string  $utilisateurId  UUID du patient
     *
     * @response 201 {
     *   "succes": true,
     *   "message": "Profil médical créé avec succès.",
     *   "donnees": { "profil": { ... } }
     * }
     * @response 409 { "succes": false, "message": "Un profil médical existe déjà..." }
     */
    public function creer(RequeteCreerProfilMedical $requete, string $utilisateurId): JsonResponse
    {
        $profil = $this->profilService->creerProfil(
            utilisateurId: $utilisateurId,
            donnees: $requete->validated(),
        );

        return response()->json([
            'succes' => true,
            'message' => 'Profil médical créé avec succès.',
            'donnees' => ['profil' => new ProfilMedicalResource($profil)],
        ], 201);
    }

    /**
     * GET /api/patients/{utilisateurId}/profil-medical
     *
     * Retourne le profil médical complet d'un patient
     * (avec maladies, médicaments, allergies).
     */
    public function afficher(Request $requete, string $utilisateurId): JsonResponse
    {
        $profil = $this->profilService->obtenirProfil(
            utilisateurCibleId: $utilisateurId,
            demandeur: $requete->user(),
        );

        return response()->json([
            'succes' => true,
            'donnees' => ['profil' => new ProfilMedicalResource($profil)],
        ]);
    }

    /**
     * PATCH /api/patients/{utilisateurId}/profil-medical
     *
     * Met à jour partiellement le profil médical (PATCH).
     * Seuls les champs envoyés sont modifiés.
     */
    public function mettreAJour(
        RequeteMettreAJourProfilMedical $requete,
        string $utilisateurId
    ): JsonResponse {
        $profil = $this->profilService->mettreAJourProfil(
            utilisateurCibleId: $utilisateurId,
            donnees: $requete->validated(),
            demandeur: $requete->user(),
        );

        return response()->json([
            'succes' => true,
            'message' => 'Profil médical mis à jour avec succès.',
            'donnees' => ['profil' => new ProfilMedicalResource($profil)],
        ]);
    }

    /**
     * DELETE /api/patients/{utilisateurId}/profil-medical
     *
     * Supprime (soft delete) le profil médical.
     * Réservé aux administrateurs.
     */
    public function supprimer(Request $requete, string $utilisateurId): JsonResponse
    {
        $profil = $this->profilService->obtenirProfil($utilisateurId, $requete->user());
        $this->profilService->mettreAJourProfil($utilisateurId, [], $requete->user());

        // Suppression via le repository directement (action admin)
        // Dans une vraie implémentation, passer par une méthode dédiée du service
        $profil->delete();

        return response()->json([
            'succes' => true,
            'message' => 'Profil médical supprimé avec succès.',
        ]);
    }

    /**
     * GET /api/patients/{utilisateurId}/profil-medical/resume
     *
     * Retourne un résumé condensé du profil médical.
     * Utilisé pour le dashboard médecin et les notifications d'urgence.
     */
    public function resume(Request $requete, string $utilisateurId): JsonResponse
    {
        $resume = $this->profilService->obtenirResumeMedical(
            utilisateurId: $utilisateurId,
            demandeur: $requete->user(),
        );

        return response()->json([
            'succes' => true,
            'donnees' => ['resume' => $resume],
        ]);
    }

    // =========================================================================
    // MALADIES CHRONIQUES
    // =========================================================================

    /**
     * GET /api/patients/{utilisateurId}/maladies
     *
     * Liste toutes les maladies chroniques d'un patient.
     * Query param : ?actif_seulement=true pour filtrer les maladies actives.
     */
    public function listerMaladies(Request $requete, string $utilisateurId): JsonResponse
    {
        $actifSeulement = $requete->boolean('actif_seulement', false);

        $maladies = $this->profilService->listerMaladies(
            utilisateurId: $utilisateurId,
            actifSeulement: $actifSeulement,
            demandeur: $requete->user(),
        );

        return response()->json([
            'succes' => true,
            'donnees' => ['maladies' => MaladieChroniquesResource::collection($maladies)],
        ]);
    }

    /**
     * POST /api/patients/{utilisateurId}/maladies
     *
     * Ajoute une maladie chronique au profil du patient.
     */
    public function ajouterMaladie(
        RequeteAjouterMaladie $requete,
        string $utilisateurId
    ): JsonResponse {
        $maladie = $this->profilService->ajouterMaladie(
            utilisateurId: $utilisateurId,
            donnees: $requete->validated(),
            demandeur: $requete->user(),
        );

        return response()->json([
            'succes' => true,
            'message' => "La maladie \"{$maladie->nom}\" a été ajoutée au profil.",
            'donnees' => ['maladie' => new MaladieChroniquesResource($maladie)],
        ], 201);
    }

    /**
     * PATCH /api/maladies/{maladieId}
     *
     * Met à jour une maladie chronique spécifique.
     *
     * @param  string  $maladieId  UUID de la maladie
     */
    public function mettreAJourMaladie(
        RequeteMettreAJourMaladie $requete,
        string $maladieId
    ): JsonResponse {
        $maladie = $this->profilService->mettreAJourMaladie(
            maladieId: $maladieId,
            donnees: $requete->validated(),
            demandeur: $requete->user(),
        );

        return response()->json([
            'succes' => true,
            'message' => 'Maladie mise à jour avec succès.',
            'donnees' => ['maladie' => new MaladieChroniquesResource($maladie)],
        ]);
    }

    /**
     * DELETE /api/maladies/{maladieId}
     *
     * Supprime une maladie chronique (soft delete).
     */
    public function supprimerMaladie(Request $requete, string $maladieId): JsonResponse
    {
        $this->profilService->supprimerMaladie($maladieId, $requete->user());

        return response()->json([
            'succes' => true,
            'message' => 'Maladie supprimée avec succès.',
        ]);
    }

    // =========================================================================
    // MÉDICAMENTS
    // =========================================================================

    /**
     * GET /api/patients/{utilisateurId}/medicaments
     *
     * Liste les médicaments du patient.
     * Query params :
     * - ?actif_seulement=true  → uniquement les traitements en cours
     * - ?expirant_bientot=true → médicaments expirant dans les 7 jours
     */
    public function listerMedicaments(Request $requete, string $utilisateurId): JsonResponse
    {
        $actifSeulement = $requete->boolean('actif_seulement', false);

        // Si ?expirant_bientot=true, retourner seulement les médicaments expirant bientôt
        if ($requete->boolean('expirant_bientot', false)) {
            $medicaments = $this->profilService->medicamentsExpirantBientot(
                utilisateurId: $utilisateurId,
                demandeur: $requete->user(),
                joursAvance: (int) $requete->get('jours', 7),
            );
        } else {
            $medicaments = $this->profilService->listerMedicaments(
                utilisateurId: $utilisateurId,
                actifSeulement: $actifSeulement,
                demandeur: $requete->user(),
            );
        }

        return response()->json([
            'succes' => true,
            'donnees' => ['medicaments' => MedicamentResource::collection($medicaments)],
        ]);
    }

    /**
     * POST /api/patients/{utilisateurId}/medicaments
     *
     * Ajoute un médicament au profil du patient.
     */
    public function ajouterMedicament(
        RequeteAjouterMedicament $requete,
        string $utilisateurId
    ): JsonResponse {
        $medicament = $this->profilService->ajouterMedicament(
            utilisateurId: $utilisateurId,
            donnees: $requete->validated(),
            demandeur: $requete->user(),
        );

        return response()->json([
            'succes' => true,
            'message' => "Le médicament \"{$medicament->nom}\" a été ajouté au profil.",
            'donnees' => ['medicament' => new MedicamentResource($medicament)],
        ], 201);
    }

    /**
     * PATCH /api/medicaments/{medicamentId}
     *
     * Met à jour un médicament spécifique.
     */
    public function mettreAJourMedicament(
        RequeteMettreAJourMedicament $requete,
        string $medicamentId
    ): JsonResponse {
        $medicament = $this->profilService->mettreAJourMedicament(
            medicamentId: $medicamentId,
            donnees: $requete->validated(),
            demandeur: $requete->user(),
        );

        return response()->json([
            'succes' => true,
            'message' => 'Médicament mis à jour avec succès.',
            'donnees' => ['medicament' => new MedicamentResource($medicament)],
        ]);
    }

    /**
     * POST /api/medicaments/{medicamentId}/arreter
     *
     * Arrête un traitement médicamenteux (le marque comme inactif).
     * Préférable à la suppression pour conserver l'historique.
     */
    public function arreterMedicament(Request $requete, string $medicamentId): JsonResponse
    {
        $medicament = $this->profilService->arreterMedicament($medicamentId, $requete->user());

        return response()->json([
            'succes' => true,
            'message' => "Le traitement \"{$medicament->nom}\" a été arrêté.",
            'donnees' => ['medicament' => new MedicamentResource($medicament)],
        ]);
    }

    /**
     * DELETE /api/medicaments/{medicamentId}
     *
     * Supprime un médicament (soft delete).
     * Préférer arreterMedicament() pour conserver l'historique.
     */
    public function supprimerMedicament(Request $requete, string $medicamentId): JsonResponse
    {
        $this->profilService->supprimerMedicament($medicamentId, $requete->user());

        return response()->json([
            'succes' => true,
            'message' => 'Médicament supprimé avec succès.',
        ]);
    }

    // =========================================================================
    // ALLERGIES
    // =========================================================================

    /**
     * GET /api/patients/{utilisateurId}/allergies
     *
     * Liste toutes les allergies d'un patient.
     * Les allergies sévères apparaissent en premier.
     */
    public function listerAllergies(Request $requete, string $utilisateurId): JsonResponse
    {
        $allergies = $this->profilService->listerAllergies(
            utilisateurId: $utilisateurId,
            demandeur: $requete->user(),
        );

        return response()->json([
            'succes' => true,
            'donnees' => ['allergies' => AllergieResource::collection($allergies)],
        ]);
    }

    /**
     * POST /api/patients/{utilisateurId}/allergies
     *
     * Ajoute une allergie au profil du patient.
     * ATTENTION : les allergies sévères déclenchent une notification d'urgence.
     */
    public function ajouterAllergie(
        RequeteAjouterAllergie $requete,
        string $utilisateurId
    ): JsonResponse {
        $allergie = $this->profilService->ajouterAllergie(
            utilisateurId: $utilisateurId,
            donnees: $requete->validated(),
            demandeur: $requete->user(),
        );

        $message = "L'allergie à \"{$allergie->substance}\" a été ajoutée.";

        // Message spécial pour les allergies sévères
        if ($allergie->gravite->value === 'severe') {
            $message .= ' ⚠️ Allergie sévère : une notification a été envoyée au médecin traitant.';
        }

        return response()->json([
            'succes' => true,
            'message' => $message,
            'donnees' => ['allergie' => new AllergieResource($allergie)],
        ], 201);
    }

    /**
     * PATCH /api/allergies/{allergieId}
     *
     * Met à jour une allergie spécifique.
     */
    public function mettreAJourAllergie(
        RequeteMettreAJourAllergie $requete,
        string $allergieId
    ): JsonResponse {
        $allergie = $this->profilService->mettreAJourAllergie(
            allergieId: $allergieId,
            donnees: $requete->validated(),
            demandeur: $requete->user(),
        );

        return response()->json([
            'succes' => true,
            'message' => 'Allergie mise à jour avec succès.',
            'donnees' => ['allergie' => new AllergieResource($allergie)],
        ]);
    }

    /**
     * DELETE /api/allergies/{allergieId}
     *
     * Supprime une allergie (soft delete).
     */
    public function supprimerAllergie(Request $requete, string $allergieId): JsonResponse
    {
        $this->profilService->supprimerAllergie($allergieId, $requete->user());

        return response()->json([
            'succes' => true,
            'message' => 'Allergie supprimée avec succès.',
        ]);
    }

    // =========================================================================
    // Support méthodes pour Flutter (où profilId est utilisé à la place de utilisateurId)
    // =========================================================================

    public function ajouterAllergieFlutter(RequeteAjouterAllergie $requete, string $profilId): JsonResponse
    {
        $profil = ProfilMedical::findOrFail($profilId);

        return $this->ajouterAllergie($requete, $profil->utilisateur_id);
    }

    public function ajouterMaladieFlutter(RequeteAjouterMaladie $requete, string $profilId): JsonResponse
    {
        $profil = ProfilMedical::findOrFail($profilId);

        return $this->ajouterMaladie($requete, $profil->utilisateur_id);
    }

    public function ajouterMedicamentFlutter(RequeteAjouterMedicament $requete, string $profilId): JsonResponse
    {
        $profil = ProfilMedical::findOrFail($profilId);

        return $this->ajouterMedicament($requete, $profil->utilisateur_id);
    }
}
