<?php

namespace App\Services;

use App\Exceptions\OperationNonAutoriseeException;
use App\Exceptions\ProfilDejaExistantException;
use App\Exceptions\ProfilMedicalIntrouvableException;
use App\Models\Allergie;
use App\Models\MaladieChronique;
use App\Models\Medicament;
use App\Models\ProfilMedical;
use App\Models\Utilisateur;
use App\Repositories\Interfaces\IProfilMedicalRepository;
use Carbon\Carbon;
use Illuminate\Database\Eloquent\Collection;

/**
 * Service ProfilMedicalService — Couche Métier (Domain Layer)
 *
 * Contient TOUTE la logique métier du module Profil Médical.
 * Principe SRP (SOLID) : ce service ne gère QUE le profil médical.
 *
 * Règles métier gérées ici :
 * - Un patient ne peut avoir qu'un seul profil médical (unicité)
 * - Un médecin peut consulter les profils de SES patients uniquement
 * - Un admin peut consulter et modifier tous les profils
 * - Un patient ne peut voir que SON propre profil
 * - La famille ne voit que le profil de base (pas les détails médicaux)
 * - Les allergies sévères déclenchent une notification immédiate
 * - Le calcul d'IMC et les catégories OMS sont centralisés ici
 *
 * @see IProfilMedicalRepository  Pour les opérations de persistance
 */
class ProfilMedicalService
{
    /**
     * Injection de dépendances via le constructeur.
     * Le service reçoit l'abstraction (interface), jamais la classe concrète.
     */
    public function __construct(
        private readonly IProfilMedicalRepository $profilRepository,
        private readonly NotificationService $notificationService // Pour les alertes allergies
    ) {}

    // =========================================================================
    // PROFIL MÉDICAL PRINCIPAL
    // =========================================================================

    /**
     * Crée le profil médical d'un patient.
     *
     * Règle métier : un utilisateur ne peut avoir qu'UN seul profil médical.
     * Si un profil existe déjà, on lève une exception métier.
     *
     * @param  string  $utilisateurId  UUID du patient
     * @param  array  $donnees  Données du profil validées
     *
     * @throws ProfilDejaExistantException Si un profil existe déjà
     */
    public function creerProfil(string $utilisateurId, array $donnees): ProfilMedical
    {
        // Règle métier : unicité du profil par utilisateur
        if ($this->profilRepository->profilExiste($utilisateurId)) {
            throw new ProfilDejaExistantException(
                'Un profil médical existe déjà pour cet utilisateur. Utilisez la mise à jour.'
            );
        }

        // Calcul automatique de l'âge si date_naissance fournie
        if (! empty($donnees['date_naissance']) && empty($donnees['age'])) {
            $donnees['age'] = Carbon::parse($donnees['date_naissance'])->age;
        }

        // Initialisation du flag profil_complet
        $donnees['profil_complet'] = $this->evaluerCompletudeInitiale($donnees);

        return $this->profilRepository->creerProfil($utilisateurId, $donnees);
    }

    /**
     * Récupère le profil médical d'un utilisateur avec contrôle d'accès.
     *
     * Règles d'accès :
     * - Admin   : accès à tout profil
     * - Médecin : accès aux profils de SES patients
     * - Patient : accès à SON propre profil uniquement
     * - Famille : accès au profil de base (sans maladies/médicaments détaillés)
     *
     * @param  string  $utilisateurCibleId  UUID du patient dont on veut le profil
     * @param  Utilisateur  $demandeur  L'utilisateur qui fait la requête
     *
     * @throws ProfilMedicalIntrouvableException
     * @throws OperationNonAutoriseeException
     */
    public function obtenirProfil(string $utilisateurCibleId, Utilisateur $demandeur): ProfilMedical
    {
        // Vérification de l'autorisation d'accès
        $this->verifierDroitLecture($utilisateurCibleId, $demandeur);

        $profil = $this->profilRepository->trouverParUtilisateur($utilisateurCibleId);

        if (! $profil) {
            throw new ProfilMedicalIntrouvableException(
                'Aucun profil médical trouvé pour cet utilisateur.'
            );
        }

        return $profil;
    }

