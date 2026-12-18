<?php

namespace App\Enums;

/**
 * Enumération des rôles disponibles dans le système HealthMonitor.
 *
 * Principe POO : Encapsulation des constantes métier dans un Enum typé
 * pour éviter les "magic strings" et garantir la cohérence des données.
 *
 * Chaque rôle correspond à un niveau d'accès distinct (RBAC).
 */
enum RoleUtilisateur: string
{
    /** Administrateur système : accès complet, gestion des utilisateurs */
    case ADMIN = 'admin';

    /** Médecin : consultation multi-patients, ajustement des seuils */
    case MEDECIN = 'medecin';

    /** Patient : saisie de ses constantes, visualisation de son historique */
    case PATIENT = 'patient';

    /** Proche/Famille : réception des notifications d'urgence uniquement */
    case FAMILLE = 'famille';

    /**
     * Retourne le libellé francophone du rôle pour l'affichage.
     */
    public function libelle(): string
    {
        return match ($this) {
            self::ADMIN => 'Administrateur',
            self::MEDECIN => 'Médecin',
            self::PATIENT => 'Patient',
            self::FAMILLE => 'Proche / Famille',
        };
    }

    /**
     * Retourne tous les rôles sous forme de tableau de valeurs.
     * Utilisé notamment pour la validation des formulaires.
     */
    public static function valeurs(): array
    {
        return array_column(self::cases(), 'value');
    }
}
