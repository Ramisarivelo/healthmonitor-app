<?php

namespace App\Enums;

/**
 * ============================================================
 * Enum StatutAlerte
 * ============================================================
 *
 * Modélise le cycle de vie complet d'une alerte dans le système
 * HealthMonitor, tel que défini dans le diagramme d'états du rapport.
 *
 * ⚠️ ALIGNEMENT BASE DE DONNÉES :
 * Les valeurs sont strictement limitées à celles autorisées par
 * le CHECK constraint de la table `alertes` :
 *   ('generee', 'envoyee', 'acquittee', 'resolue', 'faux_positif')
 *
 * Les statuts 'vue' et 'traitee' sont supprimés car ils n'existent pas
 * dans la contrainte SQL et ne font pas partie du cycle de vie officiel.
 *
 * Diagramme de transitions autorisées (simplifié) :
 *
 *   [GENEREE]
 *       │
 *       ├──→ [ENVOYEE]        (après dispatch des notifications)
 *       │         │
 *       │         ├──→ [ACQUITTEE]   (patient/médecin accuse réception)
 *       │         │         │
 *       │         │         ├──→ [RESOLUE]       (situation revenue à la normale)
 *       │         │         └──→ [FAUX_POSITIF]  (patient confirme une erreur de mesure)
 *       │         │
 *       │         └──→ [FAUX_POSITIF]            (sans acquittement préalable)
 *       │
 *       ├──→ [ACQUITTEE]      (possible directement depuis générée)
 *       │
 *       └──→ [RESOLUE]        (résolution automatique par mesure normale suivante)
 *
 * Principe POO :
 *   Les transitions valides sont encapsulées dans transitionsAutorisees(),
 *   le code métier ne peut pas passer un statut arbitraire sans vérification.
 * ============================================================
 */
enum StatutAlerte: string
{
    /**
     * L'alerte vient d'être créée par le moteur de règles.
     * Les notifications ne sont pas encore parties.
     */
    case GENEREE = 'generee';

    /**
     * Les notifications ont été envoyées aux destinataires.
     * L'alerte attend une action (acquittement ou résolution).
     */
    case ENVOYEE = 'envoyee';

    /**
     * L'utilisateur (patient ou médecin) a accusé réception.
     * Il est informé et prend la situation en charge.
     */
    case ACQUITTEE = 'acquittee';

    /**
     * La situation est revenue à la normale.
     * L'alerte est clôturée définitivement.
     */
    case RESOLUE = 'resolue';

    /**
     * L'utilisateur a signalé que la mesure était erronée
     * (mauvaise manipulation, capteur défaillant, etc.).
     * Équivalent d'une clôture sans action médicale requise.
     */
    case FAUX_POSITIF = 'faux_positif';

    // ─────────────────────────────────────────────────────────────────────
    // Métadonnées de l'enum
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Libellé français pour l'affichage dans l'interface Flutter.
     */
    public function libelle(): string
    {
        return match ($this) {
            self::GENEREE => 'Générée',
            self::ENVOYEE => 'Envoyée',
            self::ACQUITTEE => 'Acquittée',
            self::RESOLUE => 'Résolue',
            self::FAUX_POSITIF => 'Faux positif',
        };
    }

    /**
     * Retourne les statuts vers lesquels on peut transitionner depuis ce statut.
     * Garantit l'intégrité du cycle de vie (machine à états).
     *
     * @return StatutAlerte[] Liste des transitions valides depuis ce statut
     */
    public function transitionsAutorisees(): array
    {
        return match ($this) {
            self::GENEREE => [self::ENVOYEE, self::ACQUITTEE, self::RESOLUE],
            self::ENVOYEE => [self::ACQUITTEE, self::RESOLUE, self::FAUX_POSITIF],
            self::ACQUITTEE => [self::RESOLUE, self::FAUX_POSITIF],
            self::RESOLUE => [],    // État final : pas de transition possible
            self::FAUX_POSITIF => [],    // État final : pas de transition possible
        };
    }

    /**
     * Vérifie si la transition vers le statut cible est autorisée.
     *
     * @param  StatutAlerte  $cible  Le statut vers lequel on veut transitionner
     */
    public function peutTransitionnerVers(StatutAlerte $cible): bool
    {
        return in_array($cible, $this->transitionsAutorisees());
    }

    /**
     * Indique si l'alerte est dans un état final (ne peut plus évoluer).
     */
    public function estFinal(): bool
    {
        return in_array($this, [self::RESOLUE, self::FAUX_POSITIF]);
    }

    /**
     * Indique si l'alerte est encore active (non clôturée).
     */
    public function estActive(): bool
    {
        return ! $this->estFinal();
    }

    /**
     * Retourne toutes les valeurs (pour validation Laravel).
     */
    public static function valeurs(): array
    {
        return array_column(self::cases(), 'value');
    }

    /**
     * Retourne les statuts correspondant à des alertes "actives"
     * (utilisé pour les filtres de requêtes, ex: alertesActives()).
     * Sont actifs : générée, envoyée, acquittée.
     *
     * @return string[]
     */
    public static function valeursActives(): array
    {
        return [
            self::GENEREE->value,
            self::ENVOYEE->value,
            self::ACQUITTEE->value,
        ];
    }
}
