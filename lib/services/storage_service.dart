import 'dart:io';
import 'dart:convert';
import 'package:path_provider/path_provider.dart';

class StorageService {
  static const String _tenantsFile = 'tenants.json';
  static const String _billsFile = 'bills.json';
  static const String _paymentsFile = 'payments.json'; // ADDED: Payment file constant
  static const String _settingsFile = 'settings.json';

  Future<File> _getFile(String fileName) async {
    final directory = await getApplicationDocumentsDirectory();
    return File('${directory.path}/$fileName');
  }

  Future<List<dynamic>> readData(String fileName) async {
    try {
      final file = await _getFile(fileName);
      if (await file.exists()) {
        final contents = await file.readAsString();
        return json.decode(contents);
      }
    } catch (e) {
      print('Error reading $fileName: $e');
    }
    return [];
  }

  Future<void> writeData(String fileName, List<dynamic> data) async {
    try {
      final file = await _getFile(fileName);
      await file.writeAsString(json.encode(data));
    } catch (e) {
      print('Error writing $fileName: $e');
    }
  }

  Future<Map<String, dynamic>> readSettings() async {
    try {
      final file = await _getFile(_settingsFile);
      if (await file.exists()) {
        final contents = await file.readAsString();
        return json.decode(contents);
      }
    } catch (e) {
      print('Error reading settings: $e');
    }
    return {
      'electricityRate': 5.5,
      'ownerName': 'Property Owner',
      'ownerPhone': '9999999999',
      'ownerUPI': 'owner@upi'
    };
  }

  Future<void> writeSettings(Map<String, dynamic> settings) async {
    try {
      final file = await _getFile(_settingsFile);
      await file.writeAsString(json.encode(settings));
    } catch (e) {
      print('Error writing settings: $e');
    }
  }

  // ADDED: Dedicated methods for payment operations
  Future<List<dynamic>> readPayments() async {
    return await readData(_paymentsFile);
  }

  Future<void> writePayments(List<dynamic> payments) async {
    await writeData(_paymentsFile, payments);
  }

  Future<String> getDataDirectory() async {
    final directory = await getApplicationDocumentsDirectory();
    return directory.path;
  }

  Future<bool> fileExists(String fileName) async {
    final file = await _getFile(fileName);
    return await file.exists();
  }

  Future<void> deleteFile(String fileName) async {
    try {
      final file = await _getFile(fileName);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (e) {
      print('Error deleting $fileName: $e');
    }
  }

  // ADDED: Method to get all file sizes for backup info
  Future<Map<String, int>> getFileSizes() async {
    final fileSizes = <String, int>{};
    final files = [_tenantsFile, _billsFile, _paymentsFile, _settingsFile];

    for (final fileName in files) {
      try {
        final file = await _getFile(fileName);
        if (await file.exists()) {
          final size = await file.length();
          fileSizes[fileName] = size;
        } else {
          fileSizes[fileName] = 0;
        }
      } catch (e) {
        print('Error getting size for $fileName: $e');
        fileSizes[fileName] = 0;
      }
    }

    return fileSizes;
  }

  // ADDED: Method to clear all data (for testing/reset)
  Future<void> clearAllData() async {
    final files = [_tenantsFile, _billsFile, _paymentsFile];
    for (final fileName in files) {
      await deleteFile(fileName);
    }
  }

  // ADDED: Method to backup all data to a single file
  Future<Map<String, dynamic>> createFullBackup() async {
    return {
      'tenants': await readData(_tenantsFile),
      'bills': await readData(_billsFile),
      'payments': await readData(_paymentsFile),
      'settings': await readSettings(),
      'backupDate': DateTime.now().toIso8601String(),
      'appVersion': '1.0.0',
    };
  }

  // ADDED: Method to restore from backup data
  Future<void> restoreFromBackup(Map<String, dynamic> backupData) async {
    if (backupData.containsKey('tenants')) {
      await writeData(_tenantsFile, backupData['tenants']);
    }
    if (backupData.containsKey('bills')) {
      await writeData(_billsFile, backupData['bills']);
    }
    if (backupData.containsKey('payments')) {
      await writeData(_paymentsFile, backupData['payments']);
    }
    if (backupData.containsKey('settings')) {
      await writeSettings(backupData['settings']);
    }
  }
}