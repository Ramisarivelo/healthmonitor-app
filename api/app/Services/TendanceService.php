<?php

namespace App\Services;

use App\Enums\TypeParametreVital;
use App\Repositories\Interfaces\IParametreVitalRepository;
use Carbon\Carbon;
use Illuminate\Database\Eloquent\Collection;

/**
 * ============================================================
 * Service TendanceService
 * ============================================================
 *
 * Calcule les tendances statistiques et les statistiques
 * descriptives sur les séries de mesures vitales.
 *
 * Responsabilité unique (SRP) :
 *   Ce service ne stocke PAS de données, n'envoie PAS de
 *   notifications. Il fait UNIQUEMENT des calculs statistiques.
 *
 * Analyses disponibles :
 *   - Statistiques descriptives (min, max, moyenne, écart-type)
 *   - Tendance (hausse / stable / baisse) par régression linéaire simple
 *   - Résumé journalier (nb mesures, moyenne, alertes)
 *   - Résumé hebdomadaire (stats par jour)
 *   - Données pour graphique (série temporelle)
 * ============================================================
 */
class TendanceService
{
    public function __construct(
        private readonly IParametreVitalRepository $parametreVitalRepository
    ) {}

    // ─────────────────────────────────────────────────────────────────────
    // API PUBLIQUE
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Calcule les statistiques descriptives complètes pour un patient
     * et un type de paramètre, sur une période donnée.
     *
     * Retourne :
     * [
     *   'type'        => 'frequence_cardiaque',
     *   'unite'       => 'bpm',
     *   'periode'     => ['debut' => '...', 'fin' => '...'],
     *   'nb_mesures'  => 42,
     *   'minimum'     => 58.0,
     *   'maximum'     => 95.0,
     *   'moyenne'     => 72.4,
     *   'ecart_type'  => 8.3,
     *   'mediane'     => 71.0,
     *   'tendance'    => 'stable',       // hausse | stable | baisse
     *   'pente'       => 0.02,           // variation par heure
     *   'nb_alertes'  => ['avertissement' => 3, 'urgence' => 0],
     * ]
     */
    public function calculerStatistiques(
        string $patientId,
        TypeParametreVital $type,
        Carbon $debut,
        Carbon $fin
    ): array {

        $mesures = $this->parametreVitalRepository->mesuresDansPeriode(
            $patientId, $type, $debut, $fin
        );

        if ($mesures->isEmpty()) {
            return $this->statistiquesVides($type, $debut, $fin);
        }

        // Extraction des valeurs primaires pour les calculs
        $valeurs = $mesures->map(fn ($m) => $m->valeur ?? $m->valeur_primaire)->all();

        // Calculs statistiques de base
        $stats = $this->calculerStatsDescriptives($valeurs);

        // Calcul de la tendance par régression linéaire simple
        $tendance = $this->calculerTendance($mesures->toArray());

        // Comptage des alertes dans la période
        $nbAlertes = [
            'avertissement' => $mesures->where('niveau_alerte', 'avertissement')->count(),
            'urgence' => $mesures->where('niveau_alerte', 'urgence')->count(),
        ];

        return [
            'type' => $type->value,
            'libelle' => $type->libelle(),
            'unite' => $type->unite(),
            'periode' => [
                'debut' => $debut->toDateString(),
                'fin' => $fin->toDateString(),
            ],
            'nb_mesures' => $mesures->count(),
            'minimum' => $stats['minimum'],
            'maximum' => $stats['maximum'],
            'moyenne' => $stats['moyenne'],
            'ecart_type' => $stats['ecart_type'],
            'mediane' => $stats['mediane'],
            'tendance' => $tendance['direction'],  // 'hausse', 'stable', 'baisse'
            'pente' => $tendance['pente'],       // variation par heure
            'nb_alertes' => $nbAlertes,
        ];
    }

