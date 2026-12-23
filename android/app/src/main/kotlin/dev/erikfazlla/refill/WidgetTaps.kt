package dev.erikfazlla.refill

import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.util.Log
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * Widget button taps. A tap is saved to disk first and only removed once Dart has logged it, so a
 * killed process delays a tap but never loses it. Whatever runs next (another tap, the periodic
 * widget update or opening the app) logs what is left. Dart ignores a tap it already logged.
 */
object WidgetTaps {
  const val ACTION = "dev.erikfazlla.refill.WIDGET_TAP"
  private const val TAG = "RefillWidget"
  private const val KEY = "pending"
  private const val CHANNEL = "refill/widget_taps"
  /** Broadcasts from a tap must finish within 10 s. */
  private const val BROADCAST_MS = 9_000L
  private const val ENGINE_MS = 30_000L

  private val main = Handler(Looper.getMainLooper())
  private var engine: FlutterEngine? = null
  private val waiting = mutableListOf<BroadcastReceiver.PendingResult>()

  private fun prefs(context: Context) = context.getSharedPreferences("widget_taps", Context.MODE_PRIVATE)

  fun intent(context: Context, action: String): PendingIntent =
      PendingIntent.getBroadcast(
          context, 0,
          Intent(context, WidgetTapReceiver::class.java).setAction(ACTION).setData(Uri.parse("refill://$action")),
          PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)

  /** Each entry is "id|action"; the id is the tap time in ms, made unique. */
  @Synchronized
  fun pending(context: Context): List<String> =
      prefs(context).getString(KEY, "")!!.split('\n').filter { it.isNotEmpty() }

  @Synchronized
  fun add(context: Context, action: String) {
    val taps = pending(context)
    val last = taps.lastOrNull()?.substringBefore('|')?.toLongOrNull() ?: 0L
    val id = maxOf(System.currentTimeMillis(), last + 1)
    prefs(context).edit().putString(KEY, (taps + "$id|$action").joinToString("\n")).commit()
  }

  @Synchronized
  private fun remove(context: Context, done: List<String>) {
    prefs(context).edit().putString(KEY, (pending(context) - done.toSet()).joinToString("\n")).commit()
  }

  /** Lets the Dart side of [messenger] read the queue; used by the app and by [log]. */
  fun attach(context: Context, messenger: BinaryMessenger, onFinished: (logged: Boolean) -> Unit = {}) {
    val app = context.applicationContext
    MethodChannel(messenger, CHANNEL).setMethodCallHandler { call, result ->
      when (call.method) {
        "pending" -> result.success(pending(app))
        "done" -> {
          remove(app, call.arguments<List<String>>() ?: emptyList())
          RefillWidgetProvider.render(app)
          result.success(null)
        }
        "finished" -> {
          result.success(null)
          onFinished(call.arguments == true)
        }
        else -> result.notImplemented()
      }
    }
  }

  /** Logs the queue in a Flutter engine without UI, keeping the process alive through [broadcast]. */
  fun log(context: Context, broadcast: BroadcastReceiver.PendingResult) {
    waiting.add(broadcast)
    main.postDelayed({ if (waiting.remove(broadcast)) broadcast.finish() }, BROADCAST_MS)
    if (engine == null) start(context.applicationContext)
  }

  private fun start(app: Context) {
    try {
      val loader = FlutterInjector.instance().flutterLoader()
      loader.startInitialization(app)
      loader.ensureInitializationComplete(app, null)
      val started = FlutterEngine(app)
      engine = started
      attach(app, started.dartExecutor.binaryMessenger) { logged ->
        // Not from inside the engine's own call. After a failure, wait for the next tap.
        main.post { stop(app, started, mayRestart = logged) }
      }
      started.dartExecutor.executeDartEntrypoint(
          DartExecutor.DartEntrypoint(
              loader.findAppBundlePath(), "package:refill/widget/widget_taps.dart", "widgetTapsMain"))
      main.postDelayed({ stop(app, started, mayRestart = false) }, ENGINE_MS)
    } catch (e: Throwable) {
      Log.e(TAG, "Could not log widget taps now; they stay queued", e)
      engine?.destroy()
      engine = null
      release()
    }
  }

  private fun stop(app: Context, started: FlutterEngine, mayRestart: Boolean) {
    if (engine !== started) return
    started.destroy()
    engine = null
    // A tap that landed after Dart's last look still has its broadcast waiting.
    if (mayRestart && waiting.isNotEmpty() && pending(app).isNotEmpty()) start(app) else release()
  }

  private fun release() {
    waiting.forEach { it.finish() }
    waiting.clear()
  }
}

class WidgetTapReceiver : BroadcastReceiver() {
  override fun onReceive(context: Context, intent: Intent) {
    val action = intent.data?.host ?: return
    WidgetTaps.add(context, action)
    RefillWidgetProvider.render(context)
    WidgetTaps.log(context, goAsync())
  }
}
