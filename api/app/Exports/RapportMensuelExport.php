<?php

namespace App\Exports;

use Maatwebsite\Excel\Concerns\FromArray;
use Maatwebsite\Excel\Concerns\ShouldAutoSize;
use Maatwebsite\Excel\Concerns\WithColumnWidths;
use Maatwebsite\Excel\Concerns\WithEvents;
use Maatwebsite\Excel\Concerns\WithHeadings;
use Maatwebsite\Excel\Concerns\WithStyles;
use Maatwebsite\Excel\Concerns\WithTitle;
use Maatwebsite\Excel\Events\AfterSheet;
use PhpOffice\PhpSpreadsheet\Style\Alignment;
use PhpOffice\PhpSpreadsheet\Style\Border;
use PhpOffice\PhpSpreadsheet\Style\Fill;
use PhpOffice\PhpSpreadsheet\Worksheet\Worksheet;

class RapportMensuelExport implements FromArray, ShouldAutoSize,          // ✅ Interface conservée
    WithColumnWidths, WithEvents, WithHeadings, WithStyles, WithTitle
{
    protected array $rapport;

    protected $patient;

    protected int $mois;

    protected int $annee;

    public function __construct(array $rapport, $patient, int $mois, int $annee)
    {
        $this->rapport = $rapport;
        $this->patient = $patient;
        $this->mois = $mois;
        $this->annee = $annee;
    }

    public function array(): array
    {
        $rows = [];

        // ── Ligne 1 : Titre ─────────────────────────────────────────────────────
        $rows[] = ['RAPPORT MÉDICAL MENSUEL — HealthMonitor'];
        $rows[] = [''];
        $rows[] = [''];

        // ── Lignes 4-6 : Informations patient ─────────────────────────────────
        $rows[] = ['Informations patient', ''];
        $rows[] = ['Nom complet', $this->patient?->nom_complet ?? 'N/A'];
        $rows[] = ['Email', $this->patient?->email ?? 'N/A'];
        $rows[] = ['Téléphone', $this->patient?->telephone ?? 'N/A'];
        $rows[] = [''];

        // ── Lignes 9-10 : Période ──────────────────────────────────────────────
        $rows[] = ['Période du rapport', ''];
        $rows[] = [
            'Du',
            $this->rapport['periode']['debut'] ?? 'N/A',
            'Au',
            $this->rapport['periode']['fin'] ?? 'N/A',
        ];
        $rows[] = [''];

        // ── Lignes 13+ : Tableau des statistiques ─────────────────────────────
        $rows[] = ['STATISTIQUES PAR PARAMÈTRE'];
        $rows[] = [
            'Paramètre',
            'Unité',
            'Nb mesures',
            'Minimum',
            'Maximum',
            'Moyenne',
            'Min (diast.)',
            'Max (diast.)',
            'Moy. (diast.)',
        ];

        $hasSecondary = false;
        foreach ($this->rapport['statistiques'] as $stats) {
            if (isset($stats['min_secondaire'])) {
                $hasSecondary = true;
            }
        }

        foreach ($this->rapport['statistiques'] as $stats) {
            $row = [
                $stats['libelle'] ?? $stats['type'],
                $stats['unite'] ?? '',
                $stats['nb_mesures'] ?? 0,
                $stats['min'] !== null ? number_format($stats['min'], 2, ',', ' ') : '-',
                $stats['max'] !== null ? number_format($stats['max'], 2, ',', ' ') : '-',
                $stats['moyenne'] !== null ? number_format($stats['moyenne'], 2, ',', ' ') : '-',
            ];

            if ($hasSecondary) {
                $row[] = isset($stats['min_secondaire'])
                    ? number_format($stats['min_secondaire'], 2, ',', ' ')
                    : '-';
                $row[] = isset($stats['max_secondaire'])
                    ? number_format($stats['max_secondaire'], 2, ',', ' ')
                    : '-';
                $row[] = isset($stats['moyenne_secondaire'])
                    ? number_format($stats['moyenne_secondaire'], 2, ',', ' ')
                    : '-';
            }

            $rows[] = $row;
        }

        $rows[] = [''];

        // ── Résumé des alertes ─────────────────────────────────────────────────
        $rows[] = ['RÉSUMÉ DES ALERTES'];
        $rows[] = ['Total alertes', $this->rapport['resume_alertes']['total'] ?? 0];

        if (! empty($this->rapport['resume_alertes']['par_niveau'])) {
            foreach ($this->rapport['resume_alertes']['par_niveau'] as $niveau => $count) {
                $rows[] = [ucfirst($niveau), $count];
            }
        }

        $rows[] = [''];
        $rows[] = ['Généré le', now()->format('d/m/Y à H:i')];

        return $rows;
    }

    public function headings(): array
    {
        return [];
    }

    public function title(): string
    {
        $nomMois = $this->getNomMois($this->mois);

        return "Rapport_{$nomMois}_{$this->annee}";
    }

    /**
     * ✅ CORRECTION BUG-B05 : Signature correcte avec Worksheet
     */
    public function styles(Worksheet $sheet): array
    {
        // La mise en forme est déléguée à registerEvents() → AfterSheet
        // On retourne un tableau vide pour respecter l'interface
        return [];
    }

    public function columnWidths(): array
    {
        return [
            'A' => 25,
            'B' => 12,
            'C' => 14,
            'D' => 14,
            'E' => 14,
            'F' => 14,
            'G' => 16,
            'H' => 16,
            'I' => 16,
        ];
    }

    public function registerEvents(): array
    {
        return [
            AfterSheet::class => function (AfterSheet $event) {
                $sheet = $event->getSheet()->getDelegate();
                $highestRow = $sheet->getHighestRow();

                // ── Style du titre ──────────────────────────────────────────────
                $sheet->mergeCells('A1:I1');
                $sheet->getStyle('A1')->applyFromArray([
                    'font' => [
                        'bold' => true,
                        'size' => 18,
                        'color' => ['rgb' => '16A34A'],
                    ],
                    'alignment' => [
                        'horizontal' => Alignment::HORIZONTAL_CENTER,
                        'vertical' => Alignment::VERTICAL_CENTER,
                    ],
                ]);

                // ── Style des en-têtes de section ──────────────────────────────
                $sectionHeaders = ['A4', 'A9', 'A13', 'A'.($highestRow - 4)];
                foreach ($sectionHeaders as $cell) {
                    if ($sheet->getCell($cell)->getValue() !== null) {
                        $sheet->getStyle($cell)->applyFromArray([
                            'font' => [
                                'bold' => true,
                                'size' => 12,
                                'color' => ['rgb' => '16A34A'],
                            ],
                        ]);
                    }
                }

                // ── Style de l'en-tête du tableau ──────────────────────────────
                $headerRow = 14;
                $sheet->getStyle('A'.$headerRow.':I'.$headerRow)->applyFromArray([
                    'font' => [
                        'bold' => true,
                        'color' => ['rgb' => 'FFFFFF'],
                    ],
                    'fill' => [
                        'fillType' => Fill::FILL_SOLID,
                        'startColor' => ['rgb' => '16A34A'],
                    ],
                    'alignment' => [
                        'horizontal' => Alignment::HORIZONTAL_CENTER,
                        'vertical' => Alignment::VERTICAL_CENTER,
                    ],
                ]);

                // ── Bordures du tableau ─────────────────────────────────────────
                $lastRow = $highestRow - 5;
                $sheet->getStyle('A'.$headerRow.':I'.$lastRow)->applyFromArray([
                    'borders' => [
                        'allBorders' => [
                            'borderStyle' => Border::BORDER_THIN,
                            'color' => ['rgb' => 'CCCCCC'],
                        ],
                    ],
                ]);

                // ── Alignement des données ──────────────────────────────────────
                $sheet->getStyle('A'.($headerRow + 1).':I'.$lastRow)
                    ->getAlignment()
                    ->setHorizontal(Alignment::HORIZONTAL_CENTER);

                // ── Alternance des couleurs des lignes ─────────────────────────
                for ($row = $headerRow + 1; $row <= $lastRow; $row++) {
                    if ($row % 2 == 0) {
                        $sheet->getStyle('A'.$row.':I'.$row)->applyFromArray([
                            'fill' => [
                                'fillType' => Fill::FILL_SOLID,
                                'startColor' => ['rgb' => 'F5F9F5'],
                            ],
                        ]);
                    }
                }

                // ── Style du résumé des alertes ────────────────────────────────
                $alertRow = $lastRow + 2;
                $sheet->getStyle('A'.$alertRow.':B'.($alertRow + 5))->applyFromArray([
                    'font' => [
                        'size' => 11,
                    ],
                ]);

                // ── Style de la date de génération ──────────────────────────────
                $dateRow = $highestRow;
                $sheet->getStyle('A'.$dateRow)->applyFromArray([
                    'font' => [
                        'italic' => true,
                        'size' => 10,
                        'color' => ['rgb' => '888888'],
                    ],
                    'alignment' => [
                        'horizontal' => Alignment::HORIZONTAL_RIGHT,
                    ],
                ]);

                // Ajuster les hauteurs de ligne
                $sheet->getRowDimension(1)->setRowHeight(35);
                $sheet->getRowDimension(14)->setRowHeight(25);
            },
        ];
    }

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
