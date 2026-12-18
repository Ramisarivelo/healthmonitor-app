<?php

// api/app/Http/Controllers/Api/MessageController.php

namespace App\Http\Controllers\Api;

use App\Enums\CanalNotification;
use App\Enums\RoleUtilisateur;
use App\Http\Controllers\Controller;
use App\Models\Conversation;
use App\Models\Message;
use App\Models\Utilisateur;
use App\Services\NotificationService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Log;

/**
 * ============================================================
 * MessageController — Module Messagerie
 * ============================================================
 *
 * Gestion des messages entre patients et médecins.
 *
 * Routes (préfixe /api/messages) :
 *   GET    /messages/conversations           → conversations()
 *   GET    /messages/conversations/{id}      → messages()
 *   POST   /messages                         → send()
 *   PATCH  /messages/conversations/{id}/lire → markAsRead()
 *   GET    /messages/non-lus                 → countUnread()
 * ============================================================
 */
class MessageController extends Controller
{
    public function __construct(
        private readonly NotificationService $notificationService
    ) {}

    // ─────────────────────────────────────────────────────────────────────────
    // GET /api/messages/conversations
    // ─────────────────────────────────────────────────────────────────────────

    /**
     * Retourne toutes les conversations de l'utilisateur connecté.
     */
    public function conversations(Request $request): JsonResponse
    {
        $user = $request->user();

        $conversations = Conversation::pourUtilisateur($user->id)
            ->with([
                'patient:id,nom,prenom,email,telephone,photo_profil',
                'medecin:id,nom,prenom,email,telephone,photo_profil',
            ])
            ->orderBy('dernier_message_at', 'desc')
            ->get();

        $result = $conversations->map(function ($conv) use ($user) {
            // Déterminer l'autre participant
            $estPatient = $conv->patient_id === $user->id;
            $autre = $estPatient ? $conv->medecin : $conv->patient;

            // Compter les non-lus pour l'utilisateur connecté
            $nbNonLus = $conv->compterNonLus($user->id);

            return [
                'id' => $conv->id,
                'patient_id' => $conv->patient_id,
                'patient_nom' => $conv->patient->nom,
                'patient_prenom' => $conv->patient->prenom,
                'medecin_id' => $conv->medecin_id,
                'medecin_nom' => $conv->medecin?->nom,
                'medecin_prenom' => $conv->medecin?->prenom,
                'dernier_message' => $conv->dernier_message ?? 'Aucun message',
                'dernier_message_at' => $conv->dernier_message_at?->toIso8601String(),
                'nb_non_lus' => $nbNonLus,
            ];
        });

        return response()->json([
            'succes' => true,
            'donnees' => $result,
        ]);
    }

    // ─────────────────────────────────────────────────────────────────────────
    // GET /api/messages/conversations/{conversationId}
    // ─────────────────────────────────────────────────────────────────────────

    /**
     * Retourne les messages d'une conversation.
     */
    public function messages(Request $request, string $conversationId): JsonResponse
    {
        $user = $request->user();

        $conversation = Conversation::pourUtilisateur($user->id)
            ->with(['patient', 'medecin'])
            ->find($conversationId);

        if (! $conversation) {
            return response()->json([
                'succes' => false,
                'message' => 'Conversation introuvable.',
            ], 404);
        }

        $messages = Message::pourConversation($conversationId)
            ->orderBy('created_at', 'asc')
            ->get()
            ->map(fn ($msg) => [
                'id' => $msg->id,
                'conversation_id' => $msg->conversation_id,
                'expediteur_id' => $msg->expediteur_id,
                'destinataire_id' => $msg->destinataire_id,
                'contenu' => $msg->contenu,
                'est_lu' => $msg->est_lu,
                'lu_a' => $msg->lu_a?->toIso8601String(),
                'created_at' => $msg->created_at->toIso8601String(),
            ]);

        // Marquer automatiquement les messages comme lus si l'utilisateur est le destinataire
        // Note: Le frontend appellera explicitement markAsRead()

        return response()->json([
            'succes' => true,
            'donnees' => $messages,
        ]);
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST /api/messages
    // ─────────────────────────────────────────────────────────────────────────

    /**
     * Envoie un nouveau message.
     *
     * Body attendu :
     *   - conversation_id (ou patient_id + medecin_id pour créer)
     *   - destinataire_id
     *   - contenu
     */
    public function send(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'conversation_id' => ['nullable', 'uuid', 'exists:conversations,id'],
            'patient_id' => ['nullable', 'uuid', 'exists:utilisateurs,id'],
            'medecin_id' => ['nullable', 'uuid', 'exists:utilisateurs,id'],
            'destinataire_id' => ['required', 'uuid', 'exists:utilisateurs,id'],
            'contenu' => ['required', 'string', 'min:1', 'max:5000'],
        ]);

        $user = $request->user();

        // ── Déterminer la conversation ──────────────────────────────────────

        $conversation = null;

