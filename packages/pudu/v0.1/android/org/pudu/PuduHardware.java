package org.pudu;

import android.bluetooth.BluetoothAdapter;
import android.bluetooth.BluetoothManager;
import android.bluetooth.le.BluetoothLeScanner;
import android.bluetooth.le.ScanCallback;
import android.bluetooth.le.ScanFilter;
import android.bluetooth.le.ScanResult;
import android.bluetooth.le.ScanSettings;
import android.content.Context;
import android.content.Intent;
import android.content.pm.ShortcutInfo;
import android.content.pm.ShortcutManager;
import android.hardware.camera2.CameraAccessException;
import android.hardware.camera2.CameraCharacteristics;
import android.hardware.camera2.CameraManager;
import android.nfc.NdefMessage;
import android.nfc.NdefRecord;
import android.nfc.NfcAdapter;
import android.nfc.tech.Ndef;
import android.os.Build;
import android.os.Bundle;
import android.os.ParcelUuid;
import android.speech.RecognitionListener;
import android.speech.RecognizerIntent;
import android.speech.SpeechRecognizer;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;

/** Camera torch, dynamic app shortcuts, live speech-to-text,
 *  BLE peripheral scanner, and NFC NDEF reader. */
final class PuduHardware {
  static final int QUICK_ACTION = 93, SPEECH_RESULT = 94,
      BLE_DEVICE = 96, NFC_READ = 97;

  private static SpeechRecognizer stt;
  private static ScanCallback bleCallback;

  private PuduHardware() {}

  static void torch(boolean on, int levelPermille) {
    try {
      CameraManager cm = (CameraManager) PuduBridge.activity.getSystemService(Context.CAMERA_SERVICE);
      String[] cameras = cm == null ? new String[0] : cm.getCameraIdList();
      for (String id : cameras) {
        Boolean hasFlash = cm.getCameraCharacteristics(id).get(CameraCharacteristics.FLASH_INFO_AVAILABLE);
        if (Boolean.TRUE.equals(hasFlash)) {
          cm.setTorchMode(id, on && levelPermille > 0);
          return;
        }
      }
      if (on) PuduRefusal.send(PuduRefusal.TORCH, 0, "", PuduRefusal.UNSUPPORTED);
    } catch (CameraAccessException busy) {
      if (on) PuduRefusal.send(PuduRefusal.TORCH, 0, "", PuduRefusal.DECLINED);
    }
  }

  static void quickActions(String payload) {
    if (Build.VERSION.SDK_INT < 25) return;
    ShortcutManager sm = PuduBridge.activity.getSystemService(ShortcutManager.class);
    if (sm == null) return;
    if (payload == null || payload.isEmpty()) {
      sm.removeAllDynamicShortcuts();
      return;
    }
    List<ShortcutInfo> items = new ArrayList<>();
    for (String line : payload.split("\n")) {
      String[] parts = line.split("\t", -1);
      if (parts.length < 2 || parts[0].isEmpty()) continue;
      Intent launch = new Intent(PuduBridge.activity, PuduActivity.class)
          .setAction(Intent.ACTION_VIEW)
          .putExtra("org.pudu.quick_action", parts[0]);
      ShortcutInfo.Builder b = new ShortcutInfo.Builder(PuduBridge.activity, parts[0])
          .setShortLabel(parts[1])
          .setIntent(launch);
      if (parts.length >= 3 && !parts[2].isEmpty()) b.setLongLabel(parts[2]);
      items.add(b.build());
    }
    sm.setDynamicShortcuts(items);
  }

