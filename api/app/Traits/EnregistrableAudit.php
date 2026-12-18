<?php

namespace App\Traits;

use App\Models\JournalAudit;
use Illuminate\Support\Facades\Auth;

/**
 * Trait EnregistrableAudit
 *
 * Mixin de journalisation automatique sur les modèles Eloquent.
 * Toute entité qui utilise ce trait voit ses créations, modifications
 * et suppressions consignées dans la table journal_audits.
 *
 * CORRECTIF : journaliser() doit être static pour être appelée depuis
 * les closures de bootEnregistrableAudit(). En PHP, les méthodes privées
 * ne peuvent pas être appelées via static:: depuis un trait — on utilise
 * donc une méthode protected static.
 */
trait EnregistrableAudit
{
    /**
     * Enregistre les événements Eloquent : créé, modifié, supprimé.
     */
    public static function bootEnregistrableAudit(): void
    {
        static::created(function ($model) {
            static::journaliser('creation', $model);
        });

        static::updated(function ($model) {
            static::journaliser('modification', $model, $model->getChanges());
        });

        static::deleted(function ($model) {
            static::journaliser('suppression', $model);
        });
    }

    /**
     * Crée une entrée dans le journal d'audit.
     *
     * ✅ CORRECTION BUG-BE-08 : Vérification du contexte HTTP
     * pour éviter l'appel à Request::ip() hors contexte.
     *
     * @param  string  $action  Type d'action : creation, modification, suppression
     * @param  mixed  $modele  L'instance du modèle concerné
     * @param  array  $changements  Les champs modifiés (pour les mises à jour)
     */
    protected static function journaliser(string $action, $modele, array $changements = []): void
    {
        // Éviter les boucles infinies : le journal ne se journalise pas lui-même
        if ($modele instanceof JournalAudit) {
            return;
        }

        JournalAudit::create([
            'utilisateur_id' => Auth::id(),
            'action' => $action,
            'table_concernee' => $modele->getTable(),
            'enregistrement_id' => (string) $modele->getKey(),
            // Ne jamais dupliquer les valeurs médicales ni les secrets dans ce journal.
            'changements' => $changements ? json_encode(array_values(array_diff(
                array_keys($changements), $modele->getHidden()
            ))) : null,
            'cree_a' => now(),
        ]);
    }
}
