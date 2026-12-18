<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Services\RapportService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/**
 * ============================================================
 * RapportController — Module K : Rapports
 * ============================================================
 *
 * CORRECTIONS APPLIQUÉES :
 *   FIX-RAP-01 : telechargerPdf() rapport global — retourne désormais
 *                du JSON pur au lieu d'un JSON encodé avec Content-Type
 *                application/pdf. Ce mauvais Content-Type provoquait une
 *                FormatException JSON "position 16065" côté Flutter/Dio
 *                car Dio tentait de parser les bytes du pseudo-PDF comme JSON.
 *   FIX-RAP-02 : telechargerExcel() rapport global — même correction.
 *   FIX-RAP-03 : Ajout d'un endpoint dédié /rapports/global/json pour
 *                le rapport global admin (évite les ambiguïtés).
 *
 * Routes (préfixe /api/rapports) :
 *   GET  /rapports/mensuel              → rapportMensuel()    Patient connecté
 *   GET  /rapports/patient/{id}/mensuel → rapportPatient()    Médecin → patient
 *   GET  /rapports/patient/{id}/pdf     → telechargerPdf()    PDF téléchargeable
 *   GET  /rapports/patient/{id}/excel   → telechargerExcel()  Excel téléchargeable
 *   GET  /rapports/admin/global         → rapportGlobal()     Admin (JSON)
 * ============================================================
 */
class RapportController extends Controller
{
    public function __construct(
        private readonly RapportService $rapportService
    ) {}

    // ─────────────────────────────────────────────────────────────────────
    // GET /api/rapports/mensuel?mois=1&annee=2025
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Rapport mensuel du patient connecté (données brutes JSON pour Flutter).
     *
     * Query params : ?mois=1&annee=2025
     */
    public function rapportMensuel(Request $requete): JsonResponse
    {
        $requete->validate([
            'mois' => ['required', 'integer', 'min:1', 'max:12'],
            'annee' => ['required', 'integer', 'min:2020', 'max:'.(date('Y') + 1)],
        ]);

        $rapport = $this->rapportService->genererRapportMensuel(
            $requete->user()->id,
            (int) $requete->get('mois'),
            (int) $requete->get('annee')
        );

        return response()->json([
            'succes' => true,
            'donnees' => $rapport,
        ]);
    }

    // ─────────────────────────────────────────────────────────────────────
    // GET /api/rapports/patient/{patientId}/mensuel
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Rapport mensuel d'un patient spécifique (médecin/admin).
     *
     * Query params : ?mois=1&annee=2025
     */
    public function rapportPatient(Request $requete, string $patientId): JsonResponse
    {
        $requete->validate([
            'mois' => ['required', 'integer', 'min:1', 'max:12'],
            'annee' => ['required', 'integer', 'min:2020', 'max:'.(date('Y') + 1)],
        ]);

        // Rapport global admin (patientId = '0' ou 'global')
        $isGlobal = in_array($patientId, [
            '0',
            '00000000-0000-0000-0000-000000000000',
            'global',
        ]);

        if ($isGlobal) {
            $rapport = $this->rapportService->genererRapportGlobal(
                (int) $requete->get('mois'),
                (int) $requete->get('annee')
            );

            return response()->json([
                'succes' => true,
                'donnees' => $rapport,
            ]);
        }

        $rapport = $this->rapportService->genererRapportMensuelPatient(
            $requete->user(),
            $patientId,
            (int) $requete->get('mois'),
            (int) $requete->get('annee')
        );

        return response()->json([
            'succes' => true,
            'donnees' => $rapport,
        ]);
    }