    /**
     * Met à jour les données de base du profil médical.
     *
     * Règles :
     * - Le patient peut modifier son propre profil
     * - Le médecin peut modifier les profils de SES patients (notes, seuils)
     * - L'admin peut tout modifier
     *
     *
     * @throws ProfilMedicalIntrouvableException
     * @throws OperationNonAutoriseeException
     */
    public function mettreAJourProfil(
        string $utilisateurCibleId,
        array $donnees,
        Utilisateur $demandeur
    ): ProfilMedical {
        // Vérification des droits d'écriture
        $this->verifierDroitEcriture($utilisateurCibleId, $demandeur);

        $profil = $this->profilRepository->trouverParUtilisateur($utilisateurCibleId);

        if (! $profil) {
            throw new ProfilMedicalIntrouvableException(
                'Profil médical introuvable. Créez d\'abord le profil.'
            );
        }

        // Recalcul de l'âge si la date de naissance change
        if (! empty($donnees['date_naissance'])) {
            $donnees['age'] = now()->diffInYears($donnees['date_naissance']);
        }

        // Mise à jour du flag profil_complet après modification
        $donneesMerged = array_merge($profil->toArray(), $donnees);
        $donnees['profil_complet'] = $this->evaluerCompletudeInitiale($donneesMerged);

        return $this->profilRepository->mettreAJourProfil($profil->id, $donnees);
    }

    /**
     * Retourne le résumé médical condensé d'un patient.
     * Utilisé pour les alertes, notifications et dashboard médecin.
     */
    public function obtenirResumeMedical(string $utilisateurId, Utilisateur $demandeur): array
    {
        $profil = $this->obtenirProfil($utilisateurId, $demandeur);

        return [
            'profil_id' => $profil->id,
            'groupe_sanguin' => $profil->groupe_sanguin?->value,
            'sexe' => $profil->sexe?->value,
            'age' => $profil->age_calcule,
            'imc' => $profil->imc,
            'categorie_imc' => $profil->categorie_imc,
            'poids_kg' => $profil->poids_kg,
            'taille_cm' => $profil->taille_cm,
            'allergies_severes' => $profil->allergiesSeveres()
                ->pluck('substance')
                ->toArray(),
            'nb_maladies_actives' => $profil->maladiesChroniques()->where('actif', true)->count(),
            'nb_medicaments_actifs' => $profil->medicamentsActifs()->count(),
            'profil_complet' => $profil->est_complet_pour_monitoring,
            'contact_urgence' => [
                'nom' => $profil->contact_urgence_nom,
                'tel' => $profil->contact_urgence_tel,
                'lien' => $profil->contact_urgence_lien,
            ],
        ];
    }

    // =========================================================================
    // MALADIES CHRONIQUES
    // =========================================================================

    /**
     * Ajoute une maladie chronique au profil d'un patient.
     *
     * @param  string  $utilisateurId  UUID du patient
     * @param  array  $donnees  Données de la maladie validées
     *
     * @throws ProfilMedicalIntrouvableException
     * @throws OperationNonAutoriseeException
     */
    public function ajouterMaladie(
        string $utilisateurId,
        array $donnees,
        Utilisateur $demandeur
    ): MaladieChronique {
        $this->verifierDroitEcriture($utilisateurId, $demandeur);

        $profil = $this->obtenirProfilOuEchouer($utilisateurId);

        return $this->profilRepository->ajouterMaladie($profil->id, $donnees);
    }

    /**
     * Met à jour une maladie chronique.
     */
    public function mettreAJourMaladie(
        string $maladieId,
        array $donnees,
        Utilisateur $demandeur
    ): MaladieChronique {
        $maladie = $this->obtenirMaladieOuEchouer($maladieId);
        $this->verifierDroitEcritureSurProfil($maladie->profil_medical_id, $demandeur);

        return $this->profilRepository->mettreAJourMaladie($maladieId, $donnees);
    }

