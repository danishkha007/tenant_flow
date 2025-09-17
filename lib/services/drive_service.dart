import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:flutter/foundation.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:http/http.dart' as http;
import '../services/auth_service.dart';
import '../services/storage_service.dart';

// Custom HTTP Client for Google Drive API
class GoogleAuthClient extends http.BaseClient {
  final Map<String, String> _headers;
  final http.Client _client = http.Client();

  GoogleAuthClient(this._headers);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    request.headers.addAll(_headers);
    return _client.send(request);
  }

  @override
  void close() {
    _client.close();
  }
}

class DriveService extends ChangeNotifier {
  drive.DriveApi? _driveApi;
  final AuthService _authService;
  final StorageService _storageService = StorageService();
  bool _isLoading = false;
  String? _lastSyncTime;
  String? _errorMessage;
  bool _autoSyncEnabled = false;

  // Constants
  static const String BACKUP_FILE_NAME = 'TenantFlow_Backup.json';
  static const String APP_FOLDER_NAME = 'TenantFlow';

  // Getters
  bool get isLoading => _isLoading;
  String? get lastSyncTime => _lastSyncTime;
  String? get errorMessage => _errorMessage;
  bool get autoSyncEnabled => _autoSyncEnabled;
  bool get isConnected => _driveApi != null;

