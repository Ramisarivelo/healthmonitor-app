<?php

// ============================================================
// CHEMIN : api/app/Providers/AppServiceProvider.php
// ============================================================

namespace App\Providers;

use App\Repositories\Eloquent\AlertRepository;
use App\Repositories\Eloquent\DashboardRepository;
use App\Repositories\Eloquent\FamilleRepository;
use App\Repositories\Eloquent\MedecinRepository;
use App\Repositories\Eloquent\ParametreVitalRepository;
use App\Repositories\Eloquent\ProfilMedicalRepository;
use App\Repositories\Eloquent\RecommandationRepository;
use App\Repositories\Eloquent\SeuilAlerteRepository;
use App\Repositories\Eloquent\UtilisateurRepository;
use App\Repositories\Interfaces\IAlertRepository;
use App\Repositories\Interfaces\IDashboardRepository;
use App\Repositories\Interfaces\IFamilleRepository;
use App\Repositories\Interfaces\IMedecinRepository;
use App\Repositories\Interfaces\IParametreVitalRepository;
use App\Repositories\Interfaces\IProfilMedicalRepository;
use App\Repositories\Interfaces\IRecommandationRepository;
use App\Repositories\Interfaces\ISeuilAlerteRepository;
use App\Repositories\Interfaces\IUtilisateurRepository;
// Services Admin
use App\Services\Admin\ServiceConfigurationNotification;
use App\Services\Admin\ServiceConfigurationSecurite;
use App\Services\Admin\ServiceJournalisation;
use App\Services\Admin\ServiceSurveillanceApi;
use App\Services\DashboardAdminService;
use Illuminate\Support\ServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    public function register(): void
    {
        // ── Bindings Repository (Interface → Implémentation) ────────────────
        $this->app->bind(IUtilisateurRepository::class, UtilisateurRepository::class);
        $this->app->bind(IProfilMedicalRepository::class, ProfilMedicalRepository::class);
        $this->app->bind(IParametreVitalRepository::class, ParametreVitalRepository::class);
        $this->app->bind(IAlertRepository::class, AlertRepository::class);
        $this->app->bind(ISeuilAlerteRepository::class, SeuilAlerteRepository::class);
        $this->app->bind(IFamilleRepository::class, FamilleRepository::class);
        $this->app->bind(IMedecinRepository::class, MedecinRepository::class);
        $this->app->bind(IDashboardRepository::class, DashboardRepository::class);
        $this->app->bind(IRecommandationRepository::class, RecommandationRepository::class);

        // ── Services Admin — FACTORY CLOSURES EXPLICITES ────────────────────
        // ServiceJournalisation
        $this->app->singleton(ServiceJournalisation::class, function ($app) {
            return new ServiceJournalisation;
        });

        // ServiceConfigurationSecurite — dépend de ServiceJournalisation
        $this->app->singleton(ServiceConfigurationSecurite::class, function ($app) {
            return new ServiceConfigurationSecurite(
                $app->make(ServiceJournalisation::class)
            );
        });

        // ServiceConfigurationNotification — dépend de ServiceJournalisation
        $this->app->singleton(ServiceConfigurationNotification::class, function ($app) {
            return new ServiceConfigurationNotification(
                $app->make(ServiceJournalisation::class)
            );
        });

        // ServiceSurveillanceApi
        $this->app->singleton(ServiceSurveillanceApi::class, function ($app) {
            return new ServiceSurveillanceApi;
        });

        // DashboardAdminService — singleton explicite
        $this->app->singleton(DashboardAdminService::class, function ($app) {
            return new DashboardAdminService;
        });
    }

    public function boot(): void {}
}
