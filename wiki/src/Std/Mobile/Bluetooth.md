# Std.Mobile.Bluetooth

- Mirror: `packages/pudu/v0.1/lib/Std/Mobile/Bluetooth.pudu`
- Layer: Mobile Hardware Services (depends on `Std.Mobile.Stream`)

## Purpose

Scans for nearby Bluetooth Low Energy (BLE) peripherals using `CoreBluetooth` (`CBCentralManager`) on iOS and `BluetoothLeScanner` on Android over `BLE_SCAN = 185` / `View.BleDevice = 96`.

## Grill Log

- **Q:** How are peripheral fields delivered in `View.BleDevice(rssi, payload)`?
  **A:** Resolved. `rssi` is the signed signal strength in dBm and `payload` is tab-separated `"id\tname"`.

## Referenced by

[[src/Std/_MOC]]
