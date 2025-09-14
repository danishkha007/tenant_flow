import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/storage_service.dart';
import '../services/auth_service.dart';
import '../services/drive_service.dart';
import '../services/notification_service.dart';
import '../screens/templates/templates.dart';
import '../screens/login_screen.dart';

class SettingsScreen extends StatefulWidget {
  @override
  _SettingsScreenState createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _ownerNameController = TextEditingController();
  final _ownerPhoneController = TextEditingController();
  final _ownerUPIController = TextEditingController();
  final _electricityRateController = TextEditingController();
  final StorageService _storageService = StorageService();
  bool _isLoading = false;
  bool _hasChanges = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
    _addListeners();
  }

  void _addListeners() {
    _ownerNameController.addListener(_onSettingsChanged);
    _ownerPhoneController.addListener(_onSettingsChanged);
    _ownerUPIController.addListener(_onSettingsChanged);
    _electricityRateController.addListener(_onSettingsChanged);
  }

  void _onSettingsChanged() {
    if (!_hasChanges) {
      setState(() {
        _hasChanges = true;
      });
    }
  }

  Future<void> _loadSettings() async {
    setState(() {
      _isLoading = true;
    });
    try {
      final settings = await _storageService.readSettings();
      setState(() {
        _ownerNameController.text = settings['ownerName'] ?? 'Property Owner';
        _ownerPhoneController.text = settings['ownerPhone'] ?? '9999999999';
        _ownerUPIController.text = settings['ownerUPI'] ?? 'owner@upi';
        _electricityRateController.text = (settings['electricityRate'] ?? 5.5).toString();
        _hasChanges = false;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error loading settings: $e')),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        actions: [
          if (_hasChanges)
            LoadingButton(
              text: 'Save',
              loadingText: 'Saving...',
              isLoading: _isLoading,
              icon: Icons.save,
              onPressed: _saveSettings,
            ),
        ],
      ),
      body: _isLoading && !_hasChanges
          ? const Center(child: CircularProgressIndicator())
          : Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildAccountSection(),
            const SizedBox(height: 16),
            _buildOwnerInfoSection(),
            const SizedBox(height: 16),
            _buildBillingSettingsSection(),
            const SizedBox(height: 16),
            _buildBackupSyncSection(),
            const SizedBox(height: 16),
            _buildNotificationSection(),
            const SizedBox(height: 16),
            _buildDataManagementSection(),
            const SizedBox(height: 24),
            if (_hasChanges)
              PrimaryButton(
                text: 'Save Settings',
                isLoading: _isLoading,
                icon: Icons.save,
                onPressed: _saveSettings,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildAccountSection() {
    return Consumer<AuthService>(
      builder: (context, authService, child) {
        return ClassyCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeader(
                title: 'Account',
                icon: Icons.account_circle,
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundImage: authService.userPhotoUrl != null
                        ? NetworkImage(authService.userPhotoUrl!)
                        : null,
                    child: authService.userPhotoUrl == null
                        ? Icon(Icons.person, size: 30)
                        : null,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          authService.userName ?? 'User',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          authService.userEmail ?? '',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _showSignOutDialog(authService),
                      icon: Icon(Icons.logout, color: Colors.red),
                      label: Text('Sign Out', style: TextStyle(color: Colors.red)),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: Colors.red),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildOwnerInfoSection() {
    return ClassyCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Owner Information',
            icon: Icons.person,
          ),
          const SizedBox(height: 20),
          TextFormField(
            controller: _ownerNameController,
            decoration: const InputDecoration(
              labelText: 'Owner Name',
              prefixIcon: Icon(Icons.person_outline),
              helperText: 'This name will appear on bills and QR codes',
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Please enter owner name';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _ownerPhoneController,
            decoration: const InputDecoration(
              labelText: 'Owner Phone',
              prefixIcon: Icon(Icons.phone),
              helperText: 'Contact number for tenants',
            ),
            keyboardType: TextInputType.phone,
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Please enter phone number';
              }
              if (value.length < 10) {
                return 'Please enter valid phone number';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _ownerUPIController,
            decoration: const InputDecoration(
              labelText: 'UPI ID',
              prefixIcon: Icon(Icons.payment),
              hintText: 'yourname@paytm',
              helperText: 'UPI ID for payment collection via QR code',
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Please enter UPI ID';
              }
              if (!value.contains('@')) {
                return 'Please enter valid UPI ID (e.g., name@paytm)';
              }
              return null;
            },
          ),
        ],
      ),
    );
  }

  Widget _buildBillingSettingsSection() {
    return ClassyCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Billing Settings',
            icon: Icons.bolt,
          ),
          const SizedBox(height: 20),
          TextFormField(
            controller: _electricityRateController,
            decoration: const InputDecoration(
              labelText: 'Electricity Rate (per unit)',
              prefixIcon: Icon(Icons.electric_bolt),
              prefixText: '₹ ',
              suffixText: 'per kWh',
              helperText: 'Rate charged per unit of electricity consumed',
            ),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Please enter electricity rate';
              }
              if (double.tryParse(value) == null) {
                return 'Please enter valid rate';
              }
              double rate = double.parse(value);
              if (rate <= 0 || rate > 50) {
                return 'Rate should be between 0.1 and 50';
              }
              return null;
            },
          ),
        ],
      ),
    );
  }

  Widget _buildBackupSyncSection() {
    return Consumer<DriveService>(
      builder: (context, driveService, child) {
        return ClassyCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeader(
                title: 'Backup & Sync',
                icon: Icons.cloud_sync,
                trailing: driveService.isConnected
                    ? Icon(Icons.cloud_done, color: Colors.green)
                    : Icon(Icons.cloud_off, color: Colors.red),
              ),
              const SizedBox(height: 16),

              // Auto Sync Toggle
              ListTile(
                leading: Icon(Icons.sync, color: Colors.blue),
                title: Text('Auto Sync'),
                subtitle: Text('Automatically backup to Google Drive daily'),
                trailing: Switch(
                  value: driveService.autoSyncEnabled,
                  onChanged: driveService.toggleAutoSync,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),

              const Divider(height: 1),

              // Manual Backup
              ListTile(
                leading: Icon(Icons.backup, color: Colors.orange),
                title: Text('Backup Now'),
                subtitle: driveService.lastSyncTime != null
                    ? Text('Last backup: ${_formatDateTime(driveService.lastSyncTime!)}')
                    : Text('No backup yet'),
                trailing: driveService.isLoading
                    ? SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
                    : Icon(Icons.arrow_forward_ios),
                onTap: driveService.isLoading ? null : () => _performBackup(driveService),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),

              const Divider(height: 1),

              // Restore Data
              ListTile(
                leading: Icon(Icons.restore, color: Colors.green),
                title: Text('Restore Data'),
                subtitle: Text('Restore all data from Google Drive backup'),
                trailing: Icon(Icons.arrow_forward_ios),
                onTap: driveService.isLoading ? null : () => _performRestore(driveService),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),

              if (driveService.errorMessage != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.red.withOpacity(0.3)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.error_outline, color: Colors.red, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          driveService.errorMessage!,
                          style: TextStyle(color: Colors.red[700]),
                        ),
                      ),
                      IconButton(
                        onPressed: driveService.clearError,
                        icon: Icon(Icons.close, color: Colors.red, size: 20),
                        padding: EdgeInsets.zero,
                        constraints: BoxConstraints(),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildNotificationSection() {
    return Consumer<NotificationService>(
      builder: (context, notificationService, child) {
        return ClassyCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeader(
                title: 'Notifications',
                icon: Icons.notifications,
                trailing: notificationService.permissionGranted
                    ? Icon(Icons.check_circle, color: Colors.green)
                    : Icon(Icons.warning, color: Colors.orange),
              ),
              const SizedBox(height: 16),
              if (!notificationService.permissionGranted) ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.orange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.orange.withOpacity(0.3)),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Icon(Icons.notifications_off, color: Colors.orange),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Notifications are disabled',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: Colors.orange[700],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Enable notifications to receive alerts about overdue bills and payment updates.',
                        style: TextStyle(color: Colors.orange[600]),
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: () async {
                          await notificationService.initialize();
                        },
                        child: Text('Enable Notifications'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.orange,
                        ),
                      ),
                    ],
                  ),
                ),
              ] else ...[
                ListTile(
                  leading: Icon(Icons.schedule, color: Colors.blue),
                  title: Text('Bill Reminders'),
                  subtitle: Text('Get notified about upcoming due dates'),
                  trailing: Icon(Icons.check_circle, color: Colors.green),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(Icons.warning, color: Colors.red),
                  title: Text('Overdue Alerts'),
                  subtitle: Text('Receive alerts for overdue payments'),
                  trailing: Icon(Icons.check_circle, color: Colors.green),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(Icons.payment, color: Colors.green),
                  title: Text('Payment Updates'),
                  subtitle: Text('Get notified when payments are received'),
                  trailing: Icon(Icons.check_circle, color: Colors.green),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildDataManagementSection() {
    return ClassyCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Data Management',
            icon: Icons.storage,
          ),
          const SizedBox(height: 16),
          ListTile(
            leading: const Icon(Icons.info_outline, color: Colors.blue),
            title: const Text('App Version'),
            subtitle: const Text('1.0.0'),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.help, color: Colors.green),
            title: const Text('Help & Support'),
            subtitle: const Text('Get help with using the app'),
            trailing: const Icon(Icons.arrow_forward_ios),
            onTap: _showHelpDialog,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.privacy_tip, color: Colors.purple),
            title: const Text('Privacy Policy'),
            subtitle: const Text('Learn about data privacy'),
            trailing: const Icon(Icons.arrow_forward_ios),
            onTap: _showPrivacyDialog,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _saveSettings() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });
    try {
      final settings = {
        'ownerName': _ownerNameController.text.trim(),
        'ownerPhone': _ownerPhoneController.text.trim(),
        'ownerUPI': _ownerUPIController.text.trim(),
        'electricityRate': double.parse(_electricityRateController.text),
        'lastUpdated': DateTime.now().toIso8601String(),
      };

      await _storageService.writeSettings(settings);
      setState(() {
        _hasChanges = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              Icon(Icons.check_circle, color: Colors.white),
              SizedBox(width: 8),
              Text('Settings saved successfully!'),
            ],
          ),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error, color: Colors.white),
              const SizedBox(width: 8),
              Text('Error saving settings: $e'),
            ],
          ),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _showSignOutDialog(AuthService authService) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await authService.signOut();
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (context) => LoginScreen()),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Sign Out', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Future<void> _performBackup(DriveService driveService) async {
    final confirmed = await _showConfirmationDialog(
      'Backup Data',
      'This will backup all your tenants, bills, and settings to Google Drive. Continue?',
    );

    if (!confirmed) return;

    _showLoadingDialog('Creating backup...');

    try {
      final success = await driveService.backupToGoogleDrive();
      Navigator.of(context).pop(); // Close loading dialog

      if (success) {
        _showSuccessDialog('Backup completed successfully! Your data is now safely stored on Google Drive.');
      } else {
        _showErrorDialog('Backup failed. Please check your internet connection and try again.');
      }
    } catch (e) {
      Navigator.of(context).pop(); // Close loading dialog
      _showErrorDialog('Backup failed: ${e.toString()}');
    }
  }

  Future<void> _performRestore(DriveService driveService) async {
    final confirmed = await _showConfirmationDialog(
      'Restore Data',
      'This will replace all your current data with the backup from Google Drive. This action cannot be undone. Continue?',
    );

    if (!confirmed) return;

    _showLoadingDialog('Restoring data...');

    try {
      final success = await driveService.restoreFromGoogleDrive();
      Navigator.of(context).pop(); // Close loading dialog

      if (success) {
        _showSuccessDialog('Data restored successfully! Please restart the app to see the restored data.');
      } else {
        _showErrorDialog('Restore failed. Please check if you have a backup on Google Drive.');
      }
    } catch (e) {
      Navigator.of(context).pop(); // Close loading dialog
      _showErrorDialog('Restore failed: ${e.toString()}');
    }
  }

  void _showLoadingDialog(String message) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        content: Row(
          children: [
            CircularProgressIndicator(),
            SizedBox(width: 16),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    );
  }

  void _showSuccessDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.check_circle, color: Colors.green),
            SizedBox(width: 8),
            Text('Success'),
          ],
        ),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.error, color: Colors.red),
            SizedBox(width: 8),
            Text('Error'),
          ],
        ),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('OK'),
          ),
        ],
      ),
    );
  }

  Future<bool> _showConfirmationDialog(String title, String content) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
            child: Text('Confirm', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  void _showHelpDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Help & Support'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('TenantFlow - Property Management App', style: TextStyle(fontWeight: FontWeight.bold)),
            SizedBox(height: 12),
            Text('Features:'),
            Text('• Manage tenant information'),
            Text('• Generate and track bills'),
            Text('• Automatic rent calculations'),
            Text('• Payment tracking'),
            Text('• Google Drive backup'),
            Text('• Bill notifications'),
            SizedBox(height: 12),
            Text('For support, contact us at:', style: TextStyle(fontWeight: FontWeight.bold)),
            Text('support@tenantflow.com'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showPrivacyDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Privacy Policy'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Data Collection:', style: TextStyle(fontWeight: FontWeight.bold)),
              Text('We collect only the information necessary to provide our services: tenant information, billing data, and property details.'),
              SizedBox(height: 12),
              Text('Data Storage:', style: TextStyle(fontWeight: FontWeight.bold)),
              Text('Your data is stored locally on your device and optionally backed up to your personal Google Drive account.'),
              SizedBox(height: 12),
              Text('Data Sharing:', style: TextStyle(fontWeight: FontWeight.bold)),
              Text('We do not share, sell, or transfer your personal data to third parties.'),
              SizedBox(height: 12),
              Text('Security:', style: TextStyle(fontWeight: FontWeight.bold)),
              Text('We implement appropriate security measures to protect your personal information.'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('Close'),
          ),
        ],
      ),
    );
  }

  String _formatDateTime(String isoString) {
    try {
      final dateTime = DateTime.parse(isoString);
      final now = DateTime.now();
      final difference = now.difference(dateTime);

      if (difference.inDays > 0) {
        return '${difference.inDays} days ago';
      } else if (difference.inHours > 0) {
        return '${difference.inHours} hours ago';
      } else if (difference.inMinutes > 0) {
        return '${difference.inMinutes} minutes ago';
      } else {
        return 'Just now';
      }
    } catch (e) {
      return 'Unknown time';
    }
  }

  @override
  void dispose() {
    _ownerNameController.dispose();
    _ownerPhoneController.dispose();
    _ownerUPIController.dispose();
    _electricityRateController.dispose();
    super.dispose();
  }
}