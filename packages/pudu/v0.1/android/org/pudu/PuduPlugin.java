package org.pudu;

import android.app.Activity;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;

/** Public registry for external or app-local Android native plugins (opcode 209 / event 110). */
public final class PuduPlugin {
  private static final int EVENT_PLUGIN = 110;

  public interface Handler {
    void handle(Activity activity, int tag, String method, String payload);
  }

  private static final Map<String, Handler> registry = new ConcurrentHashMap<>();
  private static volatile boolean bootstrapped = false;

  private static void ensureBootstrapped() {
    if (bootstrapped) return;
    synchronized (PuduPlugin.class) {
      if (bootstrapped) return;
      bootstrapped = true;
      try {
        Class.forName("org.pudu.PuduPluginBootstrap").getDeclaredMethod("init").invoke(null);
      } catch (Throwable ignored) {}
    }
  }

  public static void register(String name, Handler handler) {
    if (name != null && handler != null) registry.put(name, handler);
  }

  public static void emit(int tag, boolean ok, String payload) {
    PuduBridge.event(EVENT_PLUGIN, tag, payload == null ? "" : payload, ok ? 1 : 0, null);
  }

  static void call(Activity activity, int tag, String plugin, String method, String payload) {
    ensureBootstrapped();
    Handler h = plugin == null ? null : registry.get(plugin);
    if (h != null) {
      h.handle(activity, tag, method == null ? "" : method, payload == null ? "" : payload);
      return;
    }
    emit(tag, false, "plugin not registered: " + (plugin == null ? "" : plugin));
  }
}
