<?php

namespace App\Services;

use App\Enums\NiveauAlerte;
use App\Enums\RoleUtilisateur;
use App\Enums\StatutCompte;
use App\Models\AlerteVitale;
use App\Models\JournalAudit;
use App\Models\Utilisateur;
use Carbon\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;

/**
 * ============================================================
 * DashboardAdminService — Statistiques réelles pour le Dashboard Admin
 * ============================================================
 *
 * CORRECTIONS v4 :
 *
 *  BUG 1 — NIVEAU_URGENT était 'urgent' au lieu de 'urgence'
 *    → La table alertes_vitales stocke 'urgence' (valeur de NiveauAlerte::URGENT).
 *      La constante était mal alignée, causant des compteurs toujours à zéro
 *      ET une ValueError si Eloquent castait la valeur 'urgent' inexistante.
 *    → FIX : NIVEAU_URGENT = NiveauAlerte::URGENT->value (= 'urgence')
 *             NIVEAU_WARNING = NiveauAlerte::AVERTISSEMENT->value (= 'avertissement')
 *
 *  BUG 2 — withoutCasts() nécessaire pour éviter NiveauAlerte::from() sur lecture brute
 *    → Conservé : on lit les strings brutes via withoutCasts() + pluck()
 *      pour éviter tout risque de ValueError si des données aberrantes existent.
 *
 *  BUG 3 — today() non importé
 *    → Carbon::today() utilisé partout.
 */
class DashboardAdminService
{
    // Valeurs SQL brutes des statuts (table alertes_vitales)
    private const STATUTS_ACTIFS = [
        AlerteVitale::STATUT_DECLENCHEE, // 'declenchee'
        AlerteVitale::STATUT_NOTIFIEE,   // 'notifiee'
        AlerteVitale::STATUT_VUE,        // 'vue'
    ];

    // ✅ FIX BUG 1 : utiliser les valeurs réelles de l'enum PHP
    //    (qui correspondent aux valeurs stockées en BDD)
    //    Avant : NIVEAU_URGENT = 'urgent'   ← FAUX
    //    Après : NIVEAU_URGENT = 'urgence'  ← CORRECT (NiveauAlerte::URGENT->value)
    private const NIVEAU_NORMAL = 'normal';

    private const NIVEAU_AVERTISSEMENT = 'avertissement'; // anciennement 'warning' — FAUX

    private const NIVEAU_URGENT = 'urgence';       // ✅ corrigé depuis 'urgent'

    private const NIVEAU_CRITIQUE = 'critique';      // si jamais utilisé en BDD

    // =========================================================================
    // ① COMPTEURS UTILISATEURS
    // =========================================================================

    public function compteursUtilisateurs(): array
    {
        // Compteurs par rôle — une seule requête SQL
        $parRole = Utilisateur::whereNull('deleted_at')
            ->select('role', DB::raw('COUNT(*) as total'))
            ->groupBy('role')
            ->pluck('total', 'role')
            ->toArray();

        // Compteurs par statut — une seule requête SQL
        $parStatut = Utilisateur::whereNull('deleted_at')
            ->select('statut', DB::raw('COUNT(*) as total'))
            ->groupBy('statut')
            ->pluck('total', 'statut')
            ->toArray();

        // Nouveaux comptes créés dans les 7 derniers jours
        $nouveaux7j = Utilisateur::whereNull('deleted_at')
            ->where('created_at', '>=', Carbon::now()->subDays(7)->startOfDay())
            ->count();

        return [
            'total' => (int) array_sum($parRole),
            'patients' => (int) ($parRole[RoleUtilisateur::PATIENT->value] ?? 0),
            'medecins' => (int) ($parRole[RoleUtilisateur::MEDECIN->value] ?? 0),
            'familles' => (int) ($parRole[RoleUtilisateur::FAMILLE->value] ?? 0),
            'admins' => (int) ($parRole[RoleUtilisateur::ADMIN->value] ?? 0),
            'actifs' => (int) ($parStatut[StatutCompte::ACTIF->value] ?? 0),
            'inactifs' => (int) ($parStatut[StatutCompte::INACTIF->value] ?? 0),
            'suspendus' => (int) ($parStatut[StatutCompte::SUSPENDU->value] ?? 0),
            'nouveaux_7j' => $nouveaux7j,
        ];
    }

