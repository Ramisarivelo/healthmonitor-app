<?php

namespace App\Repositories\Eloquent;

use App\Models\Allergie;
use App\Models\MaladieChronique;
use App\Models\Medicament;
use App\Models\ProfilMedical;
use App\Repositories\Interfaces\IProfilMedicalRepository;
use Illuminate\Database\Eloquent\Collection;

/**
 * ProfilMedicalRepository — Implémentation Eloquent
 *
 * Principe SOLID — O (Open/Closed) :
 * Toutes les requêtes SQL/Eloquent du module profil médical sont centralisées ici.
 * Les Services ne savent pas comment les données sont récupérées.
 *
 * Eager Loading systématique pour éviter le problème N+1 :
 * Chaque requête de profil charge les relations nécessaires en une seule requête.
 */
class ProfilMedicalRepository implements IProfilMedicalRepository
{
    /**
     * Relations chargées systématiquement avec le profil complet.
     * Évite le problème N+1 pour les cas d'usage courants.
     */
    private const RELATIONS_COMPLETES = [
        'maladiesChroniques',
        'medicamentsActifs',
        'allergies',
        'medecinTraitant:id,nom,prenom,email',  // Seulement les champs utiles du médecin
    ];

    // =========================================================================
    // PROFIL MÉDICAL PRINCIPAL
    // =========================================================================

    /**
     * {@inheritdoc}
     */
    public function creerProfil(string $utilisateurId, array $donnees): ProfilMedical
    {
        // On force l'utilisateur_id pour éviter toute injection
        $donnees['utilisateur_id'] = $utilisateurId;

        $profil = ProfilMedical::create($donnees);

        // On recharge avec toutes les relations pour retourner un objet complet
        return $profil->load(self::RELATIONS_COMPLETES);
    }

    /**
     * {@inheritdoc}
     *
     * Charge le profil avec TOUTES ses relations en une seule requête SQL.
     * Optimisation : with() génère des requêtes séparées mais évite N+1.
     */
    public function trouverParUtilisateur(string $utilisateurId): ?ProfilMedical
    {
        return ProfilMedical::with(self::RELATIONS_COMPLETES)
            ->where('utilisateur_id', $utilisateurId)
            ->first();
    }

    /**
     * {@inheritdoc}
     */
    public function trouverParId(string $profilId): ?ProfilMedical
    {
        return ProfilMedical::with(self::RELATIONS_COMPLETES)->find($profilId);
    }

    /**
     * {@inheritdoc}
     */
    public function mettreAJourProfil(string $profilId, array $donnees): ProfilMedical
    {
        $profil = ProfilMedical::findOrFail($profilId);
        $profil->update($donnees);

        // refresh() recharge depuis la base pour avoir les valeurs actualisées
        return $profil->refresh()->load(self::RELATIONS_COMPLETES);
    }

    /**
     * {@inheritdoc}
     */
    public function supprimerProfil(string $profilId): bool
    {
        $profil = ProfilMedical::findOrFail($profilId);

        return (bool) $profil->delete(); // SoftDelete : positionne deleted_at
    }

    /**
     * {@inheritdoc}
     */
    public function profilExiste(string $utilisateurId): bool
    {
        return ProfilMedical::where('utilisateur_id', $utilisateurId)->exists();
    }

    // =========================================================================
    // MALADIES CHRONIQUES
    // =========================================================================

    /**
     * {@inheritdoc}
     */
    public function ajouterMaladie(string $profilId, array $donnees): MaladieChronique
    {
        $donnees['profil_medical_id'] = $profilId;

        return MaladieChronique::create($donnees);
    }

    /**
     * {@inheritdoc}
     */
    public function mettreAJourMaladie(string $maladieId, array $donnees): MaladieChronique
    {
        $maladie = MaladieChronique::findOrFail($maladieId);
        $maladie->update($donnees);

        return $maladie->refresh();
    }

