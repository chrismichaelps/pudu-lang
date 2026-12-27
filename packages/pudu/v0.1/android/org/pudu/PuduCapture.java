package org.pudu;

import android.app.Activity;
import android.os.Build;

/** Screenshots, which the platform announces from API level 34. The callback
 *  type does not exist before it, so nothing else refers to this one. */
final class PuduCapture {
  static final int SCREENSHOT = 82;
  private static final int ANNOUNCED = 34;

  private PuduCapture() {}

  static void observe(boolean on) {
    if (Build.VERSION.SDK_INT >= ANNOUNCED) Observer.observe(on);
    else if (on) PuduRefusal.send(PuduRefusal.SCREEN_CAPTURE, 0, "", PuduRefusal.UNSUPPORTED);
  }

  private static final class Observer {
    private static Activity watched;
    private static final Activity.ScreenCaptureCallback callback = () -> PuduBridge.event(SCREENSHOT, 0, null, 0, null);

    static void observe(boolean on) {
      Activity wanted = on ? PuduBridge.activity : null;
      if (watched == wanted) return;
      if (watched != null) watched.unregisterScreenCaptureCallback(callback);
      if (wanted != null) wanted.registerScreenCaptureCallback(wanted.getMainExecutor(), callback);
      watched = wanted;
    }
  }
}
