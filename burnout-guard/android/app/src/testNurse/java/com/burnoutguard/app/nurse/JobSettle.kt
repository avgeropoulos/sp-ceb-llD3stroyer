package com.burnoutguard.app.nurse

import android.os.Looper
import kotlinx.coroutines.Job
import org.robolectric.Shadows.shadowOf

/**
 * Runs the main looper until this job has finished (up to 30 s). Tests share the app's data
 * stores, so a delete must be finished before the next test starts writing to them.
 */
fun Job.settle() {
    repeat(1200) {
        shadowOf(Looper.getMainLooper()).idle()
        if (isCompleted) return
        Thread.sleep(25)
    }
    throw AssertionError("job did not finish")
}
