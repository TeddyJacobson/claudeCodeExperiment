import 'package:shared_preferences/shared_preferences.dart';

/// Opens the device's key-value storage, or returns null if it can't be
/// opened.
///
/// Callers then fall back to unsaved defaults: a storage problem must never
/// stop the app from starting.
Future<SharedPreferences?> openDeviceStorage() async {
  try {
    return await SharedPreferences.getInstance();
  } catch (_) {
    return null;
  }
}