    /**
     * Supprime une maladie chronique.
     */
    public function supprimerMaladie(string $maladieId, Utilisateur $demandeur): bool
    {
        $maladie = $this->obtenirMaladieOuEchouer($maladieId);
        $this->verifierDroitEcritureSurProfil($maladie->profil_medical_id, $demandeur);

        return $this->profilRepository->supprimerMaladie($maladieId);
    }

    /**
     * Liste les maladies chroniques d'un patient.
     */
    public function listerMaladies(
        string $utilisateurId,
        bool $actifSeulement,
        Utilisateur $demandeur
    ): Collection {
        $this->verifierDroitLecture($utilisateurId, $demandeur);
        $profil = $this->obtenirProfilOuEchouer($utilisateurId);

        return $this->profilRepository->listerMaladies($profil->id, $actifSeulement);
    }

    // =========================================================================
    // MÉDICAMENTS
    // =========================================================================

    /**
     * Ajoute un médicament au profil du patient.
     */
    public function ajouterMedicament(
        string $utilisateurId,
        array $donnees,
        Utilisateur $demandeur
    ): Medicament {
        $this->verifierDroitEcriture($utilisateurId, $demandeur);
        $profil = $this->obtenirProfilOuEchouer($utilisateurId);

        // Activation automatique si pas de date de fin ou date de fin future
        $donnees['actif'] = empty($donnees['date_fin'])
            || now()->isBefore($donnees['date_fin']);

        return $this->profilRepository->ajouterMedicament($profil->id, $donnees);
    }

    /**
     * Met à jour un médicament.
     */
    public function mettreAJourMedicament(
        string $medicamentId,
        array $donnees,
        Utilisateur $demandeur
    ): Medicament {
        $medicament = $this->obtenirMedicamentOuEchouer($medicamentId);
        $this->verifierDroitEcritureSurProfil($medicament->profil_medical_id, $demandeur);

        // Mise à jour automatique du statut actif selon la date de fin
        if (isset($donnees['date_fin'])) {
            $donnees['actif'] = now()->isBefore($donnees['date_fin']);
        }

        return $this->profilRepository->mettreAJourMedicament($medicamentId, $donnees);
    }

    /**
     * Arrête un traitement médicamenteux (marque comme inactif).
     */
    public function arreterMedicament(string $medicamentId, Utilisateur $demandeur): Medicament
    {
        $medicament = $this->obtenirMedicamentOuEchouer($medicamentId);
        $this->verifierDroitEcritureSurProfil($medicament->profil_medical_id, $demandeur);

        return $this->profilRepository->mettreAJourMedicament($medicamentId, [
            'actif' => false,
            'date_fin' => now(),
        ]);
    }

    /**
     * Supprime un médicament.
     */
    public function supprimerMedicament(string $medicamentId, Utilisateur $demandeur): bool
    {
        $medicament = $this->obtenirMedicamentOuEchouer($medicamentId);
        $this->verifierDroitEcritureSurProfil($medicament->profil_medical_id, $demandeur);

        return $this->profilRepository->supprimerMedicament($medicamentId);
    }

    /**
     * Liste les médicaments d'un patient.
     */
    public function listerMedicaments(
        string $utilisateurId,
        bool $actifSeulement,
        Utilisateur $demandeur
    ): Collection {
        $this->verifierDroitLecture($utilisateurId, $demandeur);
        $profil = $this->obtenirProfilOuEchouer($utilisateurId);

        return $this->profilRepository->listerMedicaments($profil->id, $actifSeulement);
    }

    /**
     * Retourne les médicaments arrivant à expiration (pour alertes rappel).
     */
    public function medicamentsExpirantBientot(
        string $utilisateurId,
        Utilisateur $demandeur,
        int $joursAvance = 7
    ): Collection {
        $this->verifierDroitLecture($utilisateurId, $demandeur);
        $profil = $this->obtenirProfilOuEchouer($utilisateurId);

        return $this->profilRepository->medicamentsExpirantBientot($profil->id, $joursAvance);
    }

