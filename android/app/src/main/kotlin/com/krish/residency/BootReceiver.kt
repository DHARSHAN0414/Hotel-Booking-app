package com.krish.residency

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugins.GeneratedPluginRegistrant

class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        if (intent?.action != Intent.ACTION_BOOT_COMPLETED) return

        try {
            val loader = FlutterInjector.instance().flutterLoader()
            loader.startInitialization(context)
            loader.ensureInitializationComplete(context, null)

            val engine = FlutterEngine(context)
            GeneratedPluginRegistrant.registerWith(engine)

            val appBundlePath = loader.findAppBundlePath()
            val entrypoint = DartExecutor.DartEntrypoint(appBundlePath, "rescheduleNotificationsOnBoot")
            engine.dartExecutor.executeDartEntrypoint(entrypoint)
        } catch (e: Exception) {
            // Swallow exceptions to avoid receiver crash; logging is optional
        }
    }
}


