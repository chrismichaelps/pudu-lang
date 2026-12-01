package org.pudu;

import android.Manifest;
import android.app.Activity;
import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.graphics.Rect;
import android.graphics.RenderEffect;
import android.graphics.Shader;
import android.net.ConnectivityManager;
import android.net.Network;
import android.net.NetworkCapabilities;
import android.net.Uri;
import android.os.Build;
import android.view.View;
import android.view.WindowManager;
import java.io.BufferedInputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.net.Socket;
import java.net.URI;
import java.nio.charset.StandardCharsets;
import java.security.SecureRandom;
import java.util.Base64;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import javax.net.ssl.SSLSocketFactory;

/** Platform services for the Android host. */
final class PuduPlatform {
  static final int KEYBOARD = 65;
  static final int NET_STATE = 66;
  static final int WS_EVENT = 67;
  static final int BIOMETRIC_RESULT = 68;
  static final int NOTIFY_RESULT = 69;
  static final int URL_OPENED = 70;
  static final int PERM_STATE = 71;

  private static final Map<Integer, WsConn> sockets = new ConcurrentHashMap<>();
  private static int lastKeyboardMilli = -1;

  private static final class WsConn {
    final Socket socket;
    final OutputStream out;
    volatile boolean closed;
    WsConn(Socket s, OutputStream o) { this.socket = s; this.out = o; }
  }

  static void observeKeyboard(Activity activity, View root) {
    root.getViewTreeObserver().addOnGlobalLayoutListener(() -> {
      Rect r = new Rect();
      root.getWindowVisibleDisplayFrame(r);
      int total = root.getRootView().getHeight();
      int diff = Math.max(0, total - r.bottom);
      float density = activity.getResources().getDisplayMetrics().density;
      int hMilli = diff > total * 0.15f ? Math.round((diff / density) * 1000.0f) : 0;
      if (hMilli != lastKeyboardMilli) {
        lastKeyboardMilli = hMilli;
        PuduBridge.event(KEYBOARD, 0, null, 0, new int[] { hMilli, 200 });
      }
    });
  }

  static void handleIntent(Intent intent) {
    if (intent == null) return;
    Uri data = intent.getData();
    if (data != null) {
      PuduBridge.event(URL_OPENED, 0, data.toString(), 0, null);
    }
  }

