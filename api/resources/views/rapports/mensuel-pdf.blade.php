<!DOCTYPE html>
<html lang="fr">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Rapport médical - {{ $patient->nom_complet ?? 'Patient' }}</title>
    <style>
        /* ── Reset et styles de base ─────────────────────────────────────────── */
        * {
            margin: 0;
            padding: 0;
            box-sizing: border-box;
        }

        body {
            font-family: 'Helvetica', 'Arial', sans-serif;
            font-size: 12px;
            line-height: 1.5;
            color: #1F2937;
            background: #ffffff;
            padding: 20px;
        }

        /* ── En-tête ───────────────────────────────────────────────────────────── */
        .header {
            text-align: center;
            padding: 20px 0 30px 0;
            border-bottom: 3px solid #16A34A;
            margin-bottom: 20px;
        }

        .header .logo {
            font-size: 24px;
            font-weight: bold;
            color: #16A34A;
            letter-spacing: 1px;
        }

        .header .subtitle {
            font-size: 14px;
            color: #6B7280;
            margin-top: 4px;
        }

        .header .period {
            font-size: 13px;
            color: #4B5563;
            margin-top: 8px;
        }

        /* ── Informations patient ────────────────────────────────────────────── */
        .section {
            margin-bottom: 20px;
        }

        .section-title {
            font-size: 14px;
            font-weight: bold;
            color: #16A34A;
            border-bottom: 2px solid #DCFCE7;
            padding-bottom: 6px;
            margin-bottom: 12px;
        }

        .info-grid {
            display: table;
            width: 100%;
            border-collapse: collapse;
        }

        .info-row {
            display: table-row;
        }

        .info-label {
            display: table-cell;
            font-weight: 600;
            color: #4B5563;
            padding: 4px 8px 4px 0;
            width: 120px;
        }

        .info-value {
            display: table-cell;
            color: #1F2937;
            padding: 4px 0;
        }

        /* ── Tableau des statistiques ────────────────────────────────────────── */
        .stats-table {
            width: 100%;
            border-collapse: collapse;
            margin-top: 10px;
            font-size: 11px;
        }

        .stats-table th {
            background-color: #16A34A;
            color: #ffffff;
            font-weight: bold;
            padding: 8px 6px;
            text-align: center;
            border: 1px solid #15803D;
        }

        .stats-table td {
            padding: 6px;
            text-align: center;
            border: 1px solid #E5E7EB;
        }

        .stats-table tr:nth-child(even) {
            background-color: #F9FAFB;
        }

        .stats-table tr:hover {
            background-color: #F0FDF4;
        }

        .stats-table .no-data {
            color: #9CA3AF;
            font-style: italic;
        }

        /* ── Alertes ───────────────────────────────────────────────────────────── */
        .alertes-list {
            margin-top: 8px;
        }

        .alerte-item {
            padding: 6px 10px;
            margin-bottom: 4px;
            border-radius: 4px;
            font-size: 11px;
            border-left: 4px solid #16A34A;
        }

        .alerte-item.urgence {
            border-left-color: #DC2626;
            background-color: #FEF2F2;
        }

        .alerte-item.avertissement {
            border-left-color: #F59E0B;
            background-color: #FFFBEB;
        }

        .alerte-item .alerte-date {
            color: #6B7280;
            font-size: 10px;
        }

        /* ── Pied de page ─────────────────────────────────────────────────────── */
        .footer {
            margin-top: 30px;
            padding-top: 15px;
            border-top: 1px solid #E5E7EB;
            text-align: center;
            font-size: 10px;
            color: #9CA3AF;
        }

        /* ── Utilitaires ──────────────────────────────────────────────────────── */
        .text-muted {
            color: #6B7280;
        }

        .text-center {
            text-align: center;
        }

        .mt-10 {
            margin-top: 10px;
        }

        .mt-20 {
            margin-top: 20px;
        }

        .mb-10 {
            margin-bottom: 10px;
        }

        .badge {
            display: inline-block;
            padding: 2px 8px;
            border-radius: 12px;
            font-size: 9px;
            font-weight: 600;
        }

        .badge-success {
            background-color: #DCFCE7;
            color: #16A34A;
        }

        .badge-danger {
            background-color: #FEE2E2;
            color: #DC2626;
        }

        .badge-warning {
            background-color: #FEF3C7;
            color: #D97706;
        }

        /* ── Impression ───────────────────────────────────────────────────────── */
        @media print {
            body {
                padding: 10px;
                font-size: 10px;
            }

            .stats-table {
                font-size: 9px;
            }

            .stats-table th,
            .stats-table td {
                padding: 4px;
            }

            .header {
                padding: 10px 0 15px 0;
            }

            .section {
                page-break-inside: avoid;
            }
        }
    </style>
