package org.pudu;

import android.content.ActivityNotFoundException;
import android.content.ClipData;
import android.content.ClipboardManager;
import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.content.pm.ResolveInfo;
import android.net.Uri;
import android.os.Build;
import android.os.VibrationEffect;
import android.os.Vibrator;
import android.print.PrintManager;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import android.view.View;
import android.view.Window;
import android.view.WindowInsets;
import android.view.WindowInsetsController;

/** What the program asks of the system rather than of a control: opening a
 *  URL in the app that handles it, the share sheet, the clipboard and the
 *  status bar. OPENED reports whether an app opened the URL; SHARED reports
 *  true once the chooser opens, since Android does not say whether the person
 *  shared; PASTED carries the clipboard's text, empty when it holds none. */
final class PuduSystem {
  static final int OPENED = 25, SHARED = 26, PASTED = 27;
  /** The latest KEEP text, saved with the activity's instance state. */
  static String kept;
  /** Status bar styles: as the platform chooses, light text, dark text. */
  static final int AUTOMATIC = 0, LIGHT_TEXT = 1, DARK_TEXT = 2;

  private PuduSystem() {}

  static void open(int tag, String url) {
    Uri parsed = Uri.parse(url);
    boolean opened = false;
    if (parsed.getScheme() != null) {
      try {
        PuduBridge.activity.startActivity(new Intent(Intent.ACTION_VIEW, parsed));
        opened = true;
      } catch (ActivityNotFoundException | SecurityException none) {
        opened = false;
      }
    }
    PuduBridge.event(OPENED, tag, null, opened ? 1 : 0, null);
  }

  /** Opens the URL only in an installed application other than a browser.
   *  Before API 30 there is no such flag, so the default handler is compared
   *  with the default browser; a chooser counts as claimed because the person
   *  still picks an application. */
  static void follow(int tag, String url) {
    Uri parsed = Uri.parse(url);
    boolean opened = false;
    if (parsed.getScheme() != null) {
      Intent view = new Intent(Intent.ACTION_VIEW, parsed).addCategory(Intent.CATEGORY_BROWSABLE);
      try {
        if (Build.VERSION.SDK_INT >= 30) {
          PuduBridge.activity.startActivity(view.addFlags(Intent.FLAG_ACTIVITY_REQUIRE_NON_BROWSER));
          opened = true;
        } else if (claimed(view)) {
          PuduBridge.activity.startActivity(view);
          opened = true;
        }
      } catch (ActivityNotFoundException | SecurityException none) {
        opened = false;
      }
    }
    PuduBridge.event(OPENED, tag, null, opened ? 1 : 0, null);
  }

  private static boolean claimed(Intent view) {
    PackageManager packages = PuduBridge.activity.getPackageManager();
    ResolveInfo target = packages.resolveActivity(view, PackageManager.MATCH_DEFAULT_ONLY);
    if (target == null || target.activityInfo == null) return false;
    Intent browsing = new Intent(Intent.ACTION_VIEW, Uri.parse("http://")).addCategory(Intent.CATEGORY_BROWSABLE);
    ResolveInfo browser = packages.resolveActivity(browsing, PackageManager.MATCH_DEFAULT_ONLY);
    return browser == null || browser.activityInfo == null
        || !browser.activityInfo.packageName.equals(target.activityInfo.packageName);
  }

  static void share(int tag, String text) {
    Intent send = new Intent(Intent.ACTION_SEND).setType("text/plain").putExtra(Intent.EXTRA_TEXT, text);
    boolean shown;
    try {
      PuduBridge.activity.startActivity(Intent.createChooser(send, null));
      shown = true;
    } catch (ActivityNotFoundException none) {
      shown = false;
    }
    PuduBridge.event(SHARED, tag, null, shown ? 1 : 0, null);
  }

  static void copy(String text) {
    clipboard().setPrimaryClip(ClipData.newPlainText(null, text));
  }

  static void paste(int tag) {
    ClipData clip = clipboard().getPrimaryClip();
    CharSequence text = clip == null || clip.getItemCount() == 0 ? null : clip.getItemAt(0).coerceToText(PuduBridge.activity);
    PuduBridge.event(PASTED, tag, text == null ? "" : text.toString(), 0, null);
  }

