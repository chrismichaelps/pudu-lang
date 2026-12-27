package org.pudu;

import android.content.ContentResolver;
import android.content.ContentValues;
import android.content.Context;
import android.content.pm.PackageInfo;
import android.content.pm.PackageManager;
import android.graphics.drawable.ColorDrawable;
import android.net.Uri;
import android.os.Build;
import android.provider.MediaStore;
import android.telephony.TelephonyManager;
import android.view.View;
import android.view.ViewGroup;
import android.view.Window;
import android.view.WindowInsetsController;
import android.view.WindowManager;
import android.widget.FrameLayout;
import java.io.File;
import java.io.FileInputStream;
import java.io.OutputStream;

/** Extended Android native services: app metadata, screen-capture policy,
 *  cellular generation, system UI root/nav colors, splash overlay, Apple Auth
 *  fallback, and MediaStore gallery saves. */
final class PuduExtended {
  static final int APP_INFO_EVENT = 81, CELLULAR_EVENT = 83,
      APPLE_AUTH_EVENT = 84, SAVED_TO_LIBRARY = 85;

  private static View splashOverlay;

  private PuduExtended() {}

  private static int argb(int rgba) {
    return ((rgba & 0xFF) << 24) | ((rgba >>> 8) & 0x00FFFFFF);
  }

  /** APP_INFO: delivers bundleId\tversion\tbuild\tname. */
  static void appInfo(int tag) {
    Context ctx = PuduBridge.activity;
    String pkg = ctx.getPackageName();
    String ver = "", build = "", name = "";
    try {
      PackageManager pm = ctx.getPackageManager();
      PackageInfo pi = pm.getPackageInfo(pkg, 0);
      ver = pi.versionName != null ? pi.versionName : "";
      long code = Build.VERSION.SDK_INT >= 28 ? pi.getLongVersionCode() : pi.versionCode;
      build = Long.toString(code);
      CharSequence label = ctx.getApplicationInfo().loadLabel(pm);
      name = label != null ? label.toString() : "";
    } catch (Throwable ignored) {}
    PuduBridge.event(APP_INFO_EVENT, tag, pkg + "\t" + ver + "\t" + build + "\t" + name, 0, null);
  }

  /** SCREEN_CAPTURE: bit 0 hides the window from capture, bit 1 observes screenshots. */
  static void screenCapture(int flags) {
    Window window = PuduBridge.activity.getWindow();
    if ((flags & 1) != 0) window.addFlags(WindowManager.LayoutParams.FLAG_SECURE);
    else window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE);
    PuduCapture.observe((flags & 2) != 0);
  }

  /** CELLULAR: queries radio generation and carrier\tiso. */
  static void cellular(int tag) {
    TelephonyManager tm = (TelephonyManager) PuduBridge.activity.getSystemService(Context.TELEPHONY_SERVICE);
    int gen = 0;
    String carrier = "", iso = "";
    if (tm != null) {
      carrier = tm.getNetworkOperatorName() != null ? tm.getNetworkOperatorName() : "";
      iso = tm.getNetworkCountryIso() != null ? tm.getNetworkCountryIso() : "";
      try {
        int netType = Build.VERSION.SDK_INT >= 24 ? tm.getDataNetworkType() : tm.getNetworkType();
        if (netType == TelephonyManager.NETWORK_TYPE_NR) gen = 5;
        else if (netType == TelephonyManager.NETWORK_TYPE_LTE) gen = 4;
        else if (netType == TelephonyManager.NETWORK_TYPE_UMTS || netType == TelephonyManager.NETWORK_TYPE_HSDPA
            || netType == TelephonyManager.NETWORK_TYPE_HSPA || netType == TelephonyManager.NETWORK_TYPE_HSPAP) gen = 3;
        else if (netType == TelephonyManager.NETWORK_TYPE_GPRS || netType == TelephonyManager.NETWORK_TYPE_EDGE) gen = 2;
      } catch (SecurityException ignored) {}
    }
    PuduBridge.event(CELLULAR_EVENT, tag, carrier + "\t" + iso, gen, null);
  }

  /** SYSTEM_UI: sets root window background and system navigation bar color & contrast. */
  @SuppressWarnings("deprecation")
  static void systemUi(int rootBgRgba, int navBarRgba, int barStyle) {
    Window window = PuduBridge.activity.getWindow();
    if (rootBgRgba != 0) {
      window.setBackgroundDrawable(new ColorDrawable(argb(rootBgRgba)));
    }
    if (navBarRgba != 0) {
      window.setNavigationBarColor(argb(navBarRgba));
    }
    if (Build.VERSION.SDK_INT >= 30) {
      WindowInsetsController controller = window.getInsetsController();
      if (controller != null) {
        int mask = WindowInsetsController.APPEARANCE_LIGHT_NAVIGATION_BARS;
        int val = barStyle == 1 ? mask : 0;
        controller.setSystemBarsAppearance(val, mask);
      }
    }
  }

  /** SPLASH_HIDE: holds (hide == false) or dismisses/fades out splash overlay. */
  static void splashHide(boolean hide, int fadeMs) {
    if (PuduBridge.surface == null) return;
    if (!hide) {
      if (splashOverlay == null) {
        View overlay = new View(PuduBridge.activity);
        overlay.setBackgroundColor(0xFFFFFFFF);
        PuduBridge.surface.addView(overlay, new FrameLayout.LayoutParams(
            ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT));
        splashOverlay = overlay;
      }
      return;
    }
    if (splashOverlay == null) return;
    View overlay = splashOverlay;
    splashOverlay = null;
    if (fadeMs <= 0) {
      PuduBridge.surface.removeView(overlay);
    } else {
      overlay.animate().alpha(0f).setDuration(fadeMs).withEndAction(() -> PuduBridge.surface.removeView(overlay)).start();
    }
  }

  /** APPLE_AUTH: iOS-only native provider; reports unavailable on Android so callers use AuthSession. */
  static void appleAuth(int tag, int scopesMask, String nonce) {
    PuduBridge.event(APPLE_AUTH_EVENT, tag, "", 0, null);
  }

  /** SAVE_TO_LIBRARY: inserts a local image or video into MediaStore. */
  static void saveToLibrary(int tag, int kind, String path) {
    File file = new File(path);
    if (!file.isFile()) {
      PuduBridge.event(SAVED_TO_LIBRARY, tag, null, 0, null);
      return;
    }
    boolean ok = false;
    try {
      ContentResolver resolver = PuduBridge.activity.getContentResolver();
      ContentValues values = new ContentValues();
      values.put(MediaStore.MediaColumns.DISPLAY_NAME, file.getName());
      values.put(MediaStore.MediaColumns.MIME_TYPE, kind == 2 ? "video/mp4" : "image/jpeg");
      Uri collection = kind == 2 ? MediaStore.Video.Media.EXTERNAL_CONTENT_URI : MediaStore.Images.Media.EXTERNAL_CONTENT_URI;
      Uri uri = resolver.insert(collection, values);
      if (uri != null) {
        try (FileInputStream in = new FileInputStream(file); OutputStream out = resolver.openOutputStream(uri)) {
          if (out != null) {
            byte[] buf = new byte[16384];
            int n;
            while ((n = in.read(buf)) > 0) out.write(buf, 0, n);
            ok = true;
          }
        }
      }
    } catch (Throwable ignored) {}
    PuduBridge.event(SAVED_TO_LIBRARY, tag, null, ok ? 1 : 0, null);
  }
}
