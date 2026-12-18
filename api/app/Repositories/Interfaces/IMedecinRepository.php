<?php

namespace App\Repositories\Interfaces;

use App\Models\Utilisateur;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Database\Eloquent\Collection;

/**
 * ============================================================
 * Interface IMedecinRepository
 * ============================================================
 *
 * Contrat de persistance dédié aux opérations du tableau de bord
 * médecin dans HealthMonitor.
 *
 * Pourquoi une interface séparée de IUtilisateurRepository ?
 * ─────────────────────────────────────────────────────────────
 * Principe SOLID — I (Interface Segregation) :
 *   IUtilisateurRepository couvre le CRUD générique de tous
 *   les utilisateurs (admin, patient, famille…).
 *   IMedecinRepository expose des requêtes MÉTIER spécifiques
 *   au domaine médecin : liste de patients affectés, recherche
 *   clinique, agrégation de données vitales, etc.
 *
 * Principe SOLID — D (Dependency Inversion) :
 *   DashboardMedecinService dépend de cette abstraction, jamais
 *   de l'implémentation Eloquent concrète. Testabilité garantie.
 * ============================================================
 */
interface IMedecinRepository
{
    /**
     * Retourne la liste paginée des patients affectés à un médecin.
     *
     * Supporte les filtres de recherche clinique :
     *   - 'recherche'    : nom, prénom ou email du patient (ILIKE)
     *   - 'statut_alerte': 'avec_urgence' | 'avec_avertissement' | 'normal'
     *   - 'statut_compte': 'actif' | 'suspendu'
     *   - 'date_debut'   : filtre sur la date d'affectation
     *
     * @param  string  $medecinId  UUID du médecin connecté
     * @param  array  $filtres  Critères de filtrage / recherche
     * @param  int  $parPage  Nombre d'éléments par page
     */
    public function listerPatients(
        string $medecinId,
        array $filtres = [],
        int $parPage = 15
    ): LengthAwarePaginator;

    /**
     * Retourne un patient spécifique, uniquement s'il est affecté
     * au médecin demandeur.
     *
     * Charge les relations nécessaires au détail clinique :
     *   - profilMedical
     *   - seuils d'alerte personnalisés
     *   - dernières mesures vitales
     *   - alertes actives
     *
     * @param  string  $medecinId  UUID du médecin
     * @param  string  $patientId  UUID du patient
     * @return Utilisateur|null Null si le patient n'est pas affecté à ce médecin
     */
    public function trouverPatient(string $medecinId, string $patientId): ?Utilisateur;

    /**
     * Vérifie si un patient est bien affecté à un médecin.
     * Utilisé pour les contrôles d'autorisation.
     */
    public function estPatientDuMedecin(string $medecinId, string $patientId): bool;

    /**
     * Retourne les statistiques globales de la patientèle du médecin.
     *
     * Structure retournée :
     * [
     *   'total_patients'          => int,
     *   'patients_avec_urgence'   => int,
     *   'patients_avec_alerte'    => int,
     *   'patients_stables'        => int,
     *   'total_mesures_semaine'   => int,
     *   'total_alertes_semaine'   => int,
     *   'taux_observance'         => float,  // % patients avec mesure cette semaine
     * ]
     */
    public function statistiquesGlobales(string $medecinId): array;

    /**
     * Retourne les patients ayant des urgences actives,
     * triés par ordre de criticité (urgence la plus récente d'abord).
     */
    public function patientsAvecUrgenceActive(string $medecinId): Collection;

    /**
     * Retourne les données agrégées pour le rapport mensuel d'un patient.
     * Utilisé pour générer les rapports PDF / exports.
     *
     * @param  string  $medecinId  UUID du médecin (vérification d'accès)
     * @param  string  $patientId  UUID du patient
     * @param  int  $mois  Mois (1-12)
     * @param  int  $annee  Année (ex: 2025)
     */
    public function donneesRapportMensuel(
        string $medecinId,
        string $patientId,
        int $mois,
        int $annee
    ): array;
}
