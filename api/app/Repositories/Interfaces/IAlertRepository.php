<?php

namespace App\Repositories\Interfaces;

use App\Models\Alerte;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Database\Eloquent\Collection;

/**
 * ============================================================
 * Interface IAlertRepository
 * ============================================================
 *
 * Contrat de persistance pour les alertes médicales.
 *
 * Principe SOLID — D (Dependency Inversion) :
 *   Le AlerteService dépend de cette interface abstraite.
 *   L'implémentation concrète (Eloquent) est injectée
 *   via le conteneur IoC de Laravel (AppServiceProvider).
 *
 * Cela permet :
 *   - Des tests unitaires avec un FakeAlertRepository
 *   - Le changement de SGBD sans toucher aux services
 * ============================================================
 */
interface IAlertRepository
{
    /**
     * Crée une nouvelle alerte en base.
     *
     * @param  array  $donnees  Données validées (patient_id, niveau, message…)
     * @return Alerte L'alerte créée avec UUID
     */
    public function creer(array $donnees): Alerte;

    /**
     * Trouve une alerte par son UUID (avec relations chargées).
     */
    public function trouverParId(string $id): ?Alerte;

    /**
     * Met à jour une alerte existante.
     */
    public function mettreAJour(string $id, array $donnees): Alerte;

    /**
     * Retourne les alertes actives (non clôturées) d'un patient.
     * Triées par criticité décroissante (URGENCE en premier).
     */
    public function alertesActives(string $patientId): Collection;

    /**
     * Retourne l'historique paginé des alertes d'un patient.
     *
     * @param  array  $filtres  ['niveau' => ..., 'statut' => ..., 'date_debut' => ...]
     */
    public function historique(
        string $patientId,
        array $filtres = [],
        int $parPage = 15
    ): LengthAwarePaginator;

    /**
     * Retourne les alertes non acquittées d'un patient depuis N minutes.
     * Utilisé par le scheduler pour la ré-escalade automatique.
     *
     * @param  int  $depuisMinutes  Durée seuil de non-acquittement
     */
    public function alertesNonAcquitteesDepuis(int $depuisMinutes): Collection;

    /**
     * Retourne les alertes d'urgence actives pour le dashboard médecin.
     * Filtrées par les patients affectés au médecin.
     *
     * @param  string  $medecinId  UUID du médecin
     */
    public function urgencesActivesPourMedecin(string $medecinId): Collection;

    /**
     * Compte les alertes actives d'un patient par niveau.
     * Utilisé pour les badges de notification dans Flutter.
     *
     * @return array ['urgence' => int, 'avertissement' => int, 'total' => int]
     */
    public function compterAlertesActives(string $patientId): array;

    /**
     * Résout automatiquement les alertes d'un type de paramètre
     * quand une mesure normale est enregistrée.
     *
     * @param  string  $patientId  UUID du patient
     * @param  string  $typeParametre  Valeur de TypeParametreVital
     * @return int Nombre d'alertes résolues
     */
    public function resoudreAlertesParParametre(string $patientId, string $typeParametre): int;

    /**
     * Retourne les statistiques d'alertes pour le tableau de bord admin.
     *
     * @return array Statistiques globales du système
     */
    public function statistiquesGlobales(): array;
}
