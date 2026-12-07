package io.github.suw12k.cerbere

import android.os.Bundle
import android.view.WindowManager
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Activité principale de Cerbère.
 *
 * - FlutterFragmentActivity est obligatoire pour l'empreinte digitale (local_auth).
 * - FLAG_SECURE empêche les captures d'écran, l'enregistrement de l'écran et
 *   l'aperçu de l'app dans le sélecteur d'applications.
 *   Il est activé par défaut et peut être coupé depuis les paramètres de l'app
 *   (pratique pour filmer une démo).
 */
class MainActivity : FlutterFragmentActivity() {

    private val channelName = "cerbere/securite"

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.setFlags(
            WindowManager.LayoutParams.FLAG_SECURE,
            WindowManager.LayoutParams.FLAG_SECURE
        )
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "setEcranProtege" -> {
                        val actif = call.argument<Boolean>("actif") ?: true
                        runOnUiThread {
                            if (actif) {
                                window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
                            } else {
                                window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                            }
                        }
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
