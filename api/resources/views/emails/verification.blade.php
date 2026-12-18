<!DOCTYPE html>
<html lang="fr">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Vérification Email — HealthMonitor</title>
    <style>
        * { margin: 0; padding: 0; box-sizing: border-box; }
        body {
            font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif;
            background-color: #F0FDF4;
            color: #111827;
            line-height: 1.6;
        }
        .wrapper {
            max-width: 600px;
            margin: 40px auto;
            padding: 20px;
        }
        .card {
            background: #ffffff;
            border-radius: 16px;
            overflow: hidden;
            box-shadow: 0 4px 24px rgba(22, 163, 74, 0.10);
            border: 1px solid #D1FAE5;
        }
        /* Header vert médical */
        .header {
            background: linear-gradient(135deg, #15803D 0%, #16A34A 60%, #22C55E 100%);
            padding: 40px 32px 36px;
            text-align: center;
        }
        .header-icon {
            width: 72px;
            height: 72px;
            background: rgba(255,255,255,0.2);
            border-radius: 20px;
            display: inline-flex;
            align-items: center;
            justify-content: center;
            margin-bottom: 16px;
            font-size: 36px;
        }
        .header h1 {
            color: #ffffff;
            font-size: 24px;
            font-weight: 700;
            letter-spacing: -0.3px;
        }
        .header p {
            color: rgba(255,255,255,0.85);
            font-size: 14px;
            margin-top: 6px;
        }
        /* Corps */
        .body {
            padding: 36px 32px;
        }
        .greeting {
            font-size: 18px;
            font-weight: 600;
            color: #111827;
            margin-bottom: 16px;
        }
        .text {
            font-size: 15px;
            color: #374151;
            margin-bottom: 12px;
        }
        /* Bouton CTA vert */
        .btn-wrapper {
            text-align: center;
            margin: 32px 0;
        }
        .btn {
            display: inline-block;
            background: linear-gradient(135deg, #15803D, #16A34A);
            color: #ffffff !important;
            text-decoration: none;
            padding: 16px 40px;
            border-radius: 12px;
            font-size: 16px;
            font-weight: 700;
            letter-spacing: 0.2px;
            box-shadow: 0 4px 14px rgba(22, 163, 74, 0.35);
        }
        /* Alerte info */
        .info-box {
            background: #F0FDF4;
            border: 1px solid #BBF7D0;
            border-left: 4px solid #16A34A;
            border-radius: 8px;
            padding: 14px 16px;
            margin: 20px 0;
            font-size: 14px;
            color: #166534;
        }
        /* Lien de secours */
        .fallback {
            margin-top: 24px;
            padding-top: 20px;
            border-top: 1px solid #E5E7EB;
            font-size: 13px;
            color: #6B7280;
        }
        .fallback a {
            color: #16A34A;
            word-break: break-all;
        }
        /* Footer */
        .footer {
            background: #F9FAFB;
            border-top: 1px solid #E5E7EB;
            padding: 20px 32px;
            text-align: center;
            font-size: 12px;
            color: #9CA3AF;
        }
        .footer strong {
            color: #16A34A;
        }
        .badge {
            display: inline-block;
            background: #DCFCE7;
            color: #166534;
            border-radius: 999px;
            padding: 2px 10px;
            font-size: 11px;
            font-weight: 600;
            margin-bottom: 8px;
        }
    </style>
</head>
<body>
    <div class="wrapper">
        <div class="card">
            <!-- Header -->
            <div class="header">
                <div class="header-icon">🏥</div>
                <h1>HealthMonitor</h1>
                <p>Système de Monitoring Médical Intelligent</p>
            </div>

            <!-- Corps -->
            <div class="body">
                <span class="badge">✉️ Vérification de compte</span>

                <p class="greeting">
                    Bonjour {{ $notifiable->prenom }} {{ $notifiable->nom }},
                </p>

                <p class="text">
                    Merci de vous être inscrit sur <strong>HealthMonitor</strong>. Votre compte a été créé avec succès.
                </p>

                <p class="text">
                    Pour activer votre compte et commencer à surveiller vos paramètres vitaux, veuillez vérifier votre adresse email en cliquant sur le bouton ci-dessous.
                </p>

                <div class="btn-wrapper">
                    <a href="{{ $verificationUrl }}" class="btn">
                        ✅ Vérifier mon email
                    </a>
                </div>

                <div class="info-box">
                    ⏱️ <strong>Ce lien expire dans 60 minutes.</strong>
                    Après vérification, votre compte sera immédiatement actif et vous pourrez vous connecter.
                </div>

                <p class="text" style="font-size: 13px; color: #6B7280;">
                    Si vous n'avez pas créé de compte sur HealthMonitor, ignorez simplement cet email. Aucune action n'est requise.
                </p>

                <div class="fallback">
                    <p>Si le bouton ne fonctionne pas, copiez ce lien dans votre navigateur :</p>
                    <a href="{{ $verificationUrl }}">{{ $verificationUrl }}</a>
                </div>
            </div>

            <!-- Footer -->
            <div class="footer">
                <p>Cet email a été envoyé automatiquement par <strong>HealthMonitor</strong>.</p>
                <p style="margin-top: 4px;">© {{ date('Y') }} HealthMonitor — Tous droits réservés</p>
                <p style="margin-top: 8px; color: #D1FAE5; font-size: 10px;">
                    💚 Votre santé, surveillée & sécurisée
                </p>
            </div>
        </div>
    </div>
</body>
</html>