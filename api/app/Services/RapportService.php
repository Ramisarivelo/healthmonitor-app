<?php

namespace App\Services;

use App\Enums\RoleUtilisateur;
use App\Enums\TypeParametreVital;
use App\Exceptions\OperationNonAutoriseeException;
use App\Exports\RapportMensuelExport;
use App\Models\Utilisateur;
use App\Repositories\Interfaces\IAlertRepository;
use App\Repositories\Interfaces\IParametreVitalRepository;
use Barryvdh\DomPDF\Facade\Pdf;
use Carbon\Carbon;
use Maatwebsite\Excel\Facades\Excel;

/**
 * ============================================================
 * RapportService — Module K : Rapports
 * ============================================================
 *
 * Génère des rapports médicaux structurés :
 *   - Rapport mensuel patient (JSON → Flutter)
 *   - Export PDF (via DomPDF)
 *   - Export Excel (via PhpSpreadsheet)
 *   - Rapport global admin
 *
 * Architecture :
 *   - Les données proviennent des repositories (pas d'Eloquent direct)
 *   - Le formatage PDF/Excel est délégué à des classes Export dédiées
 *   - Le service retourne des tableaux de données structurées
 * ============================================================
 */
class RapportService
{
    public function __construct(
        private readonly IParametreVitalRepository $parametreVitalRepository,
        private readonly IAlertRepository $alertRepository,
    ) {}

    // ─────────────────────────────────────────────────────────────────────
    // Rapport mensuel patient (JSON)
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Génère le rapport mensuel du patient (données structurées pour Flutter).
     *
     * @param  int  $mois  1-12
     */
    public function genererRapportMensuel(string $patientId, int $mois, int $annee): array
    {
        $debut = Carbon::create($annee, $mois, 1)->startOfMonth();
        $fin = Carbon::create($annee, $mois, 1)->endOfMonth();

        $statistiquesParType = [];
        foreach (TypeParametreVital::cases() as $type) {
            $statistiquesParType[$type->value] = $this->statistiquesType(
                $patientId, $type, $debut, $fin
            );
        }

        $alertes = $this->alertRepository->historique($patientId, [
            'date_debut' => $debut->toDateString(),
            'date_fin' => $fin->toDateString(),
        ], 100);

        $patient = Utilisateur::find($patientId);

        return [
            'patient' => [
                'id' => $patient?->id,
                'nom_complet' => $patient?->nom_complet,
                'email' => $patient?->email,
                'telephone' => $patient?->telephone,
            ],
            'periode' => [
                'mois' => $mois,
                'annee' => $annee,
                'debut' => $debut->toDateString(),
                'fin' => $fin->toDateString(),
                'nb_jours' => $debut->daysInMonth,
            ],
            'statistiques' => $statistiquesParType,
            'resume_alertes' => [
                'total' => $alertes->total(),
                'par_niveau' => $alertes->groupBy('niveau')
                    ->map(fn ($g) => $g->count())
                    ->toArray(),
            ],
            'genere_a' => now()->toIso8601String(),
        ];
    }

    /**
     * Rapport mensuel d'un patient spécifique (médecin/admin).
     *
     * @throws OperationNonAutoriseeException
     */
    public function genererRapportMensuelPatient(
        Utilisateur $demandeur,
        string $patientId,
        int $mois,
        int $annee
    ): array {
        $this->verifierAccesMedecin($demandeur, $patientId);

        return $this->genererRapportMensuel($patientId, $mois, $annee);
    }

    // ─────────────────────────────────────────────────────────────────────
    // Export PDF — IMPLÉMENTATION RÉELLE
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Génère le PDF du rapport mensuel.
     * Utilise DomPDF via la façade Pdf.
     *
     * @return string Contenu binaire du PDF
     *
     * @throws OperationNonAutoriseeException
     * @throws \RuntimeException
     */
    public function genererPdf(
        Utilisateur $demandeur,
        string $patientId,
        int $mois,
        int $annee
    ): string {
        $this->verifierAccesMedecin($demandeur, $patientId);

        $rapport = $this->genererRapportMensuel($patientId, $mois, $annee);
        $patient = Utilisateur::find($patientId);

        // Vérifier que DomPDF est disponible
        if (! class_exists(Pdf::class)) {
            throw new \RuntimeException(
                'Le package barryvdh/laravel-dompdf n\'est pas installé. '
                .'Exécutez : composer require barryvdh/laravel-dompdf'
            );
        }

        $pdf = Pdf::loadView('rapports.mensuel-pdf', [
            'rapport' => $rapport,
            'patient' => $patient,
            'mois' => $mois,
            'annee' => $annee,
            'nomMois' => $this->getNomMois($mois),
        ]);

        // Configuration du PDF
        $pdf->setPaper('A4', 'portrait');
        $pdf->setOptions([
            'defaultFont' => 'sans-serif',
            'isHtml5ParserEnabled' => true,
            'isRemoteEnabled' => true,
        ]);

        return $pdf->output();
    }

