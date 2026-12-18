<?php

namespace App\Repositories\Admin;

use App\Models\JournalAudit;
use App\Models\JournalSysteme;
use Carbon\Carbon;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;

/**
 * ====================================================================
 * RepositoryJournal
 * ====================================================================
 *
 * Accès aux données des deux tables de journalisation :
 *   - journaux_systeme  → événements applicatifs (ServiceJournalisation)
 *   - journal_audits    → CRUD automatique (Trait EnregistrableAudit)
 *
 * Ce repository rassemble toutes les requêtes SQL liées aux logs
 * pour que les services restent exempts de logique de persistance.
 * ====================================================================
 */
class RepositoryJournal
{
    /**
     * Liste paginée des journaux système avec filtres.
     *
     * @param  array  $filtres  categorie, severite, action, utilisateur_id,
     *                          adresse_ip, date_debut, date_fin, recherche
     */
    public function listerSysteme(array $filtres = [], int $parPage = 50): LengthAwarePaginator
    {
        $requete = JournalSysteme::with(['utilisateur:id,nom,prenom,role'])
            ->orderBy('cree_a', 'desc');

        if (! empty($filtres['categorie'])) {
            $requete->where('categorie', $filtres['categorie']);
        }
        if (! empty($filtres['severite'])) {
            $requete->where('severite', $filtres['severite']);
        }
        if (! empty($filtres['action'])) {
            $requete->where('action', $filtres['action']);
        }
        if (! empty($filtres['utilisateur_id'])) {
            $requete->where('utilisateur_id', $filtres['utilisateur_id']);
        }
        if (! empty($filtres['adresse_ip'])) {
            $requete->where('adresse_ip', $filtres['adresse_ip']);
        }
        if (! empty($filtres['date_debut'])) {
            $requete->where('cree_a', '>=', Carbon::parse($filtres['date_debut'])->startOfDay());
        }
        if (! empty($filtres['date_fin'])) {
            $requete->where('cree_a', '<=', Carbon::parse($filtres['date_fin'])->endOfDay());
        }
        if (! empty($filtres['recherche'])) {
            $requete->where('message', 'ILIKE', '%'.$filtres['recherche'].'%');
        }

        return $requete->paginate($parPage);
    }

    /**
     * Liste paginée du journal d'audit Eloquent avec filtres.
     *
     * @param  array  $filtres  table_concernee, action, utilisateur_id, date_debut, date_fin
     */
    public function listerAudit(array $filtres = [], int $parPage = 50): LengthAwarePaginator
    {
        $requete = JournalAudit::with(['utilisateur:id,nom,prenom,role'])
            ->orderBy('cree_a', 'desc');

        if (! empty($filtres['table_concernee'])) {
            $requete->where('table_concernee', $filtres['table_concernee']);
        }
        if (! empty($filtres['action'])) {
            $requete->where('action', $filtres['action']);
        }
        if (! empty($filtres['utilisateur_id'])) {
            $requete->where('utilisateur_id', $filtres['utilisateur_id']);
        }
        if (! empty($filtres['date_debut'])) {
            $requete->where('cree_a', '>=', Carbon::parse($filtres['date_debut'])->startOfDay());
        }
        if (! empty($filtres['date_fin'])) {
            $requete->where('cree_a', '<=', Carbon::parse($filtres['date_fin'])->endOfDay());
        }

        return $requete->paginate($parPage);
    }

    /**
     * Retourne les statistiques agrégées des deux journaux.
     */
    public function statistiques(int $jours = 7): array
    {
        $debut = now()->subDays($jours)->startOfDay();

        $systemeParseverite = JournalSysteme::where('cree_a', '>=', $debut)
            ->selectRaw('severite, COUNT(*) as total')
            ->groupBy('severite')
            ->pluck('total', 'severite')
            ->all();

        $auditParAction = JournalAudit::where('cree_a', '>=', $debut)
            ->selectRaw('action, COUNT(*) as total')
            ->groupBy('action')
            ->orderByDesc('total')
            ->limit(10)
            ->pluck('total', 'action')
            ->all();

        return [
            'systeme_par_severite' => $systemeParseverite,
            'audit_par_action' => $auditParAction,
            'total_systeme' => array_sum($systemeParseverite),
            'total_audit' => array_sum($auditParAction),
        ];
    }

    /**
     * Purge les journaux antérieurs à N jours.
     *
     * @return array ['systeme' => int, 'audit' => int]
     */
    public function purger(int $retenirJours = 90): array
    {
        $dateLimit = now()->subDays($retenirJours);

        $nbSysteme = JournalSysteme::where('cree_a', '<', $dateLimit)->count();
        JournalSysteme::where('cree_a', '<', $dateLimit)->delete();

        $nbAudit = JournalAudit::where('cree_a', '<', $dateLimit)->count();
        JournalAudit::where('cree_a', '<', $dateLimit)->delete();

        return ['systeme' => $nbSysteme, 'audit' => $nbAudit];
    }
}