        if (! empty($validated['conversation_id'])) {
            // Utiliser la conversation existante
            $conversation = Conversation::pourUtilisateur($user->id)
                ->find($validated['conversation_id']);

            if (! $conversation) {
                return response()->json([
                    'succes' => false,
                    'message' => 'Conversation introuvable ou accès non autorisé.',
                ], 404);
            }
        } else {
            // Créer une nouvelle conversation
            $patientId = $validated['patient_id'] ?? null;
            $medecinId = $validated['medecin_id'] ?? null;

            // Si l'utilisateur est un patient, le patient_id est son ID
            if ($user->aLaRole(RoleUtilisateur::PATIENT)) {
                $patientId = $user->id;
            }
            // Si l'utilisateur est un médecin, le medecin_id est son ID
            elseif ($user->aLaRole(RoleUtilisateur::MEDECIN)) {
                $medecinId = $user->id;
            }

            if (! $patientId || ! $medecinId) {
                return response()->json([
                    'succes' => false,
                    'message' => 'Patient et médecin requis pour créer une conversation.',
                ], 422);
            }

            // Vérifier si une conversation existe déjà entre les deux
            $conversation = Conversation::where('patient_id', $patientId)
                ->where('medecin_id', $medecinId)
                ->first();

            if (! $conversation) {
                $conversation = Conversation::create([
                    'patient_id' => $patientId,
                    'medecin_id' => $medecinId,
                ]);
            }
        }

        // ── Création du message ─────────────────────────────────────────────

        $message = Message::create([
            'expediteur_id' => $user->id,
            'destinataire_id' => $validated['destinataire_id'],
            'conversation_id' => $conversation->id,
            'contenu' => $validated['contenu'],
            'est_lu' => false,
        ]);

        // Mettre à jour le dernier message de la conversation
        $conversation->mettreAJourDernierMessage($message);

        // ── Envoyer une notification push au destinataire ──────────────────

        $this->notifierDestinataire($message, $conversation);

        return response()->json([
            'succes' => true,
            'message' => 'Message envoyé avec succès.',
            'donnees' => [
                'id' => $message->id,
                'conversation_id' => $message->conversation_id,
                'expediteur_id' => $message->expediteur_id,
                'destinataire_id' => $message->destinataire_id,
                'contenu' => $message->contenu,
                'est_lu' => $message->est_lu,
                'lu_a' => $message->lu_a?->toIso8601String(),
                'created_at' => $message->created_at->toIso8601String(),
            ],
        ], 201);
    }

    // ─────────────────────────────────────────────────────────────────────────
    // PATCH /api/messages/conversations/{conversationId}/lire
    // ─────────────────────────────────────────────────────────────────────────

    /**
     * Marque tous les messages d'une conversation comme lus.
     */
    public function markAsRead(Request $request, string $conversationId): JsonResponse
    {
        $user = $request->user();

        $conversation = Conversation::pourUtilisateur($user->id)
            ->find($conversationId);

        if (! $conversation) {
            return response()->json([
                'succes' => false,
                'message' => 'Conversation introuvable.',
            ], 404);
        }

        $updated = $conversation->marquerCommeLu($user->id);

        return response()->json([
            'succes' => true,
            'message' => "$updated message(s) marqué(s) comme lu(s).",
        ]);
    }

    // ─────────────────────────────────────────────────────────────────────────
    // GET /api/messages/non-lus
    // ─────────────────────────────────────────────────────────────────────────

    /**
     * Compte le nombre total de messages non lus pour l'utilisateur.
     */
    public function countUnread(Request $request): JsonResponse
    {
        $user = $request->user();

        $total = Message::where('destinataire_id', $user->id)
            ->where('est_lu', false)
            ->count();

        return response()->json([
            'succes' => true,
            'donnees' => ['total' => $total],
        ]);
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Méthodes privées
    // ─────────────────────────────────────────────────────────────────────────

    /**
     * Notifie le destinataire d'un nouveau message.
     */
    private function notifierDestinataire(Message $message, Conversation $conversation): void
    {
        try {
            $destinataire = $message->destinataire;
            $expediteur = $message->expediteur;

            if (! $destinataire || ! $expediteur) {
                return;
            }

            $titre = '📩 Nouveau message de '.$expediteur->nom_complet;
            $corps = $message->contenu;

            // ── 1. Notification in-app ──────────────────────────────────────
            $this->notificationService->enregistrerHistorique(
                $destinataire->id,
                $titre,
                $corps,
                CanalNotification::IN_APP,
                null,
                true
            );

            // ── 2. Push notification FCM ─────────────────────────────────────
            if ($destinataire->fcm_token) {
                $this->notificationService->envoyerPushFcm(
                    $destinataire->fcm_token,
                    $titre,
                    $corps,
                    [
                        'type' => 'nouveau_message',
                        'conversation_id' => $conversation->id,
                        'message_id' => $message->id,
                        'expediteur_id' => $expediteur->id,
                    ]
                );
            }

        } catch (\Throwable $e) {
            Log::error('[MessageController] '.__FUNCTION__, ['exception' => $e::class]);
        }
    }
}
