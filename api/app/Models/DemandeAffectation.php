<?php

// ============================================================
// CHEMIN : api/app/Models/DemandeAffectation.php
// ============================================================

namespace App\Models;

use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class DemandeAffectation extends Model
{
    use HasUuids;

    protected $table = 'demandes_affectation';

    protected $fillable = [
        'id',
        'patient_id',
        'medecin_id',
        'statut',
        'message_patient',
        'reponse_medecin',
        'repondu_a',
    ];

    protected $casts = [
        'repondu_a' => 'datetime',
    ];

    public function patient(): BelongsTo
    {
        return $this->belongsTo(Utilisateur::class, 'patient_id');
    }

    public function medecin(): BelongsTo
    {
        return $this->belongsTo(Utilisateur::class, 'medecin_id');
    }

    public function estEnAttente(): bool
    {
        return $this->statut === 'en_attente';
    }

    public function estAcceptee(): bool
    {
        return $this->statut === 'acceptee';
    }

    public function estRefusee(): bool
    {
        return $this->statut === 'refusee';
    }
}
