package org.pudu;

import android.app.job.JobScheduler;
import android.content.ClipData;
import android.content.ClipboardManager;
import android.content.Context;
import android.content.Intent;
import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import android.graphics.Matrix;
import android.hardware.Sensor;
import android.hardware.SensorEvent;
import android.hardware.SensorEventListener;
import android.hardware.SensorManager;
import android.location.Address;
import android.location.Geocoder;
import android.media.MediaMetadataRetriever;
import android.net.Uri;
import android.provider.Settings;
import java.io.File;
import java.io.FileOutputStream;
import java.util.HashMap;
import java.util.List;
import java.util.Locale;
import java.util.UUID;

/** Native image editing, video thumbnails, compass heading, geocoding,
 *  background jobs, settings intents, and rich clipboard inspection. */
final class PuduTools {
  static final int IMAGE_EDITED = 86, THUMBNAIL_READY = 87, HEADING = 88,
      GEOCODED = 89, BG_TASK_FIRED = 90, INTENT_RESULT = 91, CLIP_STATE = 92;

  private static final String[] SETTINGS_ACTIONS = {
    null,
    Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
    Settings.ACTION_WIFI_SETTINGS,
    Settings.ACTION_BLUETOOTH_SETTINGS,
    Settings.ACTION_LOCATION_SOURCE_SETTINGS,
    Settings.ACTION_APP_NOTIFICATION_SETTINGS,
    Settings.ACTION_DISPLAY_SETTINGS,
    Settings.ACTION_SOUND_SETTINGS,
    Settings.ACTION_ACCESSIBILITY_SETTINGS
  };

  private static SensorEventListener headingListener;

  private PuduTools() {}

  static void imageEdit(int tag, int reqW, int reqH, int rotDeg, int flags, int quality, String path) {
    Bitmap src = BitmapFactory.decodeFile(path);
    if (src == null) {
      PuduBridge.event(IMAGE_EDITED, tag, "", 0, null);
      return;
    }
    int origW = src.getWidth(), origH = src.getHeight();
    int w = reqW > 0 ? reqW : (reqH > 0 && origH > 0 ? Math.round(origW * ((float) reqH / origH)) : origW);
    int h = reqH > 0 ? reqH : (reqW > 0 && origW > 0 ? Math.round(origH * ((float) reqW / origW)) : origH);
    Matrix m = new Matrix();
    float sx = (w / (float) Math.max(origW, 1)) * ((flags & 1) != 0 ? -1f : 1f);
    float sy = (h / (float) Math.max(origH, 1)) * ((flags & 2) != 0 ? -1f : 1f);
    m.postScale(sx, sy);
    if (rotDeg != 0) m.postRotate(rotDeg);
    Bitmap outBmp = Bitmap.createBitmap(src, 0, 0, origW, origH, m, true);
    boolean isPng = (flags & 4) != 0;
    File out = new File(PuduBridge.activity.getCacheDir(), "pudu-edit-" + UUID.randomUUID() + (isPng ? ".png" : ".jpg"));
    boolean ok = false;
    try (FileOutputStream fos = new FileOutputStream(out)) {
      ok = outBmp.compress(isPng ? Bitmap.CompressFormat.PNG : Bitmap.CompressFormat.JPEG, Math.max(1, Math.min(100, quality)), fos);
    } catch (Throwable ignored) {}
    PuduBridge.event(IMAGE_EDITED, tag, ok ? out.getAbsolutePath() : "", ok ? 1 : 0, null);
  }

  static void videoThumb(int tag, int timeMs, int quality, String source) {
    new Thread(() -> {
      MediaMetadataRetriever mmr = new MediaMetadataRetriever();
      String outPath = "";
      boolean ok = false;
      try {
        if (source.startsWith("http://") || source.startsWith("https://")) {
          mmr.setDataSource(source, new HashMap<>());
        } else {
          mmr.setDataSource(source);
        }
        Bitmap frame = mmr.getFrameAtTime((long) timeMs * 1000L, MediaMetadataRetriever.OPTION_CLOSEST_SYNC);
        if (frame != null) {
          File out = new File(PuduBridge.activity.getCacheDir(), "pudu-thumb-" + UUID.randomUUID() + ".jpg");
          try (FileOutputStream fos = new FileOutputStream(out)) {
            ok = frame.compress(Bitmap.CompressFormat.JPEG, Math.max(1, Math.min(100, quality)), fos);
            outPath = out.getAbsolutePath();
          }
        }
      } catch (Throwable ignored) {
      } finally {
        try { mmr.release(); } catch (Throwable ignored) {}
      }
      final String pathFinal = ok ? outPath : "";
      final int detail = ok ? 1 : 0;
      PuduBridge.activity.runOnUiThread(() -> PuduBridge.event(THUMBNAIL_READY, tag, pathFinal, detail, null));
    }).start();
  }