  static void speechListen(int tag, boolean active, String locale) {
    if (stt != null) {
      stt.destroy();
      stt = null;
    }
    if (!active) return;
    if (!SpeechRecognizer.isRecognitionAvailable(PuduBridge.activity)) {
      PuduBridge.event(SPEECH_RESULT, tag, "", 1, null);
      return;
    }
    stt = SpeechRecognizer.createSpeechRecognizer(PuduBridge.activity);
    stt.setRecognitionListener(new RecognitionListener() {
      @Override public void onReadyForSpeech(Bundle params) {}
      @Override public void onBeginningOfSpeech() {}
      @Override public void onRmsChanged(float rmsdB) {}
      @Override public void onBufferReceived(byte[] buffer) {}
      @Override public void onEndOfSpeech() {}
      @Override public void onError(int error) { PuduBridge.event(SPEECH_RESULT, tag, "", 1, null); }
      @Override public void onResults(Bundle results) {
        ArrayList<String> list = results.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION);
        String text = (list != null && !list.isEmpty()) ? list.get(0) : "";
        PuduBridge.event(SPEECH_RESULT, tag, text, 1, null);
      }
      @Override public void onPartialResults(Bundle partial) {
        ArrayList<String> list = partial.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION);
        if (list != null && !list.isEmpty()) PuduBridge.event(SPEECH_RESULT, tag, list.get(0), 0, null);
      }
      @Override public void onEvent(int eventType, Bundle params) {}
    });
    Intent intent = new Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH)
        .putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
        .putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, true);
    if (locale != null && !locale.isEmpty()) intent.putExtra(RecognizerIntent.EXTRA_LANGUAGE, locale);
    stt.startListening(intent);
  }

  static void bleScan(boolean active, String serviceUuid) {
    try {
      BluetoothManager bm = (BluetoothManager) PuduBridge.activity.getSystemService(Context.BLUETOOTH_SERVICE);
      BluetoothAdapter adapter = bm != null ? bm.getAdapter() : null;
      BluetoothLeScanner scanner = adapter != null ? adapter.getBluetoothLeScanner() : null;
      if (scanner == null) {
        if (active) PuduRefusal.send(PuduRefusal.BLUETOOTH, 0, serviceUuid,
            adapter == null ? PuduRefusal.UNSUPPORTED : PuduRefusal.DECLINED);
        return;
      }
      if (bleCallback != null) {
        scanner.stopScan(bleCallback);
        bleCallback = null;
      }
      if (!active) return;
      bleCallback = new ScanCallback() {
        @Override public void onScanResult(int callbackType, ScanResult result) {
          String addr = result.getDevice() != null ? result.getDevice().getAddress() : "";
          String name = result.getScanRecord() != null && result.getScanRecord().getDeviceName() != null
              ? result.getScanRecord().getDeviceName() : "";
          PuduBridge.event(BLE_DEVICE, 0, addr + "\t" + name, result.getRssi(), null);
        }
        @Override public void onScanFailed(int code) {
          if (code == SCAN_FAILED_ALREADY_STARTED) return;
          PuduRefusal.send(PuduRefusal.BLUETOOTH, 0, serviceUuid,
              code == SCAN_FAILED_FEATURE_UNSUPPORTED ? PuduRefusal.UNSUPPORTED : PuduRefusal.DECLINED);
        }
      };
      List<ScanFilter> filters = (serviceUuid != null && !serviceUuid.isEmpty())
          ? Collections.singletonList(new ScanFilter.Builder().setServiceUuid(ParcelUuid.fromString(serviceUuid)).build())
          : Collections.emptyList();
      scanner.startScan(filters, new ScanSettings.Builder().build(), bleCallback);
    } catch (SecurityException refused) {
      bleCallback = null;
      if (active) PuduRefusal.send(PuduRefusal.BLUETOOTH, 0, serviceUuid, PuduRefusal.NOT_ALLOWED);
    } catch (IllegalArgumentException refused) {
      bleCallback = null;
      if (active) PuduRefusal.send(PuduRefusal.BLUETOOTH, 0, serviceUuid, PuduRefusal.DECLINED);
    }
  }

  static void nfcScan(int tag, String prompt) {
    NfcAdapter adapter = NfcAdapter.getDefaultAdapter(PuduBridge.activity);
    if (adapter == null || !adapter.isEnabled()) {
      PuduBridge.event(NFC_READ, tag, "", 0, null);
      return;
    }
    adapter.enableReaderMode(PuduBridge.activity, nfcTag -> {
      String payload = "";
      boolean ok = false;
      try {
        Ndef ndef = Ndef.get(nfcTag);
        if (ndef != null) {
          ndef.connect();
          NdefMessage msg = ndef.getNdefMessage();
          if (msg != null) {
            StringBuilder sb = new StringBuilder();
            for (NdefRecord rec : msg.getRecords()) {
              String s = new String(rec.getPayload(), StandardCharsets.UTF_8);
              if (!s.isEmpty()) {
                if (sb.length() > 0) sb.append('\n');
                sb.append(s);
              }
            }
            payload = sb.toString();
            ok = true;
          }
          ndef.close();
        }
      } catch (Throwable ignored) {}
      final String out = payload;
      final int detail = ok ? 1 : 0;
      PuduBridge.activity.runOnUiThread(() -> {
        adapter.disableReaderMode(PuduBridge.activity);
        PuduBridge.event(NFC_READ, tag, out, detail, null);
      });
    }, NfcAdapter.FLAG_READER_NFC_A | NfcAdapter.FLAG_READER_NFC_B | NfcAdapter.FLAG_READER_NFC_F | NfcAdapter.FLAG_READER_NFC_V, null);
  }
}
