package org.pudu;

import android.app.ActivityManager;
import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.content.Context;
import android.media.AudioManager;
import android.media.MediaRecorder;
import android.os.Build;
import android.os.PowerManager;
import android.os.StatFs;
import java.io.File;
import java.util.UUID;

/** Purchases, which this host links no store for, audio session + AAC recording, thermal/disk/RAM
 *  diagnostics, and ongoing live progress notifications. */
final class PuduCommerce {
  static final int AUDIO_RECORDED = 100, DIAG_REPORT = 101;
  private static final String LIVE_CHANNEL = "org.pudu.live_progress";

  private static MediaRecorder recorder;
  private static String recordingPath;

  private PuduCommerce() {}

  static void iapQuery(int tag, String productIds) {
    PuduRefusal.send(PuduRefusal.PURCHASES, tag, productIds, PuduRefusal.UNSUPPORTED);
  }

  static void iapPurchase(int tag, String productId) {
    PuduRefusal.send(PuduRefusal.PURCHASES, tag, productId, PuduRefusal.UNSUPPORTED);
  }

  static void iapRestore(int tag) {
    PuduRefusal.send(PuduRefusal.PURCHASES, tag, "", PuduRefusal.UNSUPPORTED);
  }

  static void audioSession(int categoryCode, int flags) {
    AudioManager am = (AudioManager) PuduBridge.activity.getSystemService(Context.AUDIO_SERVICE);
    if (am == null) return;
    if (categoryCode == 2 || categoryCode == 3) {
      am.setMode(AudioManager.MODE_IN_COMMUNICATION);
    } else {
      am.setMode(AudioManager.MODE_NORMAL);
    }
  }

  @SuppressWarnings("deprecation")
  static void audioRecord(int tag, boolean active, int sampleRate) {
    if (!active) {
      String path = recordingPath != null ? recordingPath : "";
      boolean ok = false;
      if (recorder != null) {
        try {
          recorder.stop();
          ok = !path.isEmpty() && new File(path).isFile();
        } catch (Throwable ignored) {}
        try { recorder.release(); } catch (Throwable ignored) {}
        recorder = null;
      }
      recordingPath = null;
      PuduBridge.event(AUDIO_RECORDED, tag, ok ? path : "", ok ? 1 : 0, null);
      return;
    }
    if (recorder != null) {
      try { recorder.release(); } catch (Throwable ignored) {}
      recorder = null;
    }
    File out = new File(PuduBridge.activity.getCacheDir(), "pudu-rec-" + UUID.randomUUID() + ".m4a");
    try {
      MediaRecorder rec = Build.VERSION.SDK_INT >= 31 ? new MediaRecorder(PuduBridge.activity) : new MediaRecorder();
      rec.setAudioSource(MediaRecorder.AudioSource.MIC);
      rec.setOutputFormat(MediaRecorder.OutputFormat.MPEG_4);
      rec.setAudioEncoder(MediaRecorder.AudioEncoder.AAC);
      rec.setAudioSamplingRate(sampleRate > 0 ? sampleRate : 44100);
      rec.setOutputFile(out.getAbsolutePath());
      rec.prepare();
      rec.start();
      recorder = rec;
      recordingPath = out.getAbsolutePath();
    } catch (Throwable failed) {
      PuduBridge.event(AUDIO_RECORDED, tag, "", 0, null);
    }
  }

  static void diagQuery(int tag) {
    int thermal = 0;
    if (Build.VERSION.SDK_INT >= 29) {
      PowerManager pm = (PowerManager) PuduBridge.activity.getSystemService(Context.POWER_SERVICE);
      if (pm != null) {
        int status = pm.getCurrentThermalStatus();
        if (status >= PowerManager.THERMAL_STATUS_CRITICAL) thermal = 3;
        else if (status >= PowerManager.THERMAL_STATUS_SEVERE) thermal = 2;
        else if (status >= PowerManager.THERMAL_STATUS_LIGHT) thermal = 1;
      }
    }
    long freeMb = 0, ramMb = 0;
    try {
      StatFs stat = new StatFs(PuduBridge.activity.getFilesDir().getAbsolutePath());
      freeMb = stat.getAvailableBytes() / (1024L * 1024L);
    } catch (Throwable ignored) {}
    try {
      ActivityManager am = (ActivityManager) PuduBridge.activity.getSystemService(Context.ACTIVITY_SERVICE);
      if (am != null) {
        ActivityManager.MemoryInfo mi = new ActivityManager.MemoryInfo();
        am.getMemoryInfo(mi);
        ramMb = mi.totalMem / (1024L * 1024L);
      }
    } catch (Throwable ignored) {}
    PuduBridge.event(DIAG_REPORT, tag, freeMb + "\t" + ramMb, thermal, null);
  }

  @SuppressWarnings("deprecation")
  static void liveProgress(int id, int progress, int maxProgress, String title, String body) {
    NotificationManager nm = (NotificationManager) PuduBridge.activity.getSystemService(Context.NOTIFICATION_SERVICE);
    if (nm == null) return;
    int notifId = 0x7000 + id;
    if (maxProgress <= 0) {
      nm.cancel(notifId);
      return;
    }
    Notification.Builder builder;
    if (Build.VERSION.SDK_INT >= 26) {
      nm.createNotificationChannel(new NotificationChannel(LIVE_CHANNEL, "Live Progress", NotificationManager.IMPORTANCE_LOW));
      builder = new Notification.Builder(PuduBridge.activity, LIVE_CHANNEL);
    } else {
      builder = new Notification.Builder(PuduBridge.activity);
    }
    builder.setContentTitle(title)
        .setContentText(body)
        .setSmallIcon(PuduBridge.activity.getApplicationInfo().icon)
        .setOngoing(true)
        .setOnlyAlertOnce(true)
        .setProgress(maxProgress, Math.min(progress, maxProgress), false);
    nm.notify(notifId, builder.build());
  }
}
