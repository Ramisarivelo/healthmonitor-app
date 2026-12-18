<?php

namespace App\Enums;

/**
 * Enumération des statuts possibles d'un compte utilisateur.
 *
 * Permet de gérer le cycle de vie complet d'un compte :
 * activation, désactivation, suspension par l'administrateur.
 */
enum StatutCompte: string
{
    /** Compte actif : l'utilisateur peut se connecter et utiliser l'application */
    case ACTIF = 'actif';

    /** Compte inactif : créé mais jamais validé par email */
    case INACTIF = 'inactif';

    /** Compte suspendu : désactivé par un administrateur */
    case SUSPENDU = 'suspendu';

    /**
     * Indique si ce statut permet la connexion.
     */
    public function peutSeConnecter(): bool
    {
        return $this === self::ACTIF;
    }

    /**
     * Retourne tous les statuts valides sous forme de tableau de valeurs.
     */
    public static function valeurs(): array
    {
        return array_column(self::cases(), 'value');
    }
}
