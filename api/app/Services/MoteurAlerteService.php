<?php

namespace App\Services;

use App\Enums\NiveauAlerte;
use App\Enums\TypeParametreVital;
use App\Models\SeuilAlertePersonnalise;
use App\Repositories\Interfaces\ISeuilAlerteRepository;

/**
 * ============================================================
 * Service MoteurAlerteService
 * ============================================================
 *
 * Cœur du système d'alertes intelligentes de HealthMonitor.
 * Évalue chaque mesure par rapport aux seuils configurés et
 * détermine le niveau d'alerte approprié.
 *
 * Principe SOLID — S (Single Responsibility) :
 *   Ce service ne fait QUE l'évaluation des seuils.
 *   L'envoi des notifications est délégué à NotificationService.
 *   La persistance est déléguée au Repository.
 *
 * Principe SOLID — O (Open/Closed) :
 *   Ajouter un nouveau paramètre vital (ex: CO2 expiré) ne nécessite
 *   que d'ajouter un case dans l'enum TypeParametreVital et les
 *   plages normales correspondantes — sans modifier ce service.
 *
 * Algorithme d'évaluation (4 seuils, 3 zones) :
 *
 *   Valeur       Niveau résultant
 *   ──────────────────────────────────────────────
 *   < min_urgence             → URGENCE
 *   min_urgence ≤ v < min_normal → AVERTISSEMENT
 *   min_normal ≤ v ≤ max_normal  → NORMAL
 *   max_normal < v ≤ max_urgence → AVERTISSEMENT
 *   > max_urgence             → URGENCE
 *
 * Aligné sur les enums réels :
 *   NiveauAlerte : normal, avertissement, urgence
 *   TypeParametreVital : fournit les plages par défaut via plagesNormalesParDefaut()
 */
class MoteurAlerteService
{
    public function __construct(
        private readonly ISeuilAlerteRepository $seuilAlerteRepository
    ) {}

    // ─────────────────────────────────────────────────────────────────────
    // MÉTHODE PRINCIPALE
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Évalue le niveau d'alerte d'une mesure de paramètre vital.
     *
     * Priorité des seuils :
     *   1. Seuils personnalisés du patient (définis par le médecin)
     *   2. Seuils par défaut de l'enum TypeParametreVital (physiologiques standards)
     *
     * @param  string  $patientId  UUID du patient
     * @param  TypeParametreVital  $type  Type de paramètre
     * @param  float  $valeurPrimaire  Valeur principale (ex: systolique, bpm…)
     * @param  float|null  $valeurSecondaire  Valeur secondaire (ex: diastolique)
     * @return NiveauAlerte Le niveau calculé
     */
    public function evaluer(
        string $patientId,
        TypeParametreVital $type,
        float $valeurPrimaire,
        ?float $valeurSecondaire = null
    ): NiveauAlerte {

        // Étape 1 : Charger les seuils personnalisés s'ils existent
        $seuilPersonnalise = $this->seuilAlerteRepository->trouverParPatientEtType($patientId, $type);

        if ($seuilPersonnalise !== null) {
            // Utiliser les seuils du médecin/patient
            return $this->evaluerAvecSeuilPersonnalise(
                $seuilPersonnalise,
                $valeurPrimaire,
                $valeurSecondaire
            );
        }

        // Étape 2 : Aucun seuil personnalisé → utiliser les valeurs physiologiques par défaut
        return $this->evaluerAvecSeuilDefaut($type, $valeurPrimaire, $valeurSecondaire);
    }

    /**
     * Génère le message d'alerte lisible en français.
     * Le message est personnalisé selon le type et la valeur mesurée.
     */
    public function genererMessage(
        TypeParametreVital $type,
        NiveauAlerte $niveau,
        float $valeurPrimaire,
        ?float $valeurSecondaire = null
    ): string {

        // Construction de la valeur formatée pour le message
        $valeurAffichee = $valeurSecondaire !== null
            ? "{$valeurPrimaire}/{$valeurSecondaire} {$type->unite()}"
            : "{$valeurPrimaire} {$type->unite()}";

        return match ($niveau) {
            NiveauAlerte::NORMAL => sprintf(
                '%s normale : %s',
                $type->libelle(),
                $valeurAffichee
            ),
            NiveauAlerte::AVERTISSEMENT => sprintf(
                '⚠️ Attention — %s proche des limites : %s. Surveillez l\'évolution.',
                $type->libelle(),
                $valeurAffichee
            ),
            NiveauAlerte::URGENT => sprintf(
                '🚨 URGENCE — %s hors limites critiques : %s. Consultez un médecin immédiatement.',
                $type->libelle(),
                $valeurAffichee
            ),
        };
    }

