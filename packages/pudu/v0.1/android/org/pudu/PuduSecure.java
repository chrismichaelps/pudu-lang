package org.pudu;

import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.os.BatteryManager;
import android.os.Build;
import android.os.PowerManager;
import android.security.keystore.KeyGenParameterSpec;
import android.security.keystore.KeyProperties;
import android.util.Base64;
import java.nio.charset.StandardCharsets;
import java.security.KeyStore;
import javax.crypto.Cipher;
import javax.crypto.KeyGenerator;
import javax.crypto.SecretKey;
import javax.crypto.spec.GCMParameterSpec;

/** Hardware-backed AndroidKeyStore AES-256-GCM secret storage, live battery/thermal
 *  telemetry, and native document/media picker for Std.Mobile.Secure. */
final class PuduSecure {
  static final int KEYCHAIN_VALUE = 72, POWER_STATE = 73, MEDIA_PICKED = 74;
  static final int KEYCHAIN_GET = 0, KEYCHAIN_SET = 1, KEYCHAIN_DELETE = 2;
  static final int MEDIA_IMAGE = 0, MEDIA_VIDEO = 1, MEDIA_DOCUMENT = 2;
  private static final String KEY_ALIAS = "pudu_secure_aes_key";
  private static final String PREFS_NAME = "pudu_secure_vault";

  private PuduSecure() {}

  private static SecretKey secretKey() throws Exception {
    KeyStore ks = KeyStore.getInstance("AndroidKeyStore");
    ks.load(null);
    if (ks.containsAlias(KEY_ALIAS)) {
      return ((KeyStore.SecretKeyEntry) ks.getEntry(KEY_ALIAS, null)).getSecretKey();
    }
    KeyGenerator gen = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore");
    KeyGenParameterSpec spec = new KeyGenParameterSpec.Builder(
        KEY_ALIAS, KeyProperties.PURPOSE_ENCRYPT | KeyProperties.PURPOSE_DECRYPT)
        .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
        .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
        .setKeySize(256)
        .build();
    gen.init(spec);
    return gen.generateKey();
  }

  static void keychain(int tag, int op, String service, String account, String secret) {
    SharedPreferences prefs = PuduBridge.activity.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE);
    String storageKey = (service == null ? "" : service) + ":" + (account == null ? "" : account);
    try {
      if (op == KEYCHAIN_GET) {
        String encoded = prefs.getString(storageKey, null);
        if (encoded == null) {
          PuduBridge.event(KEYCHAIN_VALUE, tag, "", 0, null);
          return;
        }
        byte[] blob = Base64.decode(encoded, Base64.NO_WRAP);
        if (blob.length < 13) {
          PuduBridge.event(KEYCHAIN_VALUE, tag, "", 0, null);
          return;
        }
        Cipher cipher = Cipher.getInstance("AES/GCM/NoPadding");
        cipher.init(Cipher.DECRYPT_MODE, secretKey(), new GCMParameterSpec(128, blob, 0, 12));
        byte[] plain = cipher.doFinal(blob, 12, blob.length - 12);
        PuduBridge.event(KEYCHAIN_VALUE, tag, new String(plain, StandardCharsets.UTF_8), 1, null);
        return;
      }
      if (op == KEYCHAIN_SET) {
        Cipher cipher = Cipher.getInstance("AES/GCM/NoPadding");
        cipher.init(Cipher.ENCRYPT_MODE, secretKey());
        byte[] iv = cipher.getIV();
        byte[] ct = cipher.doFinal((secret == null ? "" : secret).getBytes(StandardCharsets.UTF_8));
        byte[] blob = new byte[iv.length + ct.length];
        System.arraycopy(iv, 0, blob, 0, iv.length);
        System.arraycopy(ct, 0, blob, iv.length, ct.length);
        prefs.edit().putString(storageKey, Base64.encodeToString(blob, Base64.NO_WRAP)).apply();
        PuduBridge.event(KEYCHAIN_VALUE, tag, "", 1, null);
        return;
      }
      if (op == KEYCHAIN_DELETE) {
        prefs.edit().remove(storageKey).apply();
        PuduBridge.event(KEYCHAIN_VALUE, tag, "", 1, null);
        return;
      }
    } catch (Exception ignored) {
    }
    PuduBridge.event(KEYCHAIN_VALUE, tag, "", 0, null);
  }

  static void powerQuery(int tag) {
    BatteryManager bm = (BatteryManager) PuduBridge.activity.getSystemService(Context.BATTERY_SERVICE);
    PowerManager pm = (PowerManager) PuduBridge.activity.getSystemService(Context.POWER_SERVICE);
    int percent = bm != null ? bm.getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY) : -1;
    boolean charging = bm != null && bm.isCharging();
    boolean lowPower = pm != null && pm.isPowerSaveMode();
    int thermal = 0;
    if (pm != null && Build.VERSION.SDK_INT >= 29) {
      int st = pm.getCurrentThermalStatus();
      if (st >= PowerManager.THERMAL_STATUS_CRITICAL) thermal = 3;
      else if (st >= PowerManager.THERMAL_STATUS_SEVERE) thermal = 2;
      else if (st >= PowerManager.THERMAL_STATUS_MODERATE) thermal = 1;
    }
    int flags = (charging ? 1 : 0) | (lowPower ? 2 : 0) | ((thermal & 3) << 2);
    PuduBridge.event(POWER_STATE, tag, null, flags, new int[]{percent});
  }

  static void mediaPick(int tag, int kind) {
    String mime = kind == MEDIA_VIDEO ? "video/*" : (kind == MEDIA_DOCUMENT ? "*/*" : "image/*");
    try {
      Intent intent = new Intent(Intent.ACTION_OPEN_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE).setType(mime);
      PuduBridge.activity.startActivity(intent);
      PuduBridge.event(MEDIA_PICKED, tag, mime, 1, null);
    } catch (Exception ignored) {
      PuduBridge.event(MEDIA_PICKED, tag, "", 0, null);
    }
  }
}