    /**
     * {@inheritdoc}
     */
    public function supprimerMaladie(string $maladieId): bool
    {
        $maladie = MaladieChronique::findOrFail($maladieId);

        return (bool) $maladie->delete();
    }

    /**
     * {@inheritdoc}
     */
    public function listerMaladies(string $profilId, bool $actifSeulement = false): Collection
    {
        $requete = MaladieChronique::where('profil_medical_id', $profilId)
            ->orderBy('date_diagnostic', 'desc');

        if ($actifSeulement) {
            $requete->where('actif', true);
        }

        return $requete->get();
    }

    /**
     * {@inheritdoc}
     */
    public function trouverMaladie(string $maladieId): ?MaladieChronique
    {
        return MaladieChronique::find($maladieId);
    }

    // =========================================================================
    // MÉDICAMENTS
    // =========================================================================

    /**
     * {@inheritdoc}
     */
    public function ajouterMedicament(string $profilId, array $donnees): Medicament
    {
        $donnees['profil_medical_id'] = $profilId;

        return Medicament::create($donnees);
    }

    /**
     * {@inheritdoc}
     */
    public function mettreAJourMedicament(string $medicamentId, array $donnees): Medicament
    {
        $medicament = Medicament::findOrFail($medicamentId);
        $medicament->update($donnees);

        return $medicament->refresh();
    }

    /**
     * {@inheritdoc}
     */
    public function supprimerMedicament(string $medicamentId): bool
    {
        $medicament = Medicament::findOrFail($medicamentId);

        return (bool) $medicament->delete();
    }

    /**
     * {@inheritdoc}
     */
    public function listerMedicaments(string $profilId, bool $actifSeulement = false): Collection
    {
        $requete = Medicament::where('profil_medical_id', $profilId)
            ->orderBy('nom');

        if ($actifSeulement) {
            $requete->where('actif', true);
        }

        return $requete->get();
    }

    /**
     * {@inheritdoc}
     */
    public function trouverMedicament(string $medicamentId): ?Medicament
    {
        return Medicament::find($medicamentId);
    }

    /**
     * {@inheritdoc}
     */
    public function medicamentsExpirantBientot(string $profilId, int $joursAvance = 7): Collection
    {
        return Medicament::where('profil_medical_id', $profilId)
            ->where('actif', true)
            ->whereNotNull('date_fin')
            ->whereBetween('date_fin', [now(), now()->addDays($joursAvance)])
            ->orderBy('date_fin')
            ->get();
    }

    // =========================================================================
    // ALLERGIES
    // =========================================================================

    /**
     * {@inheritdoc}
     */
    public function ajouterAllergie(string $profilId, array $donnees): Allergie
    {
        $donnees['profil_medical_id'] = $profilId;

        return Allergie::create($donnees);
    }

    /**
     * {@inheritdoc}
     */
    public function mettreAJourAllergie(string $allergieId, array $donnees): Allergie
    {
        $allergie = Allergie::findOrFail($allergieId);
        $allergie->update($donnees);

        return $allergie->refresh();
    }

    /**
     * {@inheritdoc}
     */
    public function supprimerAllergie(string $allergieId): bool
    {
        $allergie = Allergie::findOrFail($allergieId);

        return (bool) $allergie->delete();
    }

    /**
     * {@inheritdoc}
     */
    public function listerAllergies(string $profilId): Collection
    {
        return Allergie::where('profil_medical_id', $profilId)
            // Trier : sévères en premier, puis par substance
            ->orderByRaw("CASE gravite WHEN 'severe' THEN 1 WHEN 'moderee' THEN 2 ELSE 3 END")
            ->orderBy('substance')
            ->get();
    }

    /**
     * {@inheritdoc}
     */
    public function trouverAllergie(string $allergieId): ?Allergie
    {
        return Allergie::find($allergieId);
    }

    /**
     * {@inheritdoc}
     */
    public function allergiesSeveres(string $profilId): Collection
    {
        return Allergie::where('profil_medical_id', $profilId)
            ->where('gravite', 'severe')
            ->get();
    }
}
