package app.prayertimes

import android.app.job.JobInfo
import android.app.job.JobParameters
import android.app.job.JobScheduler
import android.app.job.JobService
import android.content.ComponentName
import android.content.Context
import android.os.Build
import android.os.PersistableBundle

/**
 * A background rebuild started from somewhere that can't hold the process open itself (the watch's
 * listener service returns at once): an expedited job keeps it alive until Dart has written the feed.
 */
class BackgroundJob : JobService() {
    companion object {
        private const val ID = 7401

        fun start(c: Context, reason: String) {
            val js = c.getSystemService(JobScheduler::class.java) ?: return BackgroundRunner.run(c, null, reason)
            val b = JobInfo.Builder(ID, ComponentName(c, BackgroundJob::class.java))
                .setExtras(PersistableBundle().apply { putString("reason", reason) })
            if (Build.VERSION.SDK_INT >= 31) b.setExpedited(true) else b.setOverrideDeadline(0)
            val ok = runCatching { js.schedule(b.build()) == JobScheduler.RESULT_SUCCESS }.getOrDefault(false)
            // No job (quota spent, or refused): run it the old way rather than not at all.
            if (!ok) BackgroundRunner.run(c, null, reason)
        }
    }

    override fun onStartJob(params: JobParameters): Boolean {
        val reason = params.extras.getString("reason") ?: "watch"
        BackgroundRunner.run(applicationContext, null, reason) { jobFinished(params, false) }
        return true
    }

    override fun onStopJob(params: JobParameters): Boolean = false
}
