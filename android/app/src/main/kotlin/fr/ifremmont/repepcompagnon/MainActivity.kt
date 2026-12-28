package fr.ifremmont.repepcompagnon

import android.content.Context
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Activité principale Flutter + pont de plateforme (MethodChannel) vers les
 * services Android natifs.
 *
 * Canal : "fr.ifremmont.repep/service"
 * Methods :
 *  - demarrerService(titre, texte) : démarre le service en avant-plan (T-19)
 *  - majNotification(titre, texte) : met à jour la notification permanente
 *  - arreterService()               : arrête le service (fin de journée)
 *  - bootDetecte()                  : renvoie true si l'appareil a redémarré
 *                                    depuis le dernier lancement (T-32), puis
 *                                    efface le drapeau.
 *
 * Les commentaires fonctionnels détaillés côté Dart se trouvent dans
 * lib/services/service_android.dart.
 */
class MainActivity : FlutterActivity() {

    private val CHANNEL = "fr.ifremmont.repep/service"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "demarrerService" -> {
                        val titre = call.argument<String>("titre") ?: "REPEP Compagnon"
                        val texte = call.argument<String>("texte") ?: "Enregistrement en cours"
                        RepepForegroundService.demarrer(this, titre, texte)
                        result.success(null)
                    }
                    "majNotification" -> {
                        val titre = call.argument<String>("titre") ?: "REPEP Compagnon"
                        val texte = call.argument<String>("texte") ?: ""
                        RepepForegroundService.mettreAJour(this, titre, texte)
                        result.success(null)
                    }
                    "arreterService" -> {
                        RepepForegroundService.arreter(this)
                        result.success(null)
                    }
                    "bootDetecte" -> {
                        val prefs = getSharedPreferences("repep_boot", Context.MODE_PRIVATE)
                        val detecte = prefs.getBoolean("boot_detecte", false)
                        prefs.edit().remove("boot_detecte").apply()
                        result.success(detecte)
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
