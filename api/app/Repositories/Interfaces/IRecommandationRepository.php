<?php

namespace App\Repositories\Interfaces;

use App\Models\Recommandation;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Database\Eloquent\Collection;

interface IRecommandationRepository
{
    public function creer(array $donnees): Recommandation;

    public function trouverParId(string $id): ?Recommandation;

    public function mettreAJour(string $id, array $donnees): Recommandation;

    public function supprimer(string $id): bool;

    public function listerPourPatient(
        string $patientId,
        array $filtres = [],
        int $parPage = 15
    ): LengthAwarePaginator;

    public function listerPourMedecin(
        string $medecinId,
        array $filtres = [],
        int $parPage = 15
    ): LengthAwarePaginator;

    public function compterActives(string $patientId): int;

    public function urgentesNonVues(string $patientId): Collection;

    public function marquerVue(string $id): Recommandation;

    public function marquerAcceptee(string $id, ?string $notes = null): Recommandation;

    public function marquerRefusee(string $id, string $motif): Recommandation;

    public function marquerRealisee(string $id): Recommandation;

    public function expirerAutomatique(): int;
}
