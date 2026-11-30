package br.com.desafio.extrato_financeiro

import android.app.KeyguardManager
import android.content.Context
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "br.com.desafio.extrato/device_security",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                // PIN, padrão, senha ou biometria configurados no aparelho.
                "isDeviceSecure" -> {
                    val keyguard = getSystemService(Context.KEYGUARD_SERVICE) as KeyguardManager
                    result.success(keyguard.isDeviceSecure)
                }
                else -> result.notImplemented()
            }
        }
    }
}
