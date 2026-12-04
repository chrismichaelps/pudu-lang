package org.pudu;

import android.graphics.drawable.GradientDrawable;
import android.view.View;
import android.view.ViewGroup;
import android.webkit.WebView;
import android.widget.FrameLayout;
import android.widget.HorizontalScrollView;
import android.widget.ScrollView;

/** Native GPU gradients, scroll container configuration, and map viewport surfaces. */
final class PuduSurface {
  private static final int MAP_TAG = 0x7f0f5d02;

  private PuduSurface() {}

  private static int argb(int rgba) {
    return ((rgba & 0xFF) << 24) | ((rgba >>> 8) & 0x00FFFFFF);
  }

  /** GRADIENT: applies a native GradientDrawable from permille start/end coordinates. */
  static void gradient(View view, int sx, int sy, int ex, int ey, int startRgba, int endRgba) {
    int dx = ex - sx, dy = ey - sy;
    GradientDrawable.Orientation orient;
    if (Math.abs(dx) < 100) {
      orient = dy >= 0 ? GradientDrawable.Orientation.TOP_BOTTOM : GradientDrawable.Orientation.BOTTOM_TOP;
    } else if (Math.abs(dy) < 100) {
      orient = dx >= 0 ? GradientDrawable.Orientation.LEFT_RIGHT : GradientDrawable.Orientation.RIGHT_LEFT;
    } else if (dx > 0 && dy > 0) {
      orient = GradientDrawable.Orientation.TL_BR;
    } else if (dx > 0) {
      orient = GradientDrawable.Orientation.BL_TR;
    } else if (dy > 0) {
      orient = GradientDrawable.Orientation.TR_BL;
    } else {
      orient = GradientDrawable.Orientation.BR_TL;
    }
    GradientDrawable drawable = new GradientDrawable(orient, new int[] { argb(startRgba), argb(endRgba) });
    view.setBackground(drawable);
  }

  /** SCROLL_CONFIG: bit 0 paging, bit 1 hideIndicators, bit 2 noBounce, bit 3 nestedScroll. */
  static void scrollConfig(View view, int flags) {
    boolean show = (flags & 2) == 0;
    view.setVerticalScrollBarEnabled(show);
    view.setHorizontalScrollBarEnabled(show);
    if ((flags & 4) != 0) {
      view.setOverScrollMode(View.OVER_SCROLL_NEVER);
    } else {
      view.setOverScrollMode(View.OVER_SCROLL_ALWAYS);
    }
    view.setNestedScrollingEnabled((flags & 8) != 0);
    if (view instanceof ScrollView || view instanceof HorizontalScrollView) {
      view.setTag(0x7f0f5d03, (flags & 1) != 0);
    }
  }

  /** MAP_REGION: embeds an interactive tile map viewport centered at microdegree coordinates. */
  static void mapRegion(View view, int latMicro, int lonMicro, int latDeltaMicro, int lonDeltaMicro, int flags) {
    if (!(view instanceof ViewGroup)) return;
    ViewGroup group = (ViewGroup) view;
    WebView map = null;
    for (int i = 0; i < group.getChildCount(); i++) {
      View child = group.getChildAt(i);
      if (Boolean.TRUE.equals(child.getTag(MAP_TAG)) && child instanceof WebView) {
        map = (WebView) child;
        break;
      }
    }
    if (map == null) {
      map = new WebView(PuduBridge.activity);
      map.setTag(MAP_TAG, Boolean.TRUE);
      map.getSettings().setJavaScriptEnabled(true);
      group.addView(map, new FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT));
    }
    double lat = latMicro / 1e6;
    double lon = lonMicro / 1e6;
    double dLat = Math.max(latDeltaMicro / 1e6, 0.0005);
    double dLon = Math.max(lonDeltaMicro / 1e6, 0.0005);
    String url = String.format(java.util.Locale.US,
        "https://www.openstreetmap.org/export/embed.html?bbox=%.6f,%.6f,%.6f,%.6f&layer=mapnik&marker=%.6f,%.6f",
        lon - dLon / 2.0, lat - dLat / 2.0, lon + dLon / 2.0, lat + dLat / 2.0, lat, lon);
    map.loadUrl(url);
  }
}
