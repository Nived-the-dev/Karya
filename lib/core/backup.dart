import 'dart:io';
import 'package:flutter/services.dart';

class BackupFiles {
  static const channel = MethodChannel('karya/backup');
  static Future<bool> save(String content) async {
    if (!Platform.isAndroid) throw UnsupportedError('File backup is currently available on Android.');
    return await channel.invokeMethod<bool>('export', {'content':content}) ?? false;
  }
  static Future<String?> open() async {
    if (!Platform.isAndroid) throw UnsupportedError('File restore is currently available on Android.');
    return channel.invokeMethod<String>('import');
  }
}
