package org.pudu;

import android.app.Activity;
import android.content.Intent;
import android.view.View;
import android.view.ViewGroup;
import android.widget.FrameLayout;
import java.util.List;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.CopyOnWriteArrayList;

/** Agnostic public runtime for external or app-local Android native plugins (API v1):
 *  - Async command/event bus (opcode 209 / event 110)
 *  - Activity result, permission result, new intent, and lifecycle hooks
 *  - Custom native View registry (kind 25 / opcode 210) */
public final class PuduPlugin {
  public static final int API_VERSION = 1;
  private static final int EVENT_PLUGIN = 110;
  private static final int TAG_INNER_VIEW = 0x50554401;
  private static final int TAG_VIEW_FACTORY = 0x50554402;

  public interface Handler {
    void handle(Activity activity, int tag, String method, String payload);
  }

  public interface ActivityResultListener {
    boolean onActivityResult(Activity activity, int requestCode, int resultCode, Intent data);
  }

  public interface PermissionResultListener {
    boolean onRequestPermissionsResult(Activity activity, int requestCode, String[] permissions, int[] grantResults);
  }

  public interface NewIntentListener {
    boolean onNewIntent(Activity activity, Intent intent);
  }

  public interface LifecycleListener {
    void onLifecycle(Activity activity, int state);
  }

  public interface ViewFactory {
    View create(Activity activity, String initialProps);
    default void update(View view, String key, String value) {}
    default void destroy(View view) {}
  }

  private static final Map<String, Handler> registry = new ConcurrentHashMap<>();
  private static final Map<String, ViewFactory> viewRegistry = new ConcurrentHashMap<>();
  private static final List<ActivityResultListener> activityResultListeners = new CopyOnWriteArrayList<>();
  private static final List<PermissionResultListener> permissionListeners = new CopyOnWriteArrayList<>();
  private static final List<NewIntentListener> intentListeners = new CopyOnWriteArrayList<>();
  private static final List<LifecycleListener> lifecycleListeners = new CopyOnWriteArrayList<>();
  private static volatile boolean bootstrapped = false;

  static void ensureBootstrapped() {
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
    if (name == null || handler == null) return;
    if (registry.put(name, handler) != null) {
      System.err.println("pudu: warning: plugin '" + name + "' registered more than once; replacing handler");
    }
  }

  public static void registerView(String typeName, ViewFactory factory) {
    if (typeName != null && factory != null) viewRegistry.put(typeName, factory);
  }

  public static void onActivityResult(ActivityResultListener listener) {
    if (listener != null) activityResultListeners.add(listener);
  }

  public static void onPermissionResult(PermissionResultListener listener) {
    if (listener != null) permissionListeners.add(listener);
  }

  public static void onNewIntent(NewIntentListener listener) {
    if (listener != null) intentListeners.add(listener);
  }

  public static void onLifecycle(LifecycleListener listener) {
    if (listener != null) lifecycleListeners.add(listener);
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

  static FrameLayout createHostContainer(Activity activity) {
    FrameLayout host = new FrameLayout(activity);
    host.addOnAttachStateChangeListener(new View.OnAttachStateChangeListener() {
      @Override public void onViewAttachedToWindow(View v) {}
      @Override public void onViewDetachedFromWindow(View v) {
        Object inner = v.getTag(TAG_INNER_VIEW);
        Object factory = v.getTag(TAG_VIEW_FACTORY);
        if (inner instanceof View && factory instanceof ViewFactory) {
          ((ViewFactory) factory).destroy((View) inner);
        }
      }
    });
    return host;
  }

  static void customProp(Activity activity, View host, String typeName, String key, String value) {
    ensureBootstrapped();
    if (!(host instanceof FrameLayout) || typeName == null || key == null) return;
    ViewFactory factory = viewRegistry.get(typeName);
    if (factory == null) return;
    FrameLayout container = (FrameLayout) host;
    Object existing = container.getTag(TAG_INNER_VIEW);
    if (existing == null && "__type__".equals(key)) {
      View inner = factory.create(activity, value == null ? "" : value);
      if (inner == null) return;
      container.removeAllViews();
      container.addView(inner, new FrameLayout.LayoutParams(
          ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT));
      container.setTag(TAG_INNER_VIEW, inner);
      container.setTag(TAG_VIEW_FACTORY, factory);
      return;
    }
    if (existing instanceof View && !"__type__".equals(key)) {
      factory.update((View) existing, key, value == null ? "" : value);
    }
  }

  static void dispatchActivityResult(Activity activity, int requestCode, int resultCode, Intent data) {
    ensureBootstrapped();
    for (ActivityResultListener l : activityResultListeners) {
      if (l.onActivityResult(activity, requestCode, resultCode, data)) return;
    }
  }

  static void dispatchPermissionResult(Activity activity, int requestCode, String[] permissions, int[] grantResults) {
    ensureBootstrapped();
    for (PermissionResultListener l : permissionListeners) {
      if (l.onRequestPermissionsResult(activity, requestCode, permissions, grantResults)) return;
    }
  }

  static void dispatchNewIntent(Activity activity, Intent intent) {
    ensureBootstrapped();
    for (NewIntentListener l : intentListeners) {
      if (l.onNewIntent(activity, intent)) return;
    }
  }

  static void dispatchLifecycle(Activity activity, int state) {
    if (!bootstrapped) return;
    for (LifecycleListener l : lifecycleListeners) {
      l.onLifecycle(activity, state);
    }
  }
}