  DriveService(this._authService) {
    _loadSettings();
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _setError(String? error) {
    _errorMessage = error;
    print('DriveService Error: $error');
    notifyListeners();
  }

  Future<void> _loadSettings() async {
    try {
      final settings = await _storageService.readSettings();
      _lastSyncTime = settings['lastSyncTime'];
      _autoSyncEnabled = settings['autoSyncEnabled'] ?? false;
      notifyListeners();
    } catch (e) {
      print('Error loading drive settings: $e');
    }
  }

  Future<void> _saveSettings() async {
    try {
      final settings = await _storageService.readSettings();
      settings['lastSyncTime'] = _lastSyncTime;
      settings['autoSyncEnabled'] = _autoSyncEnabled;
      await _storageService.writeSettings(settings);
    } catch (e) {
      print('Error saving drive settings: $e');
    }
  }

  // Initialize Drive API with proper authentication
  Future<bool> _initializeDriveApi({bool forceRefresh = false}) async {
    try {
      if (!_authService.isAuthenticated) {
        throw Exception('User not authenticated. Please sign in first.');
      }

      print('Initializing Drive API...');

      // Get auth headers from AuthService
      final authHeaders = await _authService.getAuthHeaders();
      if (authHeaders == null) {
        throw Exception('Failed to get authentication headers');
      }

      print('Got auth headers successfully');

      // Create authenticated client
      final authClient = GoogleAuthClient(authHeaders);
      _driveApi = drive.DriveApi(authClient);

      // Test the API connection
      try {
        final about = await _driveApi!.about.get($fields: 'user');
        print('Drive API connected successfully for user: ${about.user?.displayName}');
      } catch (e) {
        print('Drive API test failed: $e');
        throw Exception('Drive API connection test failed: $e');
      }

      notifyListeners();
      return true;
    } catch (e) {
      print('Error initializing Drive API: $e');
      _setError('Failed to connect to Google Drive: ${e.toString()}');
      _driveApi = null;
      return false;
    }
  }

  Future<bool> _checkConnectivity() async {
    final connectivityResult = await Connectivity().checkConnectivity();
    return connectivityResult != ConnectivityResult.none;
  }

  // Find or create app folder in user's Drive
  Future<String?> _getOrCreateAppFolder() async {
    try {
      print('Looking for app folder: $APP_FOLDER_NAME');

      // Search for existing folder
      final folderList = await _driveApi!.files.list(
        q: "name='$APP_FOLDER_NAME' and mimeType='application/vnd.google-apps.folder' and trashed=false",
        $fields: 'files(id,name)',
      );

      if (folderList.files != null && folderList.files!.isNotEmpty) {
        final folderId = folderList.files!.first.id!;
        print('Found existing app folder: $folderId');
        return folderId;
      }

      print('Creating new app folder...');

      // Create new folder
      final folderMetadata = drive.File()
        ..name = APP_FOLDER_NAME
        ..mimeType = 'application/vnd.google-apps.folder'
        ..description = 'TenantFlow App Data Folder';

      final createdFolder = await _driveApi!.files.create(folderMetadata);
      print('Created app folder: ${createdFolder.id}');
      return createdFolder.id;
    } catch (e) {
      print('Error getting/creating app folder: $e');
      return null;
    }
  }

  // Find file in specific folder
  Future<drive.File?> _findFileInFolder(String fileName, String folderId) async {
    try {
      print('Searching for file: $fileName in folder: $folderId');

      final fileList = await _driveApi!.files.list(
        q: "name='$fileName' and '$folderId' in parents and trashed=false",
        $fields: 'files(id,name,size,modifiedTime,description)',
      );

      if (fileList.files != null && fileList.files!.isNotEmpty) {
        final file = fileList.files!.first;
        print('File found: ${file.name} (ID: ${file.id})');
        return file;
      }

      print('No file found with name: $fileName');
      return null;
    } catch (e) {
      print('Error finding file: $e');
      return null;
    }
  }

  // FIXED: Backup all data to Google Drive including payments
  Future<bool> backupToGoogleDrive() async {
    try {
      _setLoading(true);
      _setError(null);
      print('Starting backup process...');

      // Check connectivity
      if (!await _checkConnectivity()) {
        _setError('No internet connection');
        return false;
      }

      // Initialize Drive API with retry logic
      if (_driveApi == null) {
        final initialized = await _initializeDriveApi();
        if (!initialized) {
          return false;
        }
      }

      // Get or create app folder
      final folderId = await _getOrCreateAppFolder();
      if (folderId == null) {
        _setError('Failed to access Google Drive folder');
        return false;
      }

      // FIXED: Create backup data including payments
      print('Preparing backup data...');
      final backupData = {
        'tenants': await _storageService.readData('tenants.json'),
        'bills': await _storageService.readData('bills.json'),
        'payments': await _storageService.readData('payments.json'), // ADDED: Payment data
        'settings': await _storageService.readSettings(),
        'backupDate': DateTime.now().toIso8601String(),
        'appVersion': '1.0.0',
      };

      // Convert to JSON and upload
      final jsonString = jsonEncode(backupData);
      final jsonBytes = utf8.encode(jsonString);

      print('Backup data size: ${jsonBytes.length} bytes');
      print('Tenants count: ${(backupData['tenants'] as List).length}');
      print('Bills count: ${(backupData['bills'] as List).length}');
      print('Payments count: ${(backupData['payments'] as List).length}'); // ADDED: Payment count

      // Check if backup file already exists
      final existingFile = await _findFileInFolder(BACKUP_FILE_NAME, folderId);
      final media = drive.Media(
        Stream.fromIterable([jsonBytes]),
        jsonBytes.length,
      );

      if (existingFile != null) {
        print('Updating existing backup file: ${existingFile.id}');

        // For updates, create file metadata WITHOUT parents field
        final updateMetadata = drive.File()
          ..name = BACKUP_FILE_NAME
          ..description = 'TenantFlow backup updated on ${DateTime.now().toLocal().toString()}';

        try {
          await _driveApi!.files.update(
            updateMetadata,
            existingFile.id!,
            uploadMedia: media,
          );
          print('Successfully updated existing backup file');
        } catch (updateError) {
          print('Update failed with error: $updateError');

          // If update fails, try to handle auth issues
          if (updateError.toString().contains('401') || updateError.toString().contains('403')) {
            print('Auth error detected, reinitializing Drive API...');
            final reinitialized = await _initializeDriveApi(forceRefresh: true);
            if (reinitialized) {
              // Retry the update with fresh auth
              await _driveApi!.files.update(
                updateMetadata,
                existingFile.id!,
                uploadMedia: drive.Media(
                  Stream.fromIterable([jsonBytes]),
                  jsonBytes.length,
                ),
              );
              print('Update successful after auth refresh');
            } else {
              throw Exception('Failed to refresh authentication');
            }
          } else {
            throw updateError;
          }
        }
      } else {
        print('Creating new backup file...');

        // For new files, include parents field
        final createMetadata = drive.File()
          ..name = BACKUP_FILE_NAME
          ..description = 'TenantFlow backup created on ${DateTime.now().toLocal().toString()}'
          ..parents = [folderId];

        await _driveApi!.files.create(
          createMetadata,
          uploadMedia: media,
        );
        print('Successfully created new backup file');
      }

      _lastSyncTime = DateTime.now().toIso8601String();
      await _saveSettings();
      print('Backup completed successfully at $_lastSyncTime');
      return true;
    } catch (e) {
      print('Backup error: $e');
      String errorMessage = _getDetailedErrorMessage(e.toString());
      _setError(errorMessage);
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // FIXED: Restore data from Google Drive including payments
  Future<bool> restoreFromGoogleDrive() async {
    try {
      _setLoading(true);
      _setError(null);
      print('Starting restore process...');

      // Check connectivity
      if (!await _checkConnectivity()) {
        _setError('No internet connection');
        return false;
      }

      // Initialize Drive API
      if (_driveApi == null) {
        final initialized = await _initializeDriveApi();
        if (!initialized) {
          return false;
        }
      }

      // Find backup file
      final folderId = await _getOrCreateAppFolder();
      drive.File? backupFile;
      if (folderId != null) {
        backupFile = await _findFileInFolder(BACKUP_FILE_NAME, folderId);
      }

      if (backupFile == null) {
        _setError('No backup found on Google Drive. Please create a backup first.');
        return false;
      }

      print('Found backup file: ${backupFile.id} - ${backupFile.name}');

      // Download file content
      final media = await _driveApi!.files.get(
        backupFile.id!,
        downloadOptions: drive.DownloadOptions.fullMedia,
      ) as drive.Media;

      final dataBytes = <int>[];
      await for (final chunk in media.stream) {
        dataBytes.addAll(chunk);
      }

      final jsonString = utf8.decode(dataBytes);
      print('Downloaded backup data size: ${dataBytes.length} bytes');

      final backupData = jsonDecode(jsonString) as Map<String, dynamic>;

      // Validate backup data
      if (!_validateBackupData(backupData)) {
        _setError('Invalid backup data format');
        return false;
      }

      // FIXED: Restore data including payments
      await _storageService.writeData('tenants.json', backupData['tenants'] ?? []);
      await _storageService.writeData('bills.json', backupData['bills'] ?? []);
      await _storageService.writeData('payments.json', backupData['payments'] ?? []); // ADDED: Restore payments

      // Merge settings carefully
      final currentSettings = await _storageService.readSettings();
      final backupSettings = Map<String, dynamic>.from(backupData['settings'] ?? {});

      // Keep current sync settings
      backupSettings['lastSyncTime'] = _lastSyncTime;
      backupSettings['autoSyncEnabled'] = _autoSyncEnabled;

      final mergedSettings = {...currentSettings, ...backupSettings};
      await _storageService.writeSettings(mergedSettings);

      print('Data restored successfully from Google Drive');
      print('Restored payments count: ${(backupData['payments'] as List).length}'); // ADDED: Log payment count
      return true;
    } catch (e) {
      print('Restore error: $e');
      _setError('Restore failed: ${e.toString()}');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // FIXED: Validate backup data structure including payments
  bool _validateBackupData(Map<String, dynamic> data) {
    try {
      final requiredKeys = ['tenants', 'bills', 'payments', 'settings', 'backupDate']; // ADDED: payments key
      for (final key in requiredKeys) {
        if (!data.containsKey(key)) {
          print('Backup validation failed: Missing key $key');
          return false;
        }
      }

      if (data['tenants'] is! List) {
        print('Backup validation failed: tenants is not a list');
        return false;
      }

      if (data['bills'] is! List) {
        print('Backup validation failed: bills is not a list');
        return false;
      }

      // ADDED: Validate payments data
      if (data['payments'] is! List) {
        print('Backup validation failed: payments is not a list');
        return false;
      }

      if (data['settings'] is! Map) {
        print('Backup validation failed: settings is not a map');
        return false;
      }

      return true;
    } catch (e) {
      print('Error validating backup data: $e');
      return false;
    }
  }

  // Auto sync if enabled
  Future<void> autoSync() async {
    if (!_autoSyncEnabled || !_authService.isAuthenticated) {
      return;
    }

    // Check if it's time to sync (once a day)
    if (_lastSyncTime != null) {
      final lastSync = DateTime.parse(_lastSyncTime!);
      final difference = DateTime.now().difference(lastSync);
      if (difference.inHours < 24) {
        return; // Too soon to sync again
      }
    }

    print('Starting auto sync...');
    await backupToGoogleDrive();
  }

  // Get detailed error message based on error type
  String _getDetailedErrorMessage(String error) {
    if (error.contains('403')) {
      return 'Permission denied. Make sure Google Drive API is enabled and you have proper permissions.';
    } else if (error.contains('401')) {
      return 'Authentication failed. Please sign out and sign in again.';
    } else if (error.contains('404')) {
      return 'Google Drive API not accessible. Check your internet connection.';
    } else if (error.contains('429')) {
      return 'Too many requests. Please try again later.';
    } else if (error.contains('storage')) {
      return 'Google Drive storage limit exceeded. Please free up space.';
    } else {
      return 'Backup failed: $error';
    }
  }

  void toggleAutoSync(bool enabled) {
    _autoSyncEnabled = enabled;
    _saveSettings();
    notifyListeners();
  }

  void clearError() {
    _setError(null);
  }

  @override
  void dispose() {
    _driveApi = null;
    super.dispose();
  }
}