    // ─────────────────────────────────────────────────────────────────────
    // Export Excel — IMPLÉMENTATION RÉELLE
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Génère le fichier Excel du rapport mensuel.
     * Utilise Maatwebsite Excel.
     *
     * @return string Contenu binaire du fichier
     *
     * @throws OperationNonAutoriseeException
     * @throws \RuntimeException
     */
    public function genererExcel(
        Utilisateur $demandeur,
        string $patientId,
        int $mois,
        int $annee
    ): string {
        $this->verifierAccesMedecin($demandeur, $patientId);

        $rapport = $this->genererRapportMensuel($patientId, $mois, $annee);
        $patient = Utilisateur::find($patientId);

        // Vérifier que le package Excel est disponible
        if (! class_exists(Excel::class)) {
            throw new \RuntimeException(
                'Le package maatwebsite/excel n\'est pas installé. '
                .'Exécutez : composer require maatwebsite/excel'
            );
        }

        // Créer un export personnalisé avec toutes les données
        $export = new RapportMensuelExport($rapport, $patient, $mois, $annee);

        return Excel::raw($export, \Maatwebsite\Excel\Excel::XLSX);
    }

    // ─────────────────────────────────────────────────────────────────────
    // Rapport global admin
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Rapport global de la plateforme (admin uniquement).
     */
    public function genererRapportGlobal(int $mois, int $annee): array
    {
        $debut = Carbon::create($annee, $mois, 1)->startOfMonth();
        $fin = Carbon::create($annee, $mois, 1)->endOfMonth();

        $statsAlertes = $this->alertRepository->statistiquesGlobales();

        return [
            'periode' => [
                'mois' => $mois,
                'annee' => $annee,
                'debut' => $debut->toDateString(),
                'fin' => $fin->toDateString(),
            ],
            'statistiques_alertes' => $statsAlertes,
            'total_patients' => Utilisateur::where('role', 'patient')->count(),
            'total_medecins' => Utilisateur::where('role', 'medecin')->count(),
            'genere_a' => now()->toIso8601String(),
        ];
    }

    // ─────────────────────────────────────────────────────────────────────
    // MÉTHODES PRIVÉES
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Calcule les statistiques d'un type de paramètre pour une période.
     */
    private function statistiquesType(
        string $patientId,
        TypeParametreVital $type,
        Carbon $debut,
        Carbon $fin
    ): array {
        $mesures = $this->parametreVitalRepository->mesuresDansPeriode(
            $patientId, $type, $debut, $fin
        );

        if ($mesures->isEmpty()) {
            return [
                'type' => $type->value,
                'libelle' => $type->libelle(),
                'unite' => $type->unite(),
                'nb_mesures' => 0,
                'min' => null,
                'max' => null,
                'moyenne' => null,
            ];
        }

        $valeursPrimaires = $mesures->map(fn ($m) => $m->valeur ?? $m->valeur_primaire);
        $valeursSecondaires = $mesures->whereNotNull('valeur_secondaire')->pluck('valeur_secondaire');

        $result = [
            'type' => $type->value,
            'libelle' => $type->libelle(),
            'unite' => $type->unite(),
            'nb_mesures' => $mesures->count(),
            'min' => $valeursPrimaires->min(),
            'max' => $valeursPrimaires->max(),
            'moyenne' => round($valeursPrimaires->avg(), 2),
        ];

        // Pour la tension, ajouter les stats secondaires
        if ($type->estBiValeur() && $valeursSecondaires->isNotEmpty()) {
            $result['min_secondaire'] = $valeursSecondaires->min();
            $result['max_secondaire'] = $valeursSecondaires->max();
            $result['moyenne_secondaire'] = round($valeursSecondaires->avg(), 2);
        }

        return $result;
    }

    /**
     * Vérifie que le demandeur est médecin ou admin.
     *
     * @throws OperationNonAutoriseeException
     */
    private function verifierAccesMedecin(Utilisateur $demandeur, string $patientId): void
    {
        if ($demandeur->aLaRole(RoleUtilisateur::ADMIN)) {
            return;
        }

        // Un patient peut accéder à ses propres rapports
        if ($demandeur->aLaRole(RoleUtilisateur::PATIENT) && $demandeur->id === $patientId) {
            return;
        }

        if ($demandeur->aLaRole(RoleUtilisateur::MEDECIN)) {
            $estMedecin = $demandeur->patients()
                ->where('patient_id', $patientId)
                ->where('actif', true)
                ->exists();

            if ($estMedecin) {
                return;
            }
        }

        throw new OperationNonAutoriseeException(
            'Vous n\'avez pas accès aux rapports de ce patient.'
        );
    }

    /**
     * Retourne le nom du mois en français.
     */
    private function getNomMois(int $mois): string
    {
        $noms = [
            1 => 'Janvier', 2 => 'Février', 3 => 'Mars',
            4 => 'Avril', 5 => 'Mai', 6 => 'Juin',
            7 => 'Juillet', 8 => 'Août', 9 => 'Septembre',
            10 => 'Octobre', 11 => 'Novembre', 12 => 'Décembre',
        ];

        return $noms[$mois] ?? 'Inconnu';
    }
}
