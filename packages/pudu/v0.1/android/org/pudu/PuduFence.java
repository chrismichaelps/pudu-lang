package org.pudu;

import android.app.PendingIntent;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.location.LocationManager;
import android.net.Uri;
import android.os.Build;

/** Circular regions. The platform's proximity service broadcasts each
 *  crossing to this receiver, which is declared in the manifest and not
 *  exported. The region's name is the intent's data, so two regions never
 *  share a pending intent, and the intent is mutable because the platform
 *  writes the direction into it. */
public final class PuduFence extends BroadcastReceiver {
  static final int GEOFENCE_EVENT = 95;
  private static final int ENTER = 1, EXIT = 2;
  private static final String FLAGS = "org.pudu.fence.flags", SCHEME = "pudu-fence";

  private static PendingIntent crossing(Context context, String region, int flags, int lookup) {
    Intent intent = new Intent(context, PuduFence.class).setData(Uri.fromParts(SCHEME, region, null)).putExtra(FLAGS, flags);
    int mutable = Build.VERSION.SDK_INT >= 31 ? PendingIntent.FLAG_MUTABLE : 0;
    return PendingIntent.getBroadcast(context, 0, intent, lookup | mutable);
  }

  /** GEOFENCE: watches a region, replacing one of the same name; radius 0 only removes it. */
  static void watch(int latMicro, int lonMicro, int radius, int flags, String region) {
    Context context = PuduBridge.activity;
    LocationManager manager = (LocationManager) context.getSystemService(Context.LOCATION_SERVICE);
    PendingIntent earlier = crossing(context, region, 0, PendingIntent.FLAG_NO_CREATE);
    if (earlier != null) {
      if (manager != null) manager.removeProximityAlert(earlier);
      earlier.cancel();
    }
    if (radius == 0) return;
    if (manager == null) {
      PuduRefusal.send(PuduRefusal.GEOFENCE, 0, region, PuduRefusal.UNSUPPORTED);
      return;
    }
    if (context.checkSelfPermission("android.permission.ACCESS_FINE_LOCATION") != PackageManager.PERMISSION_GRANTED) {
      PuduRefusal.send(PuduRefusal.GEOFENCE, 0, region, PuduRefusal.NOT_ALLOWED);
      return;
    }
    try {
      manager.addProximityAlert(latMicro / 1e6, lonMicro / 1e6, radius, -1,
          crossing(context, region, flags, PendingIntent.FLAG_UPDATE_CURRENT));
    } catch (SecurityException refused) {
      PuduRefusal.send(PuduRefusal.GEOFENCE, 0, region, PuduRefusal.NOT_ALLOWED);
    } catch (IllegalArgumentException refused) {
      PuduRefusal.send(PuduRefusal.GEOFENCE, 0, region, PuduRefusal.DECLINED);
    }
  }

  @Override
  public void onReceive(Context context, Intent intent) {
    if (intent.getData() == null || !intent.hasExtra(LocationManager.KEY_PROXIMITY_ENTERING)) return;
    int direction = intent.getBooleanExtra(LocationManager.KEY_PROXIMITY_ENTERING, false) ? ENTER : EXIT;
    if ((intent.getIntExtra(FLAGS, 0) & direction) == 0) return;
    PuduLater.deliver(context, GEOFENCE_EVENT, 0, intent.getData().getSchemeSpecificPart(), direction);
  }
}