  static void watchHeading(boolean active) {
    SensorManager sm = (SensorManager) PuduBridge.activity.getSystemService(Context.SENSOR_SERVICE);
    if (sm == null) return;
    if (headingListener != null) {
      sm.unregisterListener(headingListener);
      headingListener = null;
    }
    if (!active) return;
    Sensor rot = sm.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR);
    if (rot == null) return;
    headingListener = new SensorEventListener() {
      @Override public void onSensorChanged(SensorEvent event) {
        float[] rm = new float[9], orient = new float[3];
        SensorManager.getRotationMatrixFromVector(rm, event.values);
        SensorManager.getOrientation(rm, orient);
        double deg = (Math.toDegrees(orient[0]) + 360.0) % 360.0;
        int milli = (int) Math.round(deg * 1000.0);
        PuduBridge.event(HEADING, 0, null, 0, new int[] { milli, milli, 0 });
      }
      @Override public void onAccuracyChanged(Sensor sensor, int accuracy) {}
    };
    sm.registerListener(headingListener, rot, SensorManager.SENSOR_DELAY_UI);
  }

  @SuppressWarnings("deprecation")
  static void geocode(int tag, String address) {
    new Thread(() -> {
      String payload = "";
      boolean ok = false;
      try {
        Geocoder geocoder = new Geocoder(PuduBridge.activity, Locale.getDefault());
        List<Address> list = geocoder.getFromLocationName(address, 1);
        if (list != null && !list.isEmpty()) {
          Address a = list.get(0);
          payload = Math.round(a.getLatitude() * 1e6) + "\t" + Math.round(a.getLongitude() * 1e6);
          ok = true;
        }
      } catch (Throwable ignored) {}
      final String p = payload;
      final int d = ok ? 1 : 0;
      PuduBridge.activity.runOnUiThread(() -> PuduBridge.event(GEOCODED, tag, p, d, null));
    }).start();
  }

  @SuppressWarnings("deprecation")
  static void reverseGeocode(int tag, int latMicro, int lonMicro) {
    new Thread(() -> {
      String payload = "";
      boolean ok = false;
      try {
        Geocoder geocoder = new Geocoder(PuduBridge.activity, Locale.getDefault());
        List<Address> list = geocoder.getFromLocation(latMicro / 1e6, lonMicro / 1e6, 1);
        if (list != null && !list.isEmpty()) {
          String line = list.get(0).getAddressLine(0);
          payload = line != null ? line : "";
          ok = !payload.isEmpty();
        }
      } catch (Throwable ignored) {}
      final String p = payload;
      final int d = ok ? 1 : 0;
      PuduBridge.activity.runOnUiThread(() -> PuduBridge.event(GEOCODED, tag, p, d, null));
    }).start();
  }

  static void bgTask(int tag, int minIntervalSec, int flags, String taskId) {
    JobScheduler js = (JobScheduler) PuduBridge.activity.getSystemService(Context.JOB_SCHEDULER_SERVICE);
    if (js == null) return;
    int jobId = Math.abs(taskId.hashCode());
    if (minIntervalSec == 0) {
      js.cancel(jobId);
    }
  }

  static void launchIntent(int tag, int targetCode, String action, String uri) {
    boolean ok = false;
    try {
      Intent intent;
      if (targetCode >= 1 && targetCode < SETTINGS_ACTIONS.length) {
        intent = new Intent(SETTINGS_ACTIONS[targetCode]);
        if (targetCode == 1) {
          intent.setData(Uri.fromParts("package", PuduBridge.activity.getPackageName(), null));
        } else if (targetCode == 5) {
          intent.putExtra(Settings.EXTRA_APP_PACKAGE, PuduBridge.activity.getPackageName());
        }
      } else {
        intent = new Intent(action);
        if (uri != null && !uri.isEmpty()) intent.setData(Uri.parse(uri));
      }
      PuduBridge.activity.startActivity(intent);
      ok = true;
    } catch (Throwable ignored) {}
    PuduBridge.event(INTENT_RESULT, tag, null, ok ? 1 : 0, null);
  }

  static void clipQuery(int tag, boolean readImage) {
    ClipboardManager cm = (ClipboardManager) PuduBridge.activity.getSystemService(Context.CLIPBOARD_SERVICE);
    int flags = 0;
    if (cm != null && cm.hasPrimaryClip() && cm.getPrimaryClip() != null && cm.getPrimaryClip().getItemCount() > 0) {
      ClipData.Item item = cm.getPrimaryClip().getItemAt(0);
      CharSequence text = item.getText();
      if (text != null && text.length() > 0) {
        flags |= 1;
        String s = text.toString();
        if (s.startsWith("http://") || s.startsWith("https://")) flags |= 2;
      }
      if (item.getUri() != null) flags |= 4;
    }
    PuduBridge.event(CLIP_STATE, tag, "", flags, null);
  }

  static void clipSetImage(String path) {
    ClipboardManager cm = (ClipboardManager) PuduBridge.activity.getSystemService(Context.CLIPBOARD_SERVICE);
    if (cm != null && path != null && !path.isEmpty()) {
      cm.setPrimaryClip(ClipData.newRawUri("image", Uri.fromFile(new File(path))));
    }
  }
}
