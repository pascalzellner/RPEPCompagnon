package fr.ifremmont.repepcompagnon

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder

/**
 * Service en avant-plan REPEP (exigence T-19 du CDC-T).
 *
 * Pourqui : l'acquisition BLE (R-R continu, ECG fenêtré) doit continuer
 * écran éteint, en Doze et pendant que l'utilisateur consulte un autre écran
 * (T-28). Un service en avant-plan de type "connectedDevice" maintient le
 * processus en vie et affiche une notification permanente qui rappelle
 * l'état de la session (phase courante, état H10, batterie — enrichie en M1).
 *
 * Le service ne fait PAS l'acquisition lui-même : les flux Polar arrivent
 * dans le code Dart via les platform channels des plugins. Le service garantit
 * uniquement que le processus Android (et donc la VM Dart) reste actif.
 *
 * Commandes pilotées depuis Dart via le MethodChannel "fr.ifremmont.repep/service"
 * (voir MainActivity) : demarrerService, majNotification, arreterService.
 */
class RepepForegroundService : Service() {

    companion object {
        const val CHANNEL_ID = "repep_session"
        const val NOTIF_ID = 1001

        /** Démarre le service en avant-plan avec une notification initiale. */
        fun demarrer(context: Context, titre: String, texte: String) {
            val intent = Intent(context, RepepForegroundService::class.java)
            intent.putExtra("titre", titre)
            intent.putExtra("texte", texte)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        }

        /** Met à jour le texte de la notification permanente (état de session). */
        fun mettreAJour(context: Context, titre: String, texte: String) {
            val intent = Intent(context, RepepForegroundService::class.java)
            intent.action = "MAJ_NOTIFICATION"
            intent.putExtra("titre", titre)
            intent.putExtra("texte", texte)
            context.startService(intent)
        }

        /** Arrête le service (uniquement à FIN_PARTICIPATION ou sur demande explicite). */
        fun arreter(context: Context) {
            context.stopService(Intent(context, RepepForegroundService::class.java))
        }

        /**
         * Construit la notification permanente.
         * IMPORTANCE_LOW : la notification ne doit pas déranger le volontaire,
         * elle reste néanmoins visible dans le tiroir (point d'entrée de l'app).
         * L'icône est une icône système en M0 ; l'icône IFREMMONT sera intégrée en M1.
         */
        fun creerNotification(context: Context, titre: String, texte: String): Notification {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val channel = NotificationChannel(
                    CHANNEL_ID,
                    "Session REPEP",
                    NotificationManager.IMPORTANCE_LOW
                )
                val manager = context.getSystemService(NotificationManager::class.java)
                manager.createNotificationChannel(channel)
            }
            val pendingIntent = PendingIntent.getActivity(
                context,
                0,
                Intent(context, MainActivity::class.java),
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
            )
            val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                Notification.Builder(context, CHANNEL_ID)
            } else {
                Notification.Builder(context)
            }
            return builder
                .setContentTitle(titre)
                .setContentText(texte)
                .setSmallIcon(android.R.drawable.stat_sys_download)
                .setOngoing(true)
                .setContentIntent(pendingIntent)
                .build()
        }
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val titre = intent?.getStringExtra("titre") ?: "REPEP Compagnon"
        val texte = intent?.getStringExtra("texte") ?: "Enregistrement en cours"
        val notification = creerNotification(this, titre, texte)

        // À partir d'Android 14 (API 34), le type connectedDevice doit être
        // passé explicitement à startForeground, sinon le système lève une exception.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startForeground(NOTIF_ID, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_CONNECTED_DEVICE)
        } else {
            startForeground(NOTIF_ID, notification)
        }
        // START_STICKY : si le système tue le processus pour récuperer de la
        // mémoire, le service est recréé dès que possible (reprise T-32 côté Dart).
        return START_STICKY
    }

    override fun onBind(intent: Intent?): IBinder? = null
}
