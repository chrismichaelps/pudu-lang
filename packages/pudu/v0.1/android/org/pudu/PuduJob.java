package org.pudu;

import android.app.job.JobInfo;
import android.app.job.JobParameters;
import android.app.job.JobScheduler;
import android.app.job.JobService;
import android.content.ComponentName;
import android.content.Context;
import android.os.PersistableBundle;
import java.util.HashSet;
import java.util.Set;

/** Periodic background tasks. The system chooses when each runs; a run
 *  reports its task and ends at once. A task keeps its job number while it
 *  is scheduled, and a new one takes the first free number from its name's
 *  hash, so two names never replace one another. */
public final class PuduJob extends JobService {
  static final int BG_TASK_FIRED = 90;
  private static final int NETWORK = 1, CHARGING = 2;
  private static final String TASK = "task", TAG = "tag";

  /** The number a task is scheduled under, or the one it would take. */
  private static int number(JobScheduler jobs, String task) {
    Set<Integer> taken = new HashSet<>();
    for (JobInfo job : jobs.getAllPendingJobs()) {
      if (task.equals(job.getExtras().getString(TASK))) return job.getId();
      taken.add(job.getId());
    }
    int free = task.hashCode();
    while (taken.contains(free)) free++;
    return free;
  }

  /** BG_TASK: schedules a task every `seconds` at the soonest, or cancels it with 0. */
  static void schedule(int tag, int seconds, int flags, String task) {
    Context context = PuduBridge.activity;
    JobScheduler jobs = (JobScheduler) context.getSystemService(Context.JOB_SCHEDULER_SERVICE);
    if (jobs == null) {
      if (seconds != 0) PuduRefusal.send(PuduRefusal.BACKGROUND_TASK, tag, task, PuduRefusal.UNSUPPORTED);
      return;
    }
    int number = number(jobs, task);
    if (seconds == 0) {
      jobs.cancel(number);
      return;
    }
    PersistableBundle extras = new PersistableBundle();
    extras.putString(TASK, task);
    extras.putInt(TAG, tag);
    boolean accepted = false;
    try {
      accepted = jobs.schedule(new JobInfo.Builder(number, new ComponentName(context, PuduJob.class))
          .setPeriodic(Integer.toUnsignedLong(seconds) * 1000)
          .setRequiredNetworkType((flags & NETWORK) != 0 ? JobInfo.NETWORK_TYPE_ANY : JobInfo.NETWORK_TYPE_NONE)
          .setRequiresCharging((flags & CHARGING) != 0)
          .setExtras(extras)
          .build()) == JobScheduler.RESULT_SUCCESS;
    } catch (IllegalArgumentException | IllegalStateException | SecurityException refused) {
      /* Reported below, as a schedule the system did not accept. */
    }
    if (!accepted) PuduRefusal.send(PuduRefusal.BACKGROUND_TASK, tag, task, PuduRefusal.DECLINED);
  }

  @Override
  public boolean onStartJob(JobParameters run) {
    PersistableBundle extras = run.getExtras();
    PuduLater.deliver(this, BG_TASK_FIRED, extras.getInt(TAG), extras.getString(TASK, ""), 0);
    return false;
  }

  @Override
  public boolean onStopJob(JobParameters run) { return false; }
}