  static void netQuery(int tag) {
    int flags = 0;
    ConnectivityManager cm = (ConnectivityManager) PuduBridge.activity.getSystemService(Context.CONNECTIVITY_SERVICE);
    if (cm != null) {
      Network active = cm.getActiveNetwork();
      NetworkCapabilities caps = active != null ? cm.getNetworkCapabilities(active) : null;
      if (caps != null) {
        if (caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)) flags |= 1;
        if (caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI)) flags |= 2;
        if (caps.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR)) flags |= 4;
        if (!caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_NOT_METERED)) flags |= 8;
      }
    }
    PuduBridge.event(NET_STATE, tag, null, flags, null);
  }

  static void wsOpen(int tag, String rawUrl) {
    new Thread(() -> {
      try {
        URI uri = URI.create(rawUrl);
        boolean tls = "wss".equalsIgnoreCase(uri.getScheme());
        int port = uri.getPort() > 0 ? uri.getPort() : (tls ? 443 : 80);
        String path = (uri.getRawPath() == null || uri.getRawPath().isEmpty()) ? "/" : uri.getRawPath();
        if (uri.getRawQuery() != null) path += "?" + uri.getRawQuery();
        Socket sock = tls ? SSLSocketFactory.getDefault().createSocket(uri.getHost(), port) : new Socket(uri.getHost(), port);
        OutputStream out = sock.getOutputStream();
        byte[] nonce = new byte[16];
        new SecureRandom().nextBytes(nonce);
        String key = Base64.getEncoder().encodeToString(nonce);
        String req = "GET " + path + " HTTP/1.1\r\nHost: " + uri.getHost() + "\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Key: " + key + "\r\nSec-WebSocket-Version: 13\r\n\r\n";
        out.write(req.getBytes(StandardCharsets.US_ASCII));
        out.flush();
        InputStream in = new BufferedInputStream(sock.getInputStream());
        StringBuilder hdr = new StringBuilder();
        int prev = 0, cur;
        while ((cur = in.read()) != -1) {
          hdr.append((char) cur);
          if (hdr.length() >= 4 && hdr.substring(hdr.length() - 4).equals("\r\n\r\n")) break;
          prev = cur;
        }
        if (prev == -1 || !hdr.toString().contains("101")) {
          sock.close();
          PuduBridge.event(WS_EVENT, tag, "handshake failed", 3, null);
          return;
        }
        WsConn conn = new WsConn(sock, out);
        sockets.put(tag, conn);
        PuduBridge.event(WS_EVENT, tag, "", 0, null);
        while (!conn.closed) {
          int b0 = in.read();
          int b1 = in.read();
          if (b0 < 0 || b1 < 0) break;
          int op = b0 & 0x0f;
          long len = b1 & 0x7f;
          if (len == 126) len = ((in.read() & 0xff) << 8) | (in.read() & 0xff);
          else if (len == 127) {
            len = 0;
            for (int i = 0; i < 8; i++) len = (len << 8) | (in.read() & 0xff);
          }
          if (len > 1024 * 1024) break;
          byte[] payload = new byte[(int) len];
          int off = 0;
          while (off < payload.length) {
            int n = in.read(payload, off, payload.length - off);
            if (n < 0) break;
            off += n;
          }
          if (op == 8) break;
          if (op == 1) PuduBridge.event(WS_EVENT, tag, new String(payload, StandardCharsets.UTF_8), 1, null);
        }
        sockets.remove(tag);
        sock.close();
        PuduBridge.event(WS_EVENT, tag, "", 2, null);
      } catch (Exception err) {
        sockets.remove(tag);
        PuduBridge.event(WS_EVENT, tag, err.getMessage() != null ? err.getMessage() : "error", 3, null);
      }
    }).start();
  }

  static void wsSend(int tag, String message) {
    WsConn conn = sockets.get(tag);
    if (conn == null || conn.closed) {
      PuduBridge.event(WS_EVENT, tag, "not connected", 3, null);
      return;
    }
    new Thread(() -> {
      try {
        byte[] data = message.getBytes(StandardCharsets.UTF_8);
        byte[] mask = new byte[4];
        new SecureRandom().nextBytes(mask);
        synchronized (conn.out) {
          conn.out.write(0x81);
          if (data.length < 126) conn.out.write(0x80 | data.length);
          else {
            conn.out.write(0x80 | 126);
            conn.out.write((data.length >> 8) & 0xff);
            conn.out.write(data.length & 0xff);
          }
          conn.out.write(mask);
          for (int i = 0; i < data.length; i++) conn.out.write(data[i] ^ mask[i & 3]);
          conn.out.flush();
        }
      } catch (IOException err) {
        PuduBridge.event(WS_EVENT, tag, err.getMessage() != null ? err.getMessage() : "send failed", 3, null);
      }
    }).start();
  }

  static void wsClose(int tag, int code) {
    WsConn conn = sockets.remove(tag);
    if (conn != null) {
      conn.closed = true;
      try { conn.socket.close(); } catch (IOException ignored) {}
    }
    PuduBridge.event(WS_EVENT, tag, "", 2, null);
  }

  static void biometric(int tag, String reason) {
    PuduBridge.event(BIOMETRIC_RESULT, tag, "unavailable", 0, null);
  }

  static void notifyLocal(int tag, int delaySeconds, String title, String body) {
    try {
      NotificationManager nm = (NotificationManager) PuduBridge.activity.getSystemService(Context.NOTIFICATION_SERVICE);
      if (nm == null) {
        PuduBridge.event(NOTIFY_RESULT, tag, "unavailable", 0, null);
        return;
      }
      String channelId = "pudu_default";
      if (Build.VERSION.SDK_INT >= 26) {
        nm.createNotificationChannel(new NotificationChannel(channelId, "App", NotificationManager.IMPORTANCE_DEFAULT));
      }
      Notification.Builder b = Build.VERSION.SDK_INT >= 26
          ? new Notification.Builder(PuduBridge.activity, channelId)
          : new Notification.Builder(PuduBridge.activity);
      b.setContentTitle(title).setContentText(body).setSmallIcon(android.R.drawable.ic_dialog_info);
      nm.notify(tag, b.build());
      PuduBridge.event(NOTIFY_RESULT, tag, "", 1, null);
    } catch (Exception err) {
      PuduBridge.event(NOTIFY_RESULT, tag, err.getMessage() != null ? err.getMessage() : "failed", 0, null);
    }
  }

  static void screenCfg(boolean keepAwake, int brightnessMilli) {
    if (keepAwake) PuduBridge.activity.getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
    else PuduBridge.activity.getWindow().clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
    if (brightnessMilli >= 0) {
      WindowManager.LayoutParams lp = PuduBridge.activity.getWindow().getAttributes();
      lp.screenBrightness = Math.min(1.0f, Math.max(0.0f, brightnessMilli / 1000.0f));
      PuduBridge.activity.getWindow().setAttributes(lp);
    }
  }

  static void blur(View view, int style) {
    if (Build.VERSION.SDK_INT >= 31) {
      if (style == 0) view.setRenderEffect(null);
      else {
        float radius = style * 8.0f;
        view.setRenderEffect(RenderEffect.createBlurEffect(radius, radius, Shader.TileMode.CLAMP));
      }
    }
  }

  static void permQuery(int tag, int kind) {
    String perm = null;
    if (kind == 0 && Build.VERSION.SDK_INT >= 33) perm = Manifest.permission.POST_NOTIFICATIONS;
    else if (kind == 1) perm = Manifest.permission.CAMERA;
    else if (kind == 2 && Build.VERSION.SDK_INT >= 33) perm = Manifest.permission.READ_MEDIA_IMAGES;
    else if (kind == 3) perm = Manifest.permission.ACCESS_FINE_LOCATION;
    else if (kind == 4) perm = Manifest.permission.RECORD_AUDIO;
    int status = 0;
    if (perm != null) {
      status = PuduBridge.activity.checkSelfPermission(perm) == PackageManager.PERMISSION_GRANTED ? 1 : 2;
    }
    PuduBridge.event(PERM_STATE, tag, null, status, null);
  }
}
