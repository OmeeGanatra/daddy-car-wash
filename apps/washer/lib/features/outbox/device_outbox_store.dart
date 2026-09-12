import 'dart:io';

import 'package:dcw_data/dcw_data.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The outbox as it survives an app restart on a real device.
///
/// The queue itself is a single preferences string — it is small, and it is
/// rewritten on every change, so a file per entry would be churn for nothing.
/// Photograph bytes are megabytes and go to the application support directory
/// instead, which is excluded from iCloud backup and not visible to the user's
/// photo library.
class DeviceOutboxStore implements OutboxStore {
  DeviceOutboxStore(this._prefs, this._blobDir);

  /// Opens the store, creating the blob directory if this is a first run.
  static Future<DeviceOutboxStore> open() async {
    final prefs = await SharedPreferences.getInstance();
    final support = await getApplicationSupportDirectory();
    final dir = Directory('${support.path}/outbox');
    if (!dir.existsSync()) await dir.create(recursive: true);
    return DeviceOutboxStore(prefs, dir);
  }

  static const _key = 'washer.outbox.v1';

  final SharedPreferences _prefs;
  final Directory _blobDir;

  @override
  Future<List<OutboxEntry>> load() async =>
      decodeOutbox(_prefs.getString(_key));

  @override
  Future<void> save(List<OutboxEntry> entries) async {
    await _prefs.setString(_key, encodeOutbox(entries));
  }

  File _file(String handle) => File('${_blobDir.path}/$handle.jpg');

  @override
  Future<String> stashBytes(String id, List<int> bytes) async {
    await _file(id).writeAsBytes(bytes, flush: true);
    return id;
  }

  @override
  Future<List<int>?> readBytes(String handle) async {
    final file = _file(handle);
    // A missing file is the normal case after the OS reclaims storage, not an
    // error. The outbox dead-letters the entry rather than retrying forever.
    return file.existsSync() ? file.readAsBytes() : null;
  }

  @override
  Future<void> discardBytes(String handle) async {
    final file = _file(handle);
    if (file.existsSync()) await file.delete();
  }
}