</head>
<body>

    <!-- ─────────────────────────────────────────────────────────────────────── -->
    <!-- EN-TÊTE -->
    <!-- ─────────────────────────────────────────────────────────────────────── -->
    <div class="header">
        <div class="logo">🏥 HealthMonitor</div>
        <div class="subtitle">Rapport médical mensuel</div>
        <div class="period">
            {{ $nomMois ?? '' }} {{ $annee }}
            @if(isset($rapport['periode']))
                · Du {{ $rapport['periode']['debut'] ?? '' }} au {{ $rapport['periode']['fin'] ?? '' }}
            @endif
        </div>
    </div>

    <!-- ─────────────────────────────────────────────────────────────────────── -->
    <!-- INFORMATIONS PATIENT -->
    <!-- ─────────────────────────────────────────────────────────────────────── -->
    <div class="section">
        <div class="section-title">👤 Informations patient</div>
        <div class="info-grid">
            <div class="info-row">
                <div class="info-label">Nom complet</div>
                <div class="info-value">{{ $patient->nom_complet ?? 'Non renseigné' }}</div>
            </div>
            <div class="info-row">
                <div class="info-label">Email</div>
                <div class="info-value">{{ $patient->email ?? 'Non renseigné' }}</div>
            </div>
            @if(isset($patient->telephone))
            <div class="info-row">
                <div class="info-label">Téléphone</div>
                <div class="info-value">{{ $patient->telephone }}</div>
            </div>
            @endif
            <div class="info-row">
                <div class="info-label">Date du rapport</div>
                <div class="info-value">{{ now()->format('d/m/Y à H:i') }}</div>
            </div>
        </div>
    </div>

    <!-- ─────────────────────────────────────────────────────────────────────── -->
    <!-- STATISTIQUES PAR PARAMÈTRE -->
    <!-- ─────────────────────────────────────────────────────────────────────── -->
    <div class="section">
        <div class="section-title">📊 Statistiques par paramètre</div>

        <table class="stats-table">
            <thead>
                <tr>
                    <th>Paramètre</th>
                    <th>Unité</th>
                    <th>Nb mesures</th>
                    <th>Min</th>
                    <th>Max</th>
                    <th>Moyenne</th>
                </tr>
            </thead>
            <tbody>
                @forelse($rapport['statistiques'] as $stats)
                    @if($stats['nb_mesures'] > 0)
                        <tr>
                            <td>{{ $stats['libelle'] ?? $stats['type'] }}</td>
                            <td>{{ $stats['unite'] ?? '' }}</td>
                            <td>{{ $stats['nb_mesures'] }}</td>
                            <td>{{ $stats['min'] !== null ? number_format($stats['min'], 2, ',', ' ') : '-' }}</td>
                            <td>{{ $stats['max'] !== null ? number_format($stats['max'], 2, ',', ' ') : '-' }}</td>
                            <td>
                                <strong>{{ $stats['moyenne'] !== null ? number_format($stats['moyenne'], 2, ',', ' ') : '-' }}</strong>
                            </td>
                        </tr>
                        @if(isset($stats['min_secondaire']))
                            <tr style="background-color: #F5F9F5;">
                                <td style="font-style: italic; color: #6B7280;">
                                    ↳ {{ $stats['libelle'] ?? $stats['type'] }} (diast.)
                                </td>
                                <td>{{ $stats['unite'] ?? '' }}</td>
                                <td>{{ $stats['nb_mesures'] }}</td>
                                <td>{{ $stats['min_secondaire'] !== null ? number_format($stats['min_secondaire'], 2, ',', ' ') : '-' }}</td>
                                <td>{{ $stats['max_secondaire'] !== null ? number_format($stats['max_secondaire'], 2, ',', ' ') : '-' }}</td>
                                <td>
                                    <strong>{{ $stats['moyenne_secondaire'] !== null ? number_format($stats['moyenne_secondaire'], 2, ',', ' ') : '-' }}</strong>
                                </td>
                            </tr>
                        @endif
                    @else
                        <tr>
                            <td>{{ $stats['libelle'] ?? $stats['type'] }}</td>
                            <td>{{ $stats['unite'] ?? '' }}</td>
                            <td colspan="4" class="no-data">Aucune mesure enregistrée</td>
                        </tr>
                    @endif
                @empty
                    <tr>
                        <td colspan="6" class="text-center text-muted">Aucune donnée disponible</td>
                    </tr>
                @endforelse
            </tbody>
        </table>
    </div>

    <!-- ─────────────────────────────────────────────────────────────────────── -->
    <!-- RÉSUMÉ DES ALERTES -->
    <!-- ─────────────────────────────────────────────────────────────────────── -->
    <div class="section">
        <div class="section-title">🚨 Résumé des alertes</div>

        <table class="stats-table" style="width: 60%;">
            <thead>
                <tr>
                    <th>Niveau</th>
                    <th>Nombre</th>
                </tr>
            </thead>
            <tbody>
                <tr>
                    <td><span class="badge badge-danger">Urgence</span></td>
                    <td>{{ $rapport['resume_alertes']['par_niveau']['urgence'] ?? 0 }}</td>
                </tr>
                <tr>
                    <td><span class="badge badge-warning">Avertissement</span></td>
                    <td>{{ $rapport['resume_alertes']['par_niveau']['avertissement'] ?? 0 }}</td>
                </tr>
                <tr>
                    <td><span class="badge badge-success">Normal</span></td>
                    <td>{{ $rapport['resume_alertes']['par_niveau']['normal'] ?? 0 }}</td>
                </tr>
                <tr style="font-weight: bold; background-color: #F0FDF4;">
                    <td>Total</td>
                    <td>{{ $rapport['resume_alertes']['total'] ?? 0 }}</td>
                </tr>
            </tbody>
        </table>

        @if(($rapport['resume_alertes']['total'] ?? 0) > 0)
            <div style="margin-top: 10px; font-size: 11px; color: #6B7280;">
                <strong>Note :</strong> Les alertes sont générées automatiquement lorsque les paramètres vitaux
                sortent des plages normales définies par le médecin traitant.
            </div>
        @endif
    </div>

    <!-- ─────────────────────────────────────────────────────────────────────── -->
    <!-- PIED DE PAGE -->
    <!-- ─────────────────────────────────────────────────────────────────────── -->
    <div class="footer">
        <p>
            Rapport généré le {{ now()->format('d/m/Y à H:i') }} —
            HealthMonitor &bull; Suivi médical intelligent
        </p>
        <p style="margin-top: 4px;">
            Ce document est confidentiel et destiné uniquement à l'usage médical.
            Toute reproduction ou diffusion est interdite sans autorisation.
        </p>
    </div>

</body>
</html>