    // =========================================================================
    // ALLERGIES
    // =========================================================================

    /**
     * Ajoute une allergie au profil du patient.
     *
     * Règle métier spéciale : si l'allergie est SÉVÈRE, une notification
     * d'urgence est envoyée au médecin traitant et à la famille.
     */
    public function ajouterAllergie(
        string $utilisateurId,
        array $donnees,
        Utilisateur $demandeur
    ): Allergie {
        $this->verifierDroitEcriture($utilisateurId, $demandeur);
        $profil = $this->obtenirProfilOuEchouer($utilisateurId);

        $allergie = $this->profilRepository->ajouterAllergie($profil->id, $donnees);

        // Règle métier : notification immédiate pour les allergies sévères
        if ($donnees['gravite'] === 'severe') {
            $this->notificationService->notifierAllergieUrgente(
                $profil->utilisateur_id,
                $allergie
            );
        }

        return $allergie;
    }

    /**
     * Met à jour une allergie.
     */
    public function mettreAJourAllergie(
        string $allergieId,
        array $donnees,
        Utilisateur $demandeur
    ): Allergie {
        $allergie = $this->obtenirAllergieOuEchouer($allergieId);
        $this->verifierDroitEcritureSurProfil($allergie->profil_medical_id, $demandeur);

        $allergieMAJ = $this->profilRepository->mettreAJourAllergie($allergieId, $donnees);

        // Notification si la gravité est passée à "severe"
        if (isset($donnees['gravite']) && $donnees['gravite'] === 'severe'
            && $allergie->gravite->value !== 'severe') {
            $profil = $allergie->profilMedical;
            $this->notificationService->notifierAllergieUrgente(
                $profil->utilisateur_id,
                $allergieMAJ
            );
        }

        return $allergieMAJ;
    }

    /**
     * Supprime une allergie.
     */
    public function supprimerAllergie(string $allergieId, Utilisateur $demandeur): bool
    {
        $allergie = $this->obtenirAllergieOuEchouer($allergieId);
        $this->verifierDroitEcritureSurProfil($allergie->profil_medical_id, $demandeur);

        return $this->profilRepository->supprimerAllergie($allergieId);
    }

    /**
     * Liste les allergies d'un patient.
     */
    public function listerAllergies(string $utilisateurId, Utilisateur $demandeur): Collection
    {
        $this->verifierDroitLecture($utilisateurId, $demandeur);
        $profil = $this->obtenirProfilOuEchouer($utilisateurId);

        return $this->profilRepository->listerAllergies($profil->id);
    }

    // =========================================================================
    // MÉTHODES PRIVÉES — CONTRÔLE D'ACCÈS (RBAC)
    // =========================================================================

    /**
     * Vérifie que le demandeur a le droit de LIRE le profil cible.
     *
     * @throws OperationNonAutoriseeException
     */
    private function verifierDroitLecture(string $utilisateurCibleId, Utilisateur $demandeur): void
    {
        // Admin : accès total
        if ($demandeur->aLaRole('admin')) {
            return;
        }

        // Patient : son propre profil uniquement
        if ($demandeur->aLaRole('patient') && $demandeur->id === $utilisateurCibleId) {
            return;
        }

        // Médecin : uniquement ses patients affectés
        if ($demandeur->aLaRole('medecin')) {
            $estSonPatient = $demandeur->patients()
                ->where('utilisateurs.id', $utilisateurCibleId)
                ->exists();

            if ($estSonPatient) {
                return;
            }
        }

        // Famille : accès limité à leur patient affecté
        if ($demandeur->aLaRole('famille')) {
            $estSonPatient = $demandeur->patients()
                ->where('utilisateurs.id', $utilisateurCibleId)
                ->exists();

            if ($estSonPatient) {
                return; // La famille voit le profil de base (filtré dans la Resource)
            }
        }

        throw new OperationNonAutoriseeException(
            'Vous n\'avez pas l\'autorisation de consulter ce profil médical.'
        );
    }

