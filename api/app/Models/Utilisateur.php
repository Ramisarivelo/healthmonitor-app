<?php

namespace App\Models;

use App\Enums\RoleUtilisateur;
use App\Enums\StatutAlerte;
use App\Enums\StatutCompte;
use App\Traits\EnregistrableAudit;
use App\Traits\HasUuid;
use Illuminate\Contracts\Auth\MustVerifyEmail;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\HasOne;
use Illuminate\Database\Eloquent\SoftDeletes;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;
// ✅ CORRECTION : import du trait HasApiTokens (Sanctum)
use Laravel\Sanctum\HasApiTokens;

class Utilisateur extends Authenticatable implements MustVerifyEmail
{
    use EnregistrableAudit;

    // ✅ CORRECTION : Ajout de HasApiTokens pour les tokens Sanctum
    use HasApiTokens;
    use HasFactory;
    use HasUuid;
    use Notifiable;
    use SoftDeletes;

    protected $table = 'utilisateurs';

    protected $fillable = [
        'nom',
        'prenom',
        'email',
        'mot_de_passe',
        'telephone',
        'role',
        'statut',
        'photo_profil',
        'email_verifie_a',
        'double_auth_active',
        'secret_double_auth',
        'derniere_connexion_a',
        'adresse_ip_derniere_connexion',
    ];

    protected $hidden = [
        'mot_de_passe',
        'remember_token',
        'fcm_token',
        'fcm_platform',
        'fcm_updated_a',
        'adresse_ip_derniere_connexion',
        'secret_double_auth',
    ];

    protected $casts = [
        'role' => RoleUtilisateur::class,
        'statut' => StatutCompte::class,
        'email_verifie_a' => 'datetime',
        'derniere_connexion_a' => 'datetime',
        'double_auth_active' => 'boolean',
        'mot_de_passe' => 'hashed',
    ];

    // =========================================================================
    // RELATIONS
    // =========================================================================

    public function profilMedical(): HasOne
    {
        return $this->hasOne(ProfilMedical::class, 'utilisateur_id');
    }

    public function journauxAudit(): HasMany
    {
        return $this->hasMany(JournalAudit::class, 'utilisateur_id');
    }

    public function medecins(): BelongsToMany
    {
        return $this->belongsToMany(
            Utilisateur::class, 'patient_medecin', 'patient_id', 'medecin_id'
        )->withTimestamps()->withPivot(['actif', 'date_affectation']);
    }

    public function patients(): BelongsToMany
    {
        return $this->belongsToMany(
            Utilisateur::class, 'patient_medecin', 'medecin_id', 'patient_id'
        )->withTimestamps()->withPivot(['actif', 'date_affectation']);
    }

    public function famille(): BelongsToMany
    {
        return $this->belongsToMany(
            Utilisateur::class, 'patient_famille', 'patient_id', 'famille_id'
        )->withTimestamps()->withPivot(['actif', 'lien_parente']);
    }

    public function tokensReinit(): HasMany
    {
        return $this->hasMany(TokenReinitialisation::class, 'utilisateur_id');
    }

    public function parametresVitaux(): HasMany
    {
        return $this->hasMany(ParametreVital::class, 'patient_id');
    }

    public function mesuresVitales(): HasMany
    {
        return $this->parametresVitaux();
    }

    public function alertes(): HasMany
    {
        return $this->hasMany(Alerte::class, 'patient_id');
    }

    public function seuilsAlerte(): HasMany
    {
        return $this->hasMany(SeuilAlertePersonnalise::class, 'patient_id');
    }

    public function alertesActives(): HasMany
    {
        return $this->hasMany(Alerte::class, 'patient_id')
            ->whereIn('statut', StatutAlerte::valeursActives())
            ->orderByRaw("
                        CASE niveau
                            WHEN 'urgence' THEN 1
                            WHEN 'avertissement' THEN 2
                            ELSE 3
                        END
                    ")
            ->orderBy('created_at', 'desc');
    }

    public function recommandationsRecues(): HasMany
    {
        return $this->hasMany(Recommandation::class, 'patient_id');
    }

    public function recommandationsEmises(): HasMany
    {
        return $this->hasMany(Recommandation::class, 'medecin_id');
    }

    // =========================================================================
    // ACCESSEURS
    // =========================================================================

    public function getNomCompletAttribute(): string
    {
        return trim("{$this->prenom} {$this->nom}");
    }

    public function estActif(): bool
    {
        return $this->statut->peutSeConnecter();
    }

    public function aLaRole(RoleUtilisateur|string $role): bool
    {
        $valeur = $role instanceof RoleUtilisateur ? $role->value : $role;

        return $this->role->value === $valeur;
    }

    // =========================================================================
    // OVERRIDE AUTHENTIFICATION LARAVEL
    // =========================================================================

    public function getAuthPassword(): string
    {
        return $this->mot_de_passe;
    }

    public function getAuthPasswordName(): string
    {
        return 'mot_de_passe';
    }

    // =========================================================================
    // CORRECTIF — Implémentation MustVerifyEmail
    // =========================================================================

    public function hasVerifiedEmail(): bool
    {
        return ! is_null($this->email_verifie_a);
    }

    public function markEmailAsVerified(): bool
    {
        return $this->forceFill([
            'email_verifie_a' => $this->freshTimestamp(),
        ])->save();
    }

    public function getEmailForVerification(): string
    {
        return $this->email;
    }

    public function emailEstVerifie(): bool
    {
        return $this->hasVerifiedEmail();
    }
}
