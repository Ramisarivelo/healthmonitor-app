<?php

namespace App\Enums;

/**
 * ====================================================================
 * Enum ActionJournal
 * ====================================================================
 *
 * Catalogue exhaustif de toutes les actions journalisées dans le
 * système HealthMonitor — utilisé par le journal système, le journal
 * d'audit et le monitoring API.
 *
 * Principe POO — Encapsulation :
 *   Centralise les constantes d'action pour éviter les magic-strings
 *   dispersés dans le code. Chaque action porte son libellé, sa
 *   catégorie et son niveau de sévérité.
 *
 * Catégories :
 *   AUTH        → actions d'authentification
 *   UTILISATEUR → CRUD sur les comptes
 *   MEDICAL     → paramètres vitaux, alertes, seuils
 *   SYSTEME     → maintenance, configuration, purge
 *   SECURITE    → tentatives d'intrusion, changements de politique
 * ====================================================================
 */
enum ActionJournal: string
{
    // ── Authentification ──────────────────────────────────────────────
    case CONNEXION = 'connexion';
    case DECONNEXION = 'deconnexion';
    case CONNEXION_ECHEC = 'connexion_echec';
    case MOT_DE_PASSE_REINITIALISE = 'mot_de_passe_reinitialise';
    case MOT_DE_PASSE_CHANGE = 'mot_de_passe_change';
    case EMAIL_VERIFIE = 'email_verifie';
    case TOKEN_REFRESH = 'token_refresh';
    case DOUBLE_AUTH_ACTIVE = 'double_auth_active';
    case DOUBLE_AUTH_DESACTIVE = 'double_auth_desactive';

    // ── Gestion des utilisateurs ──────────────────────────────────────
    case UTILISATEUR_CREE = 'utilisateur_cree';
    case UTILISATEUR_MODIFIE = 'utilisateur_modifie';
    case UTILISATEUR_SUPPRIME = 'utilisateur_supprime';
    case UTILISATEUR_ACTIVE = 'utilisateur_active';
    case UTILISATEUR_SUSPENDU = 'utilisateur_suspendu';
    case PATIENT_AFFECTE_MEDECIN = 'patient_affecte_medecin';
    case PATIENT_RETIRE_MEDECIN = 'patient_retire_medecin';
    case PATIENT_AFFECTE_FAMILLE = 'patient_affecte_famille';

    // ── Données médicales ─────────────────────────────────────────────
    case MESURE_ENREGISTREE = 'mesure_enregistree';
    case MESURE_SUPPRIMEE = 'mesure_supprimee';
    case ALERTE_GENEREE = 'alerte_generee';
    case ALERTE_ACQUITTEE = 'alerte_acquittee';
    case ALERTE_RESOLUE = 'alerte_resolue';
    case ALERTE_FAUX_POSITIF = 'alerte_faux_positif';
    case SEUIL_CONFIGURE = 'seuil_configure';
    case SEUIL_REINITIALISE = 'seuil_reinitialise';

    // ── Administration système ────────────────────────────────────────
    case CONFIG_NOTIFICATION_MODIF = 'config_notification_modif';
    case CONFIG_SECURITE_MODIF = 'config_securite_modif';
    case LOGS_PURGES = 'logs_purges';
    case EXPORT_DONNEES = 'export_donnees';
    case RAPPORT_GENERE = 'rapport_genere';

    // ── Sécurité ──────────────────────────────────────────────────────
    case ACCES_REFUSE = 'acces_refuse';
    case RATE_LIMIT_DEPASSE = 'rate_limit_depasse';
    case IP_BLOQUEE = 'ip_bloquee';
    case IP_DEBLOQUEE = 'ip_debloquee';