    /**
     * Vérifie que le demandeur a le droit d'ÉCRIRE sur le profil cible.
     *
     * @throws OperationNonAutoriseeException
     */
    private function verifierDroitEcriture(string $utilisateurCibleId, Utilisateur $demandeur): void
    {
        // Admin : accès total
        if ($demandeur->aLaRole('admin')) {
            return;
        }

        // Patient : son propre profil uniquement
        if ($demandeur->aLaRole('patient') && $demandeur->id === $utilisateurCibleId) {
            return;
        }

        // Médecin : uniquement ses patients affectés
        if ($demandeur->aLaRole('medecin')) {
            $estSonPatient = $demandeur->patients()
                ->where('utilisateurs.id', $utilisateurCibleId)
                ->exists();

            if ($estSonPatient) {
                return;
            }
        }

        // Famille : PAS de droit d'écriture sur les données médicales
        throw new OperationNonAutoriseeException(
            'Vous n\'avez pas l\'autorisation de modifier ce profil médical.'
        );
    }

    /**
     * Vérifie les droits d'écriture à partir d'un ID de profil médical.
     */
    private function verifierDroitEcritureSurProfil(string $profilId, Utilisateur $demandeur): void
    {
        $profil = ProfilMedical::findOrFail($profilId);
        $this->verifierDroitEcriture($profil->utilisateur_id, $demandeur);
    }

    // =========================================================================
    // MÉTHODES PRIVÉES — HELPERS
    // =========================================================================

    /**
     * Récupère un profil médical ou lève une exception.
     *
     * @throws ProfilMedicalIntrouvableException
     */
    private function obtenirProfilOuEchouer(string $utilisateurId): ProfilMedical
    {
        $profil = $this->profilRepository->trouverParUtilisateur($utilisateurId);

        if (! $profil) {
            throw new ProfilMedicalIntrouvableException(
                'Profil médical introuvable pour cet utilisateur.'
            );
        }

        return $profil;
    }

    /**
     * Récupère une maladie ou lève une exception.
     *
     * @throws ProfilMedicalIntrouvableException
     */
    private function obtenirMaladieOuEchouer(string $maladieId): MaladieChronique
    {
        $maladie = $this->profilRepository->trouverMaladie($maladieId);

        if (! $maladie) {
            throw new ProfilMedicalIntrouvableException('Maladie chronique introuvable.');
        }

        return $maladie;
    }

    /**
     * Récupère un médicament ou lève une exception.
     *
     * @throws ProfilMedicalIntrouvableException
     */
    private function obtenirMedicamentOuEchouer(string $medicamentId): Medicament
    {
        $medicament = $this->profilRepository->trouverMedicament($medicamentId);

        if (! $medicament) {
            throw new ProfilMedicalIntrouvableException('Médicament introuvable.');
        }

        return $medicament;
    }

    /**
     * Récupère une allergie ou lève une exception.
     *
     * @throws ProfilMedicalIntrouvableException
     */
    private function obtenirAllergieOuEchouer(string $allergieId): Allergie
    {
        $allergie = $this->profilRepository->trouverAllergie($allergieId);

        if (! $allergie) {
            throw new ProfilMedicalIntrouvableException('Allergie introuvable.');
        }

        return $allergie;
    }

    /**
     * Évalue si le profil est suffisamment complet pour le monitoring.
     * Critères minimaux : sexe + (âge ou date_naissance) + poids + taille.
     */
    private function evaluerCompletudeInitiale(array $donnees): bool
    {
        return ! empty($donnees['sexe'])
            && (! empty($donnees['age']) || ! empty($donnees['date_naissance']))
            && ! empty($donnees['poids_kg'])
            && ! empty($donnees['taille_cm']);
    }
}
