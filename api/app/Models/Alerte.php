<?php

namespace App\Models;

use App\Enums\NiveauAlerte;
use App\Enums\StatutAlerte;
use App\Exceptions\TransitionStatutInvalideException;
use App\Traits\HasUuid;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\SoftDeletes;

/**
 * Modèle Alerte — Version complète Module E
 * Cycle de vie : GENEREE → ENVOYEE → ACQUITTEE → RESOLUE | FAUX_POSITIF
 */
class Alerte extends Model
{
    use HasFactory, HasUuid, SoftDeletes;

    protected $table = 'alertes';

    protected $fillable = [
        'patient_id', 'parametre_vital_id', 'niveau', 'statut', 'message',
        'raison_faux_positif', 'note_resolution', 'notifications_envoyees',
        'acquittee_a', 'acquittee_par_id', 'resolue_a', 'resolue_par_id',
    ];

    protected $casts = [
        'niveau' => NiveauAlerte::class,
        'statut' => StatutAlerte::class,
        'notifications_envoyees' => 'boolean',
        'acquittee_a' => 'datetime',
        'resolue_a' => 'datetime',
    ];

    public function patient(): BelongsTo
    {
        return $this->belongsTo(Utilisateur::class, 'patient_id');
    }

    public function parametreVital(): BelongsTo
    {
        return $this->belongsTo(MesureVitale::class, 'parametre_vital_id');
    }

    public function acquitteePar(): BelongsTo
    {
        return $this->belongsTo(Utilisateur::class, 'acquittee_par_id');
    }

    public function resoleuPar(): BelongsTo
    {
        return $this->belongsTo(Utilisateur::class, 'resolue_par_id');
    }

    public function historiquesNotification(): HasMany
    {
        return $this->hasMany(HistoriqueNotification::class, 'alerte_id');
    }

    /**
     * Transition protégée par la machine à états.
     *
     * @throws TransitionStatutInvalideException
     */
    public function transitionnerVers(StatutAlerte $nouveauStatut, array $donnees = []): void
    {
        if (! $this->statut->peutTransitionnerVers($nouveauStatut)) {
            throw new TransitionStatutInvalideException(
                "Transition invalide : {$this->statut->libelle()} → {$nouveauStatut->libelle()}."
            );
        }
        $this->update(array_merge(['statut' => $nouveauStatut->value], $donnees));
    }

    public function marquerEnvoyee(): void
    {
        $this->transitionnerVers(StatutAlerte::ENVOYEE, ['notifications_envoyees' => true]);
    }

    public function acquitter(string $acquitteurId): void
    {
        $this->transitionnerVers(StatutAlerte::ACQUITTEE, [
            'acquittee_a' => now(), 'acquittee_par_id' => $acquitteurId,
        ]);
    }

    public function resoudre(string $resolveurId, ?string $note = null): void
    {
        $this->transitionnerVers(StatutAlerte::RESOLUE, [
            'resolue_a' => now(), 'resolue_par_id' => $resolveurId, 'note_resolution' => $note,
        ]);
    }

    public function signalerFauxPositif(string $signateurId, ?string $raison = null): void
    {
        $this->transitionnerVers(StatutAlerte::FAUX_POSITIF, [
            'resolue_a' => now(), 'resolue_par_id' => $signateurId, 'raison_faux_positif' => $raison,
        ]);
    }

    public function estActive(): bool
    {
        return $this->statut->estActive();
    }

    public function getMinutesEcouleesAttribute(): int
    {
        return (int) $this->created_at->diffInMinutes(now());
    }

    public function necessiteReEscalade(): bool
    {
        return $this->statut === StatutAlerte::ENVOYEE
            && $this->niveau === NiveauAlerte::URGENT
            && $this->minutes_ecoulees >= 15;
    }
}