    /**
     * Retourne le libellé français de l'action.
     */
    public function libelle(): string
    {
        return match ($this) {
            self::CONNEXION => 'Connexion',
            self::DECONNEXION => 'Déconnexion',
            self::CONNEXION_ECHEC => 'Tentative de connexion échouée',
            self::MOT_DE_PASSE_REINITIALISE => 'Mot de passe réinitialisé',
            self::MOT_DE_PASSE_CHANGE => 'Mot de passe changé',
            self::EMAIL_VERIFIE => 'Email vérifié',
            self::TOKEN_REFRESH => 'Token rafraîchi',
            self::DOUBLE_AUTH_ACTIVE => '2FA activée',
            self::DOUBLE_AUTH_DESACTIVE => '2FA désactivée',
            self::UTILISATEUR_CREE => 'Utilisateur créé',
            self::UTILISATEUR_MODIFIE => 'Utilisateur modifié',
            self::UTILISATEUR_SUPPRIME => 'Utilisateur supprimé',
            self::UTILISATEUR_ACTIVE => 'Compte activé',
            self::UTILISATEUR_SUSPENDU => 'Compte suspendu',
            self::PATIENT_AFFECTE_MEDECIN => 'Patient affecté à un médecin',
            self::PATIENT_RETIRE_MEDECIN => 'Patient retiré d\'un médecin',
            self::PATIENT_AFFECTE_FAMILLE => 'Patient affecté à un proche',
            self::MESURE_ENREGISTREE => 'Mesure vitale enregistrée',
            self::MESURE_SUPPRIMEE => 'Mesure vitale supprimée',
            self::ALERTE_GENEREE => 'Alerte médicale générée',
            self::ALERTE_ACQUITTEE => 'Alerte acquittée',
            self::ALERTE_RESOLUE => 'Alerte résolue',
            self::ALERTE_FAUX_POSITIF => 'Alerte signalée faux positif',
            self::SEUIL_CONFIGURE => 'Seuil d\'alerte configuré',
            self::SEUIL_REINITIALISE => 'Seuil réinitialisé',
            self::CONFIG_NOTIFICATION_MODIF => 'Configuration notification modifiée',
            self::CONFIG_SECURITE_MODIF => 'Configuration sécurité modifiée',
            self::LOGS_PURGES => 'Journaux purgés',
            self::EXPORT_DONNEES => 'Données exportées',
            self::RAPPORT_GENERE => 'Rapport généré',
            self::ACCES_REFUSE => 'Accès refusé',
            self::RATE_LIMIT_DEPASSE => 'Rate limit dépassé',
            self::IP_BLOQUEE => 'IP bloquée',
            self::IP_DEBLOQUEE => 'IP débloquée',
        };
    }

    /**
     * Retourne la catégorie de l'action pour le filtrage.
     */
    public function categorie(): string
    {
        return match (true) {
            in_array($this, [
                self::CONNEXION, self::DECONNEXION, self::CONNEXION_ECHEC,
                self::MOT_DE_PASSE_REINITIALISE, self::MOT_DE_PASSE_CHANGE,
                self::EMAIL_VERIFIE, self::TOKEN_REFRESH,
                self::DOUBLE_AUTH_ACTIVE, self::DOUBLE_AUTH_DESACTIVE,
            ]) => 'auth',

            in_array($this, [
                self::UTILISATEUR_CREE, self::UTILISATEUR_MODIFIE,
                self::UTILISATEUR_SUPPRIME, self::UTILISATEUR_ACTIVE,
                self::UTILISATEUR_SUSPENDU, self::PATIENT_AFFECTE_MEDECIN,
                self::PATIENT_RETIRE_MEDECIN, self::PATIENT_AFFECTE_FAMILLE,
            ]) => 'utilisateur',

            in_array($this, [
                self::MESURE_ENREGISTREE, self::MESURE_SUPPRIMEE,
                self::ALERTE_GENEREE, self::ALERTE_ACQUITTEE,
                self::ALERTE_RESOLUE, self::ALERTE_FAUX_POSITIF,
                self::SEUIL_CONFIGURE, self::SEUIL_REINITIALISE,
            ]) => 'medical',

            in_array($this, [
                self::ACCES_REFUSE, self::RATE_LIMIT_DEPASSE,
                self::IP_BLOQUEE, self::IP_DEBLOQUEE,
            ]) => 'securite',

            default => 'systeme',
        };
    }

    /**
     * Retourne le niveau de sévérité pour la coloration dans l'UI.
     */
    public function severite(): string
    {
        return match ($this) {
            self::CONNEXION_ECHEC,
            self::ACCES_REFUSE,
            self::RATE_LIMIT_DEPASSE,
            self::IP_BLOQUEE,
            self::ALERTE_GENEREE => 'warning',

            self::UTILISATEUR_SUSPENDU,
            self::UTILISATEUR_SUPPRIME,
            self::CONFIG_SECURITE_MODIF => 'danger',

            default => 'info',
        };
    }

    /**
     * Retourne toutes les valeurs pour la validation.
     */
    public static function valeurs(): array
    {
        return array_column(self::cases(), 'value');
    }

    /**
     * Retourne toutes les catégories disponibles.
     */
    public static function categories(): array
    {
        return ['auth', 'utilisateur', 'medical', 'systeme', 'securite'];
    }
}
