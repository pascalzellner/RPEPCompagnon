package fr.ifremmont.repepcompagnon

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Récepteur de redémarrage de l'appareil (exigence T-32 du CDC-T).
 *
 * Pourquoi : en cas de redémarrage involontaire (batterie vide, froid),
 * l'application doit pouvoir journaliser la coupure (EVENEMENT_COUPURE) et
 * proposer « Reprendre la journée » au prochain lancement.
 *
 * Android ne permet pas de lancer l'UI depuis un receiver en arrière-plan :
 * on se contente donc de poser un drapeau dans des SharedPreferences.
 * Le code Dart interroge ce drapeau au démarrage via le MethodChannel
 * (méthode "bootDetecte" dans MainActivity), puis l'efface.
 */
class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == Intent.ACTION_BOOT_COMPLETED) {
            context
                .getSharedPreferences("repep_boot", Context.MODE_PRIVATE)
                .edit()
                .putBoolean("boot_detecte", true)
                .apply()
        }
    }
}