  @SuppressWarnings("deprecation")
  static void vibrate(int durationMs) {
    Vibrator vibrator = (Vibrator) PuduBridge.activity.getSystemService(Context.VIBRATOR_SERVICE);
    if (vibrator == null || !vibrator.hasVibrator()) return;
    if (durationMs <= 0) {
      vibrator.cancel();
      return;
    }
    if (Build.VERSION.SDK_INT >= 26) {
      vibrator.vibrate(VibrationEffect.createOneShot(durationMs, VibrationEffect.DEFAULT_AMPLITUDE));
    } else {
      vibrator.vibrate(durationMs);
    }
  }

  static void printHtml(final String jobName, final String html) {
    final String title = (jobName != null && !jobName.isEmpty()) ? jobName : "Document";
    final WebView webView = new WebView(PuduBridge.activity);
    webView.setWebViewClient(new WebViewClient() {
      @Override public void onPageFinished(WebView view, String url) {
        PrintManager pm = (PrintManager) PuduBridge.activity.getSystemService(Context.PRINT_SERVICE);
        if (pm != null) pm.print(title, view.createPrintDocumentAdapter(title), null);
      }
    });
    webView.loadDataWithBaseURL(null, html == null ? "" : html, "text/html", "UTF-8", null);
  }

  /** The status bar the program last chose, restored when immersive ends. */
  private static int chosenStyle = AUTOMATIC;
  private static boolean chosenHidden;

  /** Hides the status and navigation bars, revealed briefly by a swipe from an
   *  edge, or shows them again with the program's status bar choice. */
  static void immersive(boolean on) {
    Window window = PuduBridge.activity.getWindow();
    if (Build.VERSION.SDK_INT >= 30) {
      WindowInsetsController controller = window.getInsetsController();
      if (controller == null) return;
      if (on) {
        controller.setSystemBarsBehavior(WindowInsetsController.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE);
        controller.hide(WindowInsets.Type.systemBars());
        return;
      }
      controller.show(WindowInsets.Type.systemBars());
    } else {
      View decor = window.getDecorView();
      int flags = View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY | View.SYSTEM_UI_FLAG_FULLSCREEN | View.SYSTEM_UI_FLAG_HIDE_NAVIGATION;
      int current = decor.getSystemUiVisibility();
      decor.setSystemUiVisibility(on ? current | flags : current & ~flags);
      if (on) return;
    }
    status(chosenStyle, chosenHidden);
  }

  /** Applies the chosen text color alone, so a hidden bar stays hidden. Light
   *  text suits a dark ground and dark text a light one; automatic follows the
   *  surface the bar is drawn over. */
  static void restyle() {
    Window window = PuduBridge.activity.getWindow();
    boolean darkText = chosenStyle == DARK_TEXT || (chosenStyle == AUTOMATIC && PuduChrome.lightGround());
    if (Build.VERSION.SDK_INT >= 30) {
      WindowInsetsController controller = window.getInsetsController();
      if (controller == null) return;
      int light = WindowInsetsController.APPEARANCE_LIGHT_STATUS_BARS;
      controller.setSystemBarsAppearance(darkText ? light : 0, light);
    } else {
      View decor = window.getDecorView();
      int flags = decor.getSystemUiVisibility();
      decor.setSystemUiVisibility(darkText ? flags | View.SYSTEM_UI_FLAG_LIGHT_STATUS_BAR : flags & ~View.SYSTEM_UI_FLAG_LIGHT_STATUS_BAR);
    }
  }

  static void status(int style, boolean hidden) {
    chosenStyle = style;
    chosenHidden = hidden;
    restyle();
    Window window = PuduBridge.activity.getWindow();
    if (Build.VERSION.SDK_INT >= 30) {
      WindowInsetsController controller = window.getInsetsController();
      if (controller == null) return;
      if (hidden) controller.hide(WindowInsets.Type.statusBars());
      else controller.show(WindowInsets.Type.statusBars());
    } else {
      View decor = window.getDecorView();
      int flags = decor.getSystemUiVisibility();
      flags = hidden ? flags | View.SYSTEM_UI_FLAG_FULLSCREEN : flags & ~View.SYSTEM_UI_FLAG_FULLSCREEN;
      decor.setSystemUiVisibility(flags);
    }
  }

  private static ClipboardManager clipboard() {
    return (ClipboardManager) PuduBridge.activity.getSystemService(Context.CLIPBOARD_SERVICE);
  }
}