    // ─────────────────────────────────────────────────────────────────────
    // MÉTHODES PRIVÉES D'ÉVALUATION
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Évalue avec des seuils personnalisés (médecin ou patient).
     *
     * Pour la tension artérielle (bi-valeur), on retient le PIRE
     * niveau entre systolique et diastolique.
     */
    private function evaluerAvecSeuilPersonnalise(
        SeuilAlertePersonnalise $seuil,
        float $valeurPrimaire,
        ?float $valeurSecondaire
    ): NiveauAlerte {

        // Évaluation de la valeur primaire
        $niveauPrimaire = $this->classerValeur(
            $valeurPrimaire,
            $seuil->min_urgence_primaire,
            $seuil->min_normal_primaire,
            $seuil->max_normal_primaire,
            $seuil->max_urgence_primaire
        );

        // Si pas de valeur secondaire, le résultat est celui de la primaire
        if ($valeurSecondaire === null || $seuil->min_urgence_secondaire === null) {
            return $niveauPrimaire;
        }

        // Évaluation de la valeur secondaire (tension diastolique)
        $niveauSecondaire = $this->classerValeur(
            $valeurSecondaire,
            $seuil->min_urgence_secondaire,
            $seuil->min_normal_secondaire,
            $seuil->max_normal_secondaire,
            $seuil->max_urgence_secondaire
        );

        // On retient le niveau le plus grave des deux valeurs
        return $this->pireNiveau($niveauPrimaire, $niveauSecondaire);
    }

    /**
     * Évalue avec les plages physiologiques par défaut de l'enum.
     */
    private function evaluerAvecSeuilDefaut(
        TypeParametreVital $type,
        float $valeurPrimaire,
        ?float $valeurSecondaire
    ): NiveauAlerte {

        $plages = $type->plagesNormalesParDefaut();

        // Calcul des seuils d'urgence à partir des plages normales
        // Convention : urgence = ±30 % au-delà de la plage normale
        $niveauPrimaire = $this->classerValeurParDefaut(
            $valeurPrimaire,
            $plages['primaire']['min'],
            $plages['primaire']['max']
        );

        // Pas de valeur secondaire pour ce type → résultat direct
        if ($valeurSecondaire === null || ! isset($plages['secondaire'])) {
            return $niveauPrimaire;
        }

        $niveauSecondaire = $this->classerValeurParDefaut(
            $valeurSecondaire,
            $plages['secondaire']['min'],
            $plages['secondaire']['max']
        );

        return $this->pireNiveau($niveauPrimaire, $niveauSecondaire);
    }

    /**
     * Classe une valeur selon 4 seuils explicites.
     *
     * @param  float  $minUrgence  Seuil bas critique
     * @param  float  $minNormal  Seuil bas normal
     * @param  float  $maxNormal  Seuil haut normal
     * @param  float  $maxUrgence  Seuil haut critique
     */
    private function classerValeur(
        float $valeur,
        float $minUrgence,
        float $minNormal,
        float $maxNormal,
        float $maxUrgence
    ): NiveauAlerte {

        if ($valeur < $minUrgence || $valeur > $maxUrgence) {
            return NiveauAlerte::URGENT;
        }

        if ($valeur < $minNormal || $valeur > $maxNormal) {
            return NiveauAlerte::AVERTISSEMENT;
        }

        return NiveauAlerte::NORMAL;
    }

    /**
     * Classe une valeur en utilisant seulement les bornes normales.
     * Les seuils d'urgence sont estimés automatiquement :
     *   - Urgence basse = min_normal - 20 % de la plage normale
     *   - Urgence haute = max_normal + 20 % de la plage normale
     *
     * Cette estimation s'applique uniquement quand aucun seuil
     * personnalisé n'a été configuré.
     */
    private function classerValeurParDefaut(
        float $valeur,
        float $minNormal,
        float $maxNormal
    ): NiveauAlerte {

        $plage = $maxNormal - $minNormal;
        $marge = $plage * 0.20; // 20 % de marge pour l'avertissement

        $minUrgence = $minNormal - $plage * 0.40; // 40 % sous la plage → urgence
        $maxUrgence = $maxNormal + $plage * 0.40; // 40 % au-dessus → urgence

        return $this->classerValeur($valeur, $minUrgence, $minNormal - $marge, $maxNormal + $marge, $maxUrgence);
    }

    /**
     * Retourne le niveau d'alerte le plus grave entre deux niveaux.
     * URGENCE > AVERTISSEMENT > NORMAL
     */
    private function pireNiveau(NiveauAlerte $a, NiveauAlerte $b): NiveauAlerte
    {
        // Poids numériques pour comparer les niveaux
        $poids = [
            NiveauAlerte::NORMAL->value => 0,
            NiveauAlerte::AVERTISSEMENT->value => 1,
            NiveauAlerte::URGENT->value => 2,
        ];

        return $poids[$a->value] >= $poids[$b->value] ? $a : $b;
    }
}