    // ─────────────────────────────────────────────────────────────────────
    // GET /api/rapports/patient/{patientId}/pdf
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Génère et retourne le rapport mensuel au format PDF.
     *
     * FIX-RAP-01 : Pour le rapport global (patientId = 'global' | '0'),
     * on retourne désormais du JSON pur (pas un JSON déguisé en PDF).
     * Cela évite la FormatException "position 16065" dans Flutter.
     *
     * Query params : ?mois=1&annee=2025
     */
    public function telechargerPdf(Request $requete, string $patientId): mixed
    {
        $requete->validate([
            'mois' => ['required', 'integer', 'min:1', 'max:12'],
            'annee' => ['required', 'integer', 'min:2020', 'max:'.(date('Y') + 1)],
        ]);

        $mois = (int) $requete->get('mois');
        $annee = (int) $requete->get('annee');

        // Rapport global admin
        $isGlobal = in_array($patientId, [
            '0',
            '00000000-0000-0000-0000-000000000000',
            'global',
        ]);

        if ($isGlobal) {
            // FIX-RAP-01 : Retourner JSON pur — PAS de Content-Type PDF
            // L'ancien code faisait json_encode(...) avec Content-Type: application/pdf
            // ce qui causait une FormatException JSON côté Flutter (position 16065).
            $rapport = $this->rapportService->genererRapportGlobal($mois, $annee);

            return response()->json([
                'succes' => true,
                'format' => 'json',
                'donnees' => $rapport,
                'fichier' => "rapport_global_{$annee}_{$mois}.json",
                'message' => 'Le rapport global est disponible au format JSON.',
            ]);
        }

        try {
            $pdf = $this->rapportService->genererPdf(
                $requete->user(),
                $patientId,
                $mois,
                $annee
            );

            $nomFichier = "rapport_sante_{$patientId}_{$annee}_{$mois}.pdf";

            return response($pdf, 200, [
                'Content-Type' => 'application/pdf',
                'Content-Disposition' => "attachment; filename=\"{$nomFichier}\"",
            ]);

        } catch (\Exception $e) {
            return response()->json([
                'succes' => false,
                'message' => 'Erreur lors de la génération du PDF.',
            ], 500);
        }
    }

    // ─────────────────────────────────────────────────────────────────────
    // GET /api/rapports/patient/{patientId}/excel
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Génère et retourne le rapport mensuel au format Excel (.xlsx).
     *
     * FIX-RAP-02 : Pour le rapport global, retourner JSON pur
     * au lieu d'un contenu CSV avec Content-Type Excel.
     *
     * Query params : ?mois=1&annee=2025
     */
    public function telechargerExcel(Request $requete, string $patientId): mixed
    {
        $requete->validate([
            'mois' => ['required', 'integer', 'min:1', 'max:12'],
            'annee' => ['required', 'integer', 'min:2020', 'max:'.(date('Y') + 1)],
        ]);

        $mois = (int) $requete->get('mois');
        $annee = (int) $requete->get('annee');

        // Rapport global admin
        $isGlobal = in_array($patientId, [
            '0',
            '00000000-0000-0000-0000-000000000000',
            'global',
        ]);

        if ($isGlobal) {
            // FIX-RAP-02 : Retourner JSON pur au lieu d'un pseudo-Excel
            // L'ancien code envoyait du CSV avec Content-Type xlsx, ce qui
            // pouvait aussi provoquer des erreurs de parsing dans Flutter.
            $rapport = $this->rapportService->genererRapportGlobal($mois, $annee);

            return response()->json([
                'succes' => true,
                'format' => 'json',
                'donnees' => $rapport,
                'fichier' => "rapport_global_{$annee}_{$mois}.json",
                'message' => 'Le rapport global est disponible au format JSON.',
            ]);
        }

        try {
            $excel = $this->rapportService->genererExcel(
                $requete->user(),
                $patientId,
                $mois,
                $annee
            );

            $nomFichier = "rapport_sante_{$patientId}_{$annee}_{$mois}.xlsx";

            return response($excel, 200, [
                'Content-Type' => 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
                'Content-Disposition' => "attachment; filename=\"{$nomFichier}\"",
            ]);

        } catch (\Exception $e) {
            return response()->json([
                'succes' => false,
                'message' => 'Erreur lors de la génération du fichier Excel.',
            ], 500);
        }
    }

    // ─────────────────────────────────────────────────────────────────────
    // GET /api/rapports/admin/global
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Rapport global de la plateforme (admin uniquement).
     * Statistiques agrégées sur tous les patients.
     *
     * Query params : ?mois=1&annee=2025
     */
    public function rapportGlobal(Request $requete): JsonResponse
    {
        $requete->validate([
            'mois' => ['nullable', 'integer', 'min:1', 'max:12'],
            'annee' => ['nullable', 'integer', 'min:2020', 'max:'.(date('Y') + 1)],
        ]);

        $rapport = $this->rapportService->genererRapportGlobal(
            (int) $requete->get('mois', date('n')),
            (int) $requete->get('annee', date('Y'))
        );

        return response()->json([
            'succes' => true,
            'donnees' => $rapport,
        ]);
    }
}
