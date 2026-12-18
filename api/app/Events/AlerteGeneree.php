<?php

namespace App\Events;

use App\Models\Alerte;
use Illuminate\Broadcasting\InteractsWithSockets;
use Illuminate\Foundation\Events\Dispatchable;
use Illuminate\Queue\SerializesModels;

/**
 * ============================================================
 * Événement AlerteGeneree
 * ============================================================
 *
 * Déclenché immédiatement après la création d'une alerte
 * par le moteur de règles.
 *
 * Architecture Event/Listener (Clean Architecture) :
 *   L'événement découple le code qui crée l'alerte (MoteurAlerteService)
 *   du code qui réagit (EnvoyerNotificationsListener, JournaliserAlerteListener).
 *
 * Avantages :
 *   - On peut ajouter de nouveaux Listeners sans modifier le Service
 *   - Les Listeners peuvent être mis en queue (async)
 *   - Testabilité : on peut écouter les événements en tests
 *
 * Utilisé par :
 *   - EnvoyerNotificationsAlerteListener → envoie les notifications
 *   - JournaliserAlerteListener          → journal d'audit
 * ============================================================
 */
class AlerteGeneree
{
    use Dispatchable;
    use InteractsWithSockets;
    use SerializesModels;

    /**
     * @param  Alerte  $alerte  L'alerte nouvellement créée
     */
    public function __construct(
        public readonly Alerte $alerte
    ) {}
}