    // =========================================================================
    // ② COMPTEURS ALERTES
    // =========================================================================

    /**
     * Compte les alertes actives par niveau en SQL pur.
     *
     * On utilise withoutCasts() pour éviter que Eloquent n'appelle
     * NiveauAlerte::from() sur chaque ligne, ce qui causerait une ValueError
     * si des données aberrantes (ex: 'urgent' au lieu de 'urgence') existent.
     * On compare ensuite les strings brutes avec nos constantes.
     */
    public function compteursAlertes(): array
    {
        // withoutCasts() lit les strings brutes (pas d'appel NiveauAlerte::from())
        $parNiveau = AlerteVitale::withoutCasts()
            ->whereIn('statut', self::STATUTS_ACTIFS)
            ->select('niveau', DB::raw('COUNT(*) as total'))
            ->groupBy('niveau')
            ->pluck('total', 'niveau')
            ->toArray();

        // Alertes traitées aujourd'hui
        $traitees = AlerteVitale::where('statut', AlerteVitale::STATUT_TRAITEE)
            ->whereDate('traitee_a', Carbon::today())
            ->count();

        $total = (int) array_sum($parNiveau);

        return [
            'total_actives' => $total,
            'critiques' => (int) ($parNiveau[self::NIVEAU_CRITIQUE] ?? 0),
            // ✅ FIX : 'urgences' cherche maintenant 'urgence' (correct) au lieu de 'urgent'
            'urgentes' => (int) ($parNiveau[self::NIVEAU_URGENT] ?? 0),
            // ✅ FIX : 'warnings' cherche maintenant 'avertissement' (correct) au lieu de 'warning'
            'avertissements' => (int) ($parNiveau[self::NIVEAU_AVERTISSEMENT] ?? 0),
            'normales' => (int) ($parNiveau[self::NIVEAU_NORMAL] ?? 0),
            'resolues_aujourd_hui' => $traitees,
        ];
    }

    // =========================================================================
    // ③ SCORE DE SANTÉ GLOBAL
    // =========================================================================

    public function scoreGlobal(): array
    {
        $alertes = $this->compteursAlertes();

        $penaliteCritique = min($alertes['critiques'] * 5, 40);
        $penaliteUrgente = min($alertes['urgentes'] * 3, 30);
        $penaliteWarning = min($alertes['avertissements'] * 1, 20);

        $score = max(10, 100 - $penaliteCritique - $penaliteUrgente - $penaliteWarning);

        [$label, $couleur] = match (true) {
            $score >= 90 => ['Excellent',    '#16A34A'],
            $score >= 75 => ['Très bon',     '#22C55E'],
            $score >= 60 => ['Bon',          '#F59E0B'],
            $score >= 40 => ['À surveiller', '#F97316'],
            default => ['Critique',     '#DC2626'],
        };

        return [
            'score' => $score,
            'label' => $label,
            'couleur' => $couleur,
            'details' => [
                'penalite_critique' => $penaliteCritique,
                'penalite_urgente' => $penaliteUrgente,
                'penalite_warning' => $penaliteWarning,
            ],
        ];
    }

    // =========================================================================
    // ④ ACTIVITÉS RÉCENTES (journal_audits)
    // =========================================================================

    public function activitesRecentes(int $nombre = 10): array
    {
        $logs = JournalAudit::with(['utilisateur:id,nom,prenom,role'])
            ->orderBy('cree_a', 'desc')
            ->limit(max(1, min($nombre, 50)))
            ->get();

        return $logs->map(fn (JournalAudit $log) => [
            'id' => $log->id,
            'action' => $log->action,
            'categorie' => $log->table_concernee ?? 'système',
            'severite' => $this->severiteDepuisAction($log->action),
            'message' => $this->messageDepuisAudit($log),
            'adresse_ip' => $log->adresse_ip,
            'cree_a' => $log->cree_a?->toIso8601String(),
            'utilisateur' => $log->utilisateur ? [
                'id' => $log->utilisateur->id,
                'nom' => $log->utilisateur->nom,
                'prenom' => $log->utilisateur->prenom,
                'role' => $log->utilisateur->role->value,
            ] : null,
        ])->toArray();
    }