    /**
     * Construit le résumé journalier d'un patient pour le dashboard.
     *
     * Retourne pour chaque type de paramètre :
     *   - Dernière valeur mesurée
     *   - Moyenne du jour
     *   - Nombre de mesures
     *   - Nombre d'alertes du jour
     */
    public function resumeJournalier(string $patientId): array
    {
        $debut = Carbon::today()->startOfDay();
        $fin = Carbon::today()->endOfDay();
        $resume = [];

        foreach (TypeParametreVital::cases() as $type) {
            $mesures = $this->parametreVitalRepository->mesuresDansPeriode(
                $patientId, $type, $debut, $fin
            );

            $derniere = $this->parametreVitalRepository->derniereMesure($patientId, $type);

            $resume[$type->value] = [
                'type' => $type->value,
                'libelle' => $type->libelle(),
                'unite' => $type->unite(),
                'nb_mesures_jour' => $mesures->count(),
                'derniere_valeur' => $derniere?->valeur_formatee,
                'derniere_alerte' => $derniere?->niveau_alerte?->value,
                'mesure_a' => $derniere?->mesure_a?->toIso8601String(),
                'moyenne_jour' => $mesures->isNotEmpty()
                    ? round($mesures->avg(fn ($m) => $m->valeur ?? $m->valeur_primaire), 2)
                    : null,
                'nb_alertes_jour' => $mesures->where('niveau_alerte', '!=', 'normal')->count(),
            ];
        }

        return $resume;
    }

    /**
     * Prépare les données pour les graphiques Flutter (série temporelle).
     *
     * Retourne un tableau de points {x: timestamp, y: valeur} prêts
     * à être consommés par le widget fl_chart côté Flutter.
     *
     * Pour la tension artérielle, retourne deux séries :
     *   'series_primaire'   → systolique
     *   'series_secondaire' → diastolique
     */
    public function donneesGraphique(
        string $patientId,
        TypeParametreVital $type,
        Carbon $debut,
        Carbon $fin
    ): array {

        $mesures = $this->parametreVitalRepository->mesuresDansPeriode(
            $patientId, $type, $debut, $fin
        );

        // Construction des points pour le graphique (ordre chronologique)
        $seriesPrimaire = $mesures->map(fn ($m) => [
            'x' => $m->mesure_a->timestamp * 1000, // Milliseconds pour Flutter
            'y' => $m->valeur ?? $m->valeur_primaire,
            'label' => $m->mesure_a->format('d/m H:i'),
            'niveau' => $m->niveau_alerte?->value,
            'id' => $m->id,
        ])->values()->all();

        $result = [
            'type' => $type->value,
            'libelle' => $type->libelle(),
            'unite' => $type->unite(),
            'series_primaire' => $seriesPrimaire,
            'nb_points' => count($seriesPrimaire),
        ];

        // Ajouter la série secondaire pour la tension artérielle
        if ($type->estBiValeur()) {
            $result['series_secondaire'] = $mesures
                ->whereNotNull('valeur_secondaire')
                ->map(fn ($m) => [
                    'x' => $m->mesure_a->timestamp * 1000,
                    'y' => $m->valeur_secondaire,
                    'label' => $m->mesure_a->format('d/m H:i'),
                    'niveau' => $m->niveau_alerte?->value,
                ])->values()->all();
        }

        return $result;
    }

    /**
     * Génère le résumé hebdomadaire : une ligne de stats par jour.
     *
     * @return array Tableau de 7 lignes (un par jour de la semaine)
     */
    public function resumeHebdomadaire(string $patientId, TypeParametreVital $type): array
    {
        $debut = Carbon::now()->subDays(6)->startOfDay();
        $fin = Carbon::now()->endOfDay();

        $mesures = $this->parametreVitalRepository->mesuresDansPeriode(
            $patientId, $type, $debut, $fin
        );

        // Grouper les mesures par jour (format Y-m-d)
        $parJour = $mesures->groupBy(fn ($m) => $m->mesure_a->toDateString());

        $resume = [];

        // Pour chaque jour des 7 derniers jours
        for ($i = 6; $i >= 0; $i--) {
            $jour = Carbon::now()->subDays($i)->toDateString();
            $mesuresJour = $parJour->get($jour, collect());

            $resume[] = [
                'date' => $jour,
                'jour_semaine' => Carbon::parse($jour)->locale('fr')->dayName,
                'nb_mesures' => $mesuresJour->count(),
                'moyenne' => $mesuresJour->isNotEmpty()
                    ? round($mesuresJour->avg(fn ($m) => $m->valeur ?? $m->valeur_primaire), 2)
                    : null,
                'minimum' => $mesuresJour->isNotEmpty()
                    ? $mesuresJour->min(fn ($m) => $m->valeur ?? $m->valeur_primaire)
                    : null,
                'maximum' => $mesuresJour->isNotEmpty()
                    ? $mesuresJour->max(fn ($m) => $m->valeur ?? $m->valeur_primaire)
                    : null,
                'nb_alertes' => $mesuresJour->where('niveau_alerte', '!=', 'normal')->count(),
            ];
        }

        return $resume;
    }

