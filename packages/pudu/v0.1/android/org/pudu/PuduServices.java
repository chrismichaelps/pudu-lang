package org.pudu;

import android.app.Activity;
import android.content.Context;
import android.content.SharedPreferences;
import android.net.ConnectivityManager;
import android.net.LinkAddress;
import android.net.LinkProperties;
import android.net.Network;
import android.net.NetworkCapabilities;
import android.provider.Settings;
import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.io.InputStream;
import java.io.OutputStream;
import java.net.HttpURLConnection;
import java.net.Inet4Address;
import java.net.URL;
import java.util.Map;
import java.util.UUID;

final class PuduServices {
  private static final int EVENT_COMPLETED = 47;
  private static final int EVENT_NET_DETAILS = 106;
  private static final int EVENT_TRANSFER_PROGRESS = 107;
  private static final int EVENT_TRANSFER_DONE = 108;
  private static final int EVENT_REMINDERS_LIST = 109;

  static void netDetails(Activity activity, int tag) {
    int transport = 0;
    boolean connected = false, metered = false, vpn = false, airplane = false;
    String ip = "";
    try {
      airplane = Settings.Global.getInt(activity.getContentResolver(), Settings.Global.AIRPLANE_MODE_ON, 0) != 0;
      ConnectivityManager cm = (ConnectivityManager) activity.getSystemService(Context.CONNECTIVITY_SERVICE);
      if (cm != null) {
        Network net = cm.getActiveNetwork();
        if (net != null) {
          NetworkCapabilities caps = cm.getNetworkCapabilities(net);
          if (caps != null) {
            connected = caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET);
            metered = !caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_NOT_METERED);
            vpn = caps.hasTransport(NetworkCapabilities.TRANSPORT_VPN);
            if (caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI)) transport = 1;
            else if (caps.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR)) transport = 2;
            else if (caps.hasTransport(NetworkCapabilities.TRANSPORT_ETHERNET)) transport = 3;
            else if (vpn) transport = 4;
          }
          LinkProperties lp = cm.getLinkProperties(net);
          if (lp != null) {
            for (LinkAddress la : lp.getLinkAddresses()) {
              if (la.getAddress() instanceof Inet4Address) {
                ip = la.getAddress().getHostAddress();
                break;
              }
            }
          }
        }
      }
    } catch (Throwable ignored) {}
    int flags = (transport & 7) | (connected ? 8 : 0) | (metered ? 16 : 0) | (vpn ? 32 : 0) | (airplane ? 64 : 0);
    PuduBridge.event(EVENT_NET_DETAILS, tag, ip == null ? "" : ip, flags, null);
  }

  static void downloadFile(int tag, String urlStr, String destPath) {
    new Thread(() -> {
      boolean ok = false;
      String msg = destPath;
      try {
        HttpURLConnection conn = (HttpURLConnection) new URL(urlStr).openConnection();
        conn.setConnectTimeout(15000);
        conn.setReadTimeout(30000);
        long total = conn.getContentLengthLong();
        File out = new File(destPath);
        if (out.getParentFile() != null) out.getParentFile().mkdirs();
        try (InputStream in = conn.getInputStream(); FileOutputStream fos = new FileOutputStream(out)) {
          byte[] buf = new byte[16384];
          long done = 0;
          int lastPct = -1;
          int n;
          while ((n = in.read(buf)) != -1) {
            fos.write(buf, 0, n);
            done += n;
            if (total > 0) {
              int pct = (int) Math.min(100, (done * 100) / total);
              if (pct >= lastPct + 10 || pct == 100) {
                lastPct = pct;
                PuduBridge.event(EVENT_TRANSFER_PROGRESS, tag, "", pct, null);
              }
            }
          }
        }
        ok = true;
      } catch (Throwable t) {
        msg = t.getMessage() == null ? "download failed" : t.getMessage();
      }
      PuduBridge.event(EVENT_TRANSFER_DONE, tag, msg, ok ? 1 : 0, null);
    }).start();
  }

  static void uploadFile(int tag, String urlStr, String srcPath, String method) {
    new Thread(() -> {
      boolean ok = false;
      String msg = "";
      try {
        File src = new File(srcPath);
        HttpURLConnection conn = (HttpURLConnection) new URL(urlStr).openConnection();
        conn.setRequestMethod(method == null || method.isEmpty() ? "POST" : method);
        conn.setDoOutput(true);
        conn.setFixedLengthStreamingMode(src.length());
        try (FileInputStream fis = new FileInputStream(src); OutputStream os = conn.getOutputStream()) {
          byte[] buf = new byte[16384];
          int n;
          while ((n = fis.read(buf)) != -1) os.write(buf, 0, n);
        }
        int code = conn.getResponseCode();
        ok = code >= 200 && code < 300;
        msg = String.valueOf(code);
        if (ok) PuduBridge.event(EVENT_TRANSFER_PROGRESS, tag, "", 100, null);
      } catch (Throwable t) {
        msg = t.getMessage() == null ? "upload failed" : t.getMessage();
      }
      PuduBridge.event(EVENT_TRANSFER_DONE, tag, msg, ok ? 1 : 0, null);
    }).start();
  }

  private static SharedPreferences reminderPrefs(Activity activity) {
    return activity.getSharedPreferences("pudu_reminders", Context.MODE_PRIVATE);
  }

  static void remindersQuery(Activity activity, int tag, boolean includeCompleted) {
    StringBuilder sb = new StringBuilder();
    try {
      Map<String, ?> all = reminderPrefs(activity).getAll();
      for (Map.Entry<String, ?> e : all.entrySet()) {
        String val = String.valueOf(e.getValue());
        String[] parts = val.split("\t", -1);
        boolean done = parts.length > 2 && "1".equals(parts[2]);
        if (!includeCompleted && done) continue;
        if (sb.length() > 0) sb.append('\n');
        sb.append(e.getKey()).append('\t').append(val);
      }
    } catch (Throwable ignored) {}
    PuduBridge.event(EVENT_REMINDERS_LIST, tag, sb.toString(), 0, null);
  }

  static void remindersAdd(Activity activity, int tag, int dueSec, String title, String notes) {
    boolean ok = false;
    try {
      String id = UUID.randomUUID().toString();
      String row = (title == null ? "" : title) + "\t" + (notes == null ? "" : notes) + "\t0\t" + (dueSec & 0xffffffffL);
      ok = reminderPrefs(activity).edit().putString(id, row).commit();
    } catch (Throwable ignored) {}
    PuduBridge.event(EVENT_COMPLETED, tag, "", ok ? 1 : 0, null);
  }

  static void remindersComplete(Activity activity, int tag, boolean completed, String reminderId) {
    boolean ok = false;
    try {
      SharedPreferences sp = reminderPrefs(activity);
      String existing = sp.getString(reminderId, null);
      if (existing != null) {
        String[] p = existing.split("\t", -1);
        String t = p.length > 0 ? p[0] : "";
        String n = p.length > 1 ? p[1] : "";
        String d = p.length > 3 ? p[3] : "0";
        ok = sp.edit().putString(reminderId, t + "\t" + n + "\t" + (completed ? "1" : "0") + "\t" + d).commit();
      }
    } catch (Throwable ignored) {}
    PuduBridge.event(EVENT_COMPLETED, tag, "", ok ? 1 : 0, null);
  }
}