    // =========================================================================
    // ⑤ TENDANCES 7 JOURS
    // =========================================================================

    public function tendancesUtilisateurs(): array
    {
        $debut = Carbon::now()->subDays(6)->startOfDay();

        $parJour = Utilisateur::whereNull('deleted_at')
            ->where('created_at', '>=', $debut)
            ->select(
                DB::raw('DATE(created_at) as date'),
                DB::raw('COUNT(*) as nombre')
            )
            ->groupBy(DB::raw('DATE(created_at)'))
            ->orderBy('date')
            ->get()
            ->keyBy('date');

        $resultat = [];
        for ($i = 6; $i >= 0; $i--) {
            $date = Carbon::now()->subDays($i)->format('Y-m-d');
            $resultat[] = [
                'date' => $date,
                'nombre' => (int) ($parJour[$date]->nombre ?? 0),
            ];
        }

        return $resultat;
    }

    // =========================================================================
    // AGRÉGATION COMPLÈTE — appelé par DashboardAdminController::index()
    // =========================================================================

    public function tableauDeBordComplet(): array
    {
        $utilisateurs = $this->essayer(
            fn () => $this->compteursUtilisateurs(),
            $this->videUtilisateurs(),
            'compteursUtilisateurs'
        );

        $alertes = $this->essayer(
            fn () => $this->compteursAlertes(),
            $this->videAlertes(),
            'compteursAlertes'
        );

        $score = $this->essayer(
            fn () => $this->scoreGlobal(),
            ['score' => 100, 'label' => 'Inconnu', 'couleur' => '#6B7280', 'details' => []],
            'scoreGlobal'
        );

        $activites = $this->essayer(
            fn () => $this->activitesRecentes(10),
            [],
            'activitesRecentes'
        );

        $tendances = $this->essayer(
            fn () => $this->tendancesUtilisateurs(),
            [],
            'tendancesUtilisateurs'
        );

        return [
            'utilisateurs' => $utilisateurs,
            'alertes' => $alertes,
            'score_global' => $score,
            'activites_recentes' => $activites,
            'tendances_7j' => $tendances,
            'genere_a' => Carbon::now()->toIso8601String(),
        ];
    }

    // =========================================================================
    // HELPERS PRIVÉS
    // =========================================================================

    private function essayer(callable $fn, mixed $fallback, string $contexte): mixed
    {
        try {
            return $fn();
        } catch (\Throwable $e) {
            Log::error('[DashboardAdminService] '.__FUNCTION__, ['exception' => $e::class]);

            return $fallback;
        }
    }

    private function severiteDepuisAction(string $action): string
    {
        return match (true) {
            str_contains($action, 'suppression') || str_contains($action, 'supprim') => 'danger',
            str_contains($action, 'echec') || str_contains($action, 'suspendu')
                || str_contains($action, 'bloque') => 'warning',
            default => 'info',
        };
    }

    private function messageDepuisAudit(JournalAudit $log): string
    {
        $action = ucfirst(str_replace('_', ' ', $log->action));

        if ($log->utilisateur) {
            $qui = trim("{$log->utilisateur->prenom} {$log->utilisateur->nom}");

            return "{$action} — {$qui}";
        }

        return $log->table_concernee
            ? "{$action} sur {$log->table_concernee}"
            : $action;
    }

    private function videUtilisateurs(): array
    {
        return [
            'total' => 0, 'patients' => 0, 'medecins' => 0,
            'familles' => 0, 'admins' => 0, 'actifs' => 0,
            'inactifs' => 0, 'suspendus' => 0, 'nouveaux_7j' => 0,
        ];
    }

    private function videAlertes(): array
    {
        return [
            'total_actives' => 0, 'critiques' => 0, 'urgentes' => 0,
            'avertissements' => 0, 'normales' => 0, 'resolues_aujourd_hui' => 0,
        ];
    }
}