    // ─────────────────────────────────────────────────────────────────────
    // MÉTHODES PRIVÉES — Calculs statistiques
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Calcule les statistiques descriptives (min, max, moyenne, médiane, écart-type).
     *
     * @param  float[]  $valeurs  Tableau de valeurs numériques
     */
    private function calculerStatsDescriptives(array $valeurs): array
    {
        $n = count($valeurs);

        if ($n === 0) {
            return ['minimum' => null, 'maximum' => null, 'moyenne' => null, 'ecart_type' => null, 'mediane' => null];
        }

        sort($valeurs); // Tri pour médiane

        $somme = array_sum($valeurs);
        $moyenne = $somme / $n;

        // Écart-type (formule de l'écart-type d'une population)
        $varianceArr = array_map(fn ($v) => ($v - $moyenne) ** 2, $valeurs);
        $variance = array_sum($varianceArr) / $n;
        $ecartType = sqrt($variance);

        // Médiane
        if ($n % 2 === 0) {
            $mediane = ($valeurs[($n / 2) - 1] + $valeurs[$n / 2]) / 2;
        } else {
            $mediane = $valeurs[(int) ($n / 2)];
        }

        return [
            'minimum' => round(min($valeurs), 2),
            'maximum' => round(max($valeurs), 2),
            'moyenne' => round($moyenne, 2),
            'ecart_type' => round($ecartType, 2),
            'mediane' => round($mediane, 2),
        ];
    }

    /**
     * Calcule la tendance par régression linéaire simple (méthode des moindres carrés).
     *
     * La variable X est le timestamp de la mesure (en heures depuis la première).
     * La variable Y est la valeur mesurée.
     *
     * La pente (slope) indique la variation de la valeur par heure :
     *   pente > 0.5  → tendance à la HAUSSE
     *   -0.5 ≤ pente ≤ 0.5 → STABLE
     *   pente < -0.5 → tendance à la BAISSE
     *
     * @param  array  $mesures  Collection de mesures (tableaux associatifs)
     * @return array ['direction' => string, 'pente' => float]
     */
    private function calculerTendance(array $mesures): array
    {
        $n = count($mesures);

        // Impossible de calculer une tendance avec moins de 2 points
        if ($n < 2) {
            return ['direction' => 'stable', 'pente' => 0.0];
        }

        // Convertir les timestamps en heures depuis la première mesure
        $premierTimestamp = strtotime($mesures[0]['mesure_a']);

        $xs = array_map(
            fn ($m) => (strtotime($m['mesure_a']) - $premierTimestamp) / 3600, // en heures
            $mesures
        );
        $ys = array_map(fn ($m) => $m['valeur'] ?? $m['valeur_primaire'], $mesures);

        // Calcul de la pente (β₁) par la formule des moindres carrés :
        // β₁ = (n·Σxy - Σx·Σy) / (n·Σx² - (Σx)²)
        $sumX = array_sum($xs);
        $sumY = array_sum($ys);
        $sumXY = array_sum(array_map(fn ($x, $y) => $x * $y, $xs, $ys));
        $sumX2 = array_sum(array_map(fn ($x) => $x ** 2, $xs));

        $denominateur = ($n * $sumX2) - ($sumX ** 2);

        // Évite la division par zéro (toutes les mesures au même instant)
        if ($denominateur == 0) {
            return ['direction' => 'stable', 'pente' => 0.0];
        }

        $pente = (($n * $sumXY) - ($sumX * $sumY)) / $denominateur;
        $penteArrondie = round($pente, 4);

        // Classification de la direction selon le seuil de 0.5 unité/heure
        $direction = match (true) {
            $pente > 0.5 => 'hausse',
            $pente < -0.5 => 'baisse',
            default => 'stable',
        };

        return ['direction' => $direction, 'pente' => $penteArrondie];
    }

    /**
     * Retourne une structure vide quand aucune donnée n'est disponible.
     */
    private function statistiquesVides(TypeParametreVital $type, Carbon $debut, Carbon $fin): array
    {
        return [
            'type' => $type->value,
            'libelle' => $type->libelle(),
            'unite' => $type->unite(),
            'periode' => ['debut' => $debut->toDateString(), 'fin' => $fin->toDateString()],
            'nb_mesures' => 0,
            'minimum' => null,
            'maximum' => null,
            'moyenne' => null,
            'ecart_type' => null,
            'mediane' => null,
            'tendance' => 'stable',
            'pente' => 0.0,
            'nb_alertes' => ['avertissement' => 0, 'urgence' => 0],
        ];
    }
}
