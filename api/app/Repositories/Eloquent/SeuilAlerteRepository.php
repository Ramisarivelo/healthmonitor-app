<?php

namespace App\Repositories\Eloquent;

use App\Enums\TypeParametreVital;
use App\Models\SeuilAlertePersonnalise;
use App\Repositories\Interfaces\ISeuilAlerteRepository;
use Illuminate\Database\Eloquent\Collection;

/**
 * SeuilAlerteRepository — Implémentation Eloquent.
 */
class SeuilAlerteRepository implements ISeuilAlerteRepository
{
    public function __construct(
        private readonly SeuilAlertePersonnalise $modele
    ) {}

    /**
     * {@inheritdoc}
     */
    public function trouverParPatientEtType(
        string $patientId,
        TypeParametreVital $type
    ): ?SeuilAlertePersonnalise {

        return $this->modele
            ->where('patient_id', $patientId)
            ->where('type', $type->value)
            ->where('actif', true)
            ->first();
    }

    /**
     * {@inheritdoc}
     */
    public function tousLesSeuils(string $patientId): Collection
    {
        return $this->modele
            ->where('patient_id', $patientId)
            ->where('actif', true)
            ->orderBy('type')
            ->get();
    }

    /**
     * {@inheritdoc}
     *
     * Utilise updateOrCreate pour garantir un seul enregistrement
     * par (patient, type) — respect de la contrainte unique en base.
     */
    public function creerOuMettreAJour(string $patientId, array $donnees): SeuilAlertePersonnalise
    {
        return $this->modele->updateOrCreate(
            // Clé de recherche : patient + type (clé métier unique)
            [
                'patient_id' => $patientId,
                'type' => $donnees['type'],
            ],
            // Données à insérer ou mettre à jour
            array_merge($donnees, ['actif' => true])
        );
    }

    /**
     * {@inheritdoc}
     */
    public function supprimer(string $patientId, TypeParametreVital $type): bool
    {
        return (bool) $this->modele
            ->where('patient_id', $patientId)
            ->where('type', $type->value)
            ->delete();
    }
}
