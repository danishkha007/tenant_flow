import 'dart:io';
import 'dart:convert';
import 'package:path_provider/path_provider.dart';

class StorageService {
  static const String _tenantsFile = 'tenants.json';
  static const String _billsFile = 'bills.json';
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
}