package app.aimstair.reminder_app.platform

import android.app.Activity
import com.google.android.play.core.appupdate.AppUpdateInfo
import com.google.android.play.core.appupdate.AppUpdateManagerFactory
import com.google.android.play.core.appupdate.AppUpdateOptions
import com.google.android.play.core.install.InstallStateUpdatedListener
import com.google.android.play.core.install.model.AppUpdateType
import com.google.android.play.core.install.model.InstallStatus
import com.google.android.play.core.install.model.UpdateAvailability
import kotlin.coroutines.resume
import kotlinx.coroutines.suspendCancellableCoroutine

/**
 * UPD-1–3: Play In-App Updates, flexible style only. Works only for copies installed from Play;
 * anything else (sideloaded, no Play, offline) reads as "none".
 */
class AppUpdater(private val activity: Activity, onDownloaded: () -> Unit) {
    private val manager = AppUpdateManagerFactory.create(activity)
    private val listener = InstallStateUpdatedListener { state ->
        if (state.installStatus() == InstallStatus.DOWNLOADED) onDownloaded()
    }

    init {
        manager.registerListener(listener)
    }

    fun dispose() = manager.unregisterListener(listener)

    private suspend fun info(): AppUpdateInfo? = suspendCancellableCoroutine { cont ->
        manager.appUpdateInfo
            .addOnSuccessListener { cont.resume(it) }
            .addOnFailureListener { cont.resume(null) }
    }

    suspend fun check(): String {
        val i = info() ?: return "none"
        return when {
            i.installStatus() == InstallStatus.DOWNLOADED -> "downloaded"
            i.updateAvailability() == UpdateAvailability.UPDATE_AVAILABLE &&
                i.isUpdateTypeAllowed(AppUpdateType.FLEXIBLE) -> "available:${i.availableVersionCode()}"
            else -> "none"
        }
    }

    suspend fun start(): Boolean {
        val i = info() ?: return false
        if (i.updateAvailability() != UpdateAvailability.UPDATE_AVAILABLE ||
            !i.isUpdateTypeAllowed(AppUpdateType.FLEXIBLE)
        ) return false
        return runCatching {
            @Suppress("DEPRECATION")
            manager.startUpdateFlowForResult(
                i, activity, AppUpdateOptions.defaultOptions(AppUpdateType.FLEXIBLE), REQ_UPDATE,
            )
        }.getOrDefault(false)
    }

    fun complete() {
        manager.completeUpdate()
    }

    companion object {
        const val REQ_UPDATE = 4711
    }
}
