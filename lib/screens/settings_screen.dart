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

  // Widget _buildBackupSyncSection() {
  //   return Consumer<DriveService>(
  //     builder: (context, driveService, child) {
  //       return ClassyCard(
  //         child: Column(
  //           crossAxisAlignment: CrossAxisAlignment.start,
  //           children: [
  //             SectionHeader(
  //               title: 'Backup & Sync',
  //               icon: Icons.cloud_sync,
  //               trailing: driveService.isConnected
  //                   ? Icon(Icons.cloud_done, color: Colors.green)
  //                   : Icon(Icons.cloud_off, color: Colors.red),
  //             ),
  //             const SizedBox(height: 16),
  //
  //             // Auto Sync Toggle
  //             ListTile(
  //               leading: Icon(Icons.sync, color: Colors.blue),
  //               title: Text('Auto Sync'),
  //               subtitle: Text('Automatically backup to Google Drive daily'),
  //               trailing: Switch(
  //                 value: driveService.autoSyncEnabled,
  //                 onChanged: driveService.toggleAutoSync,
  //               ),
  //               shape: RoundedRectangleBorder(
  //                 borderRadius: BorderRadius.circular(8),
  //               ),
  //             ),
  //
  //             const Divider(height: 1),
  //
  //             // Manual Backup
  //             ListTile(
  //               leading: Icon(Icons.backup, color: Colors.orange),
  //               title: Text('Backup Now'),
  //               subtitle: driveService.lastSyncTime != null
  //                   ? Text('Last backup: ${_formatDateTime(driveService.lastSyncTime!)}')
  //                   : Text('No backup yet'),
  //               trailing: driveService.isLoading
  //                   ? SizedBox(
  //                 width: 20,
  //                 height: 20,
  //                 child: CircularProgressIndicator(strokeWidth: 2),
  //               )
  //                   : Icon(Icons.arrow_forward_ios),
  //               onTap: driveService.isLoading ? null : () => _performBackup(driveService),
  //               shape: RoundedRectangleBorder(
  //                 borderRadius: BorderRadius.circular(8),
  //               ),
  //             ),
  //
  //             const Divider(height: 1),
  //
  //             // Full Restore
  //             ListTile(
  //               leading: Icon(Icons.restore, color: Colors.green),
  //               title: Text('Restore All Data'),
  //               subtitle: Text('Restore all data from Google Drive backup'),
  //               trailing: Icon(Icons.arrow_forward_ios),
  //               onTap: driveService.isLoading ? null : () => _performFullRestore(driveService),
  //               shape: RoundedRectangleBorder(
  //                 borderRadius: BorderRadius.circular(8),
  //               ),
  //             ),
  //
  //             const Divider(height: 1),
  //
  //             // Selective Restore
  //             ListTile(
  //               leading: Icon(Icons.restore_page, color: Colors.purple),
  //               title: Text('Selective Restore'),
  //               subtitle: Text('Choose specific data to restore'),
  //               trailing: Icon(Icons.arrow_forward_ios),
  //               onTap: driveService.isLoading ? null : () => _showSelectiveRestoreDialog(driveService),
  //               shape: RoundedRectangleBorder(
  //                 borderRadius: BorderRadius.circular(8),
  //               ),
  //             ),
  //
  //             if (driveService.errorMessage != null) ...[
  //               const SizedBox(height: 12),
  //               Container(
  //                 padding: const EdgeInsets.all(12),
  //                 decoration: BoxDecoration(
  //                   color: Colors.red.withOpacity(0.1),
  //                   borderRadius: BorderRadius.circular(8),
  //                   border: Border.all(color: Colors.red.withOpacity(0.3)),
  //                 ),
  //                 child: Row(
  //                   children: [
  //                     Icon(Icons.error_outline, color: Colors.red, size: 20),
  //                     const SizedBox(width: 8),
  //                     Expanded(
  //                       child: Text(
  //                         driveService.errorMessage!,
  //                         style: TextStyle(color: Colors.red[700]),
  //                       ),
  //                     ),
  //                     IconButton(
  //                       onPressed: driveService.clearError,
  //                       icon: Icon(Icons.close, color: Colors.red, size: 20),
  //                       padding: EdgeInsets.zero,
  //                       constraints: BoxConstraints(),
  //                     ),
  //                   ],
  //                 ),
  //               ),
  //             ],
  //           ],
  //         ),
  //       );
  //     },
  //   );
  // }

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

  // Enhanced backup function
  // Future<void> _performBackup(DriveService driveService) async {
  //   final success = await driveService.backupToGoogleDrive();
  //
  //   if (mounted) {
  //     ScaffoldMessenger.of(context).showSnackBar(
  //       SnackBar(
  //         content: Row(
  //           children: [
  //             Icon(
  //               success ? Icons.check_circle : Icons.error,
  //               color: Colors.white,
  //             ),
  //             const SizedBox(width: 8),
  //             Text(success ? 'Backup completed successfully!' : 'Backup failed'),
  //           ],
  //         ),
  //         backgroundColor: success ? Colors.green : Colors.red,
  //       ),
  //     );
  //   }
  // }

  // Full restore function
  Future<void> _performFullRestore(DriveService driveService) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Restore All Data'),
        content: Text(
          'This will replace all current data with your backup from Google Drive. Are you sure?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: Text('Restore All', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final success = await driveService.restoreFromGoogleDrive();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(
                  success ? Icons.check_circle : Icons.error,
                  color: Colors.white,
                ),
                const SizedBox(width: 8),
                Text(success
                    ? 'Data restored successfully! Please restart the app.'
                    : 'Restore failed'),
              ],
            ),
            backgroundColor: success ? Colors.green : Colors.red,
          ),
        );

        if (success) {
          // Reload the app data
          await _loadSettings();
        }
      }
    }
  }

  // Selective restore dialog
  void _showSelectiveRestoreDialog(DriveService driveService) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Selective Restore'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Choose what data to restore from backup:'),
            const SizedBox(height: 16),
            ListTile(
              leading: Icon(Icons.people, color: Colors.blue),
              title: Text('Tenants'),
              subtitle: Text('Restore tenant information'),
              onTap: () async {
                Navigator.pop(context);
                await _performSelectiveRestore(driveService, 'tenants');
              },
            ),
            ListTile(
              leading: Icon(Icons.receipt, color: Colors.green),
              title: Text('Bills'),
              subtitle: Text('Restore billing data'),
              onTap: () async {
                Navigator.pop(context);
                await _performSelectiveRestore(driveService, 'bills');
              },
            ),
            ListTile(
              leading: Icon(Icons.settings, color: Colors.orange),
              title: Text('Settings'),
              subtitle: Text('Restore app settings'),
              onTap: () async {
                Navigator.pop(context);
                await _performSelectiveRestore(driveService, 'settings');
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel'),
          ),
        ],
      ),
    );
  }

  // Perform selective restore
  Future<void> _performSelectiveRestore(DriveService driveService, String dataType) async {
    final success = await driveService.restoreFromGoogleDrive();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(
                success ? Icons.check_circle : Icons.error,
                color: Colors.white,
              ),
              const SizedBox(width: 8),
              Text(success
                  ? '$dataType restored successfully!'
                  : 'Failed to restore $dataType'),
            ],
          ),
          backgroundColor: success ? Colors.green : Colors.red,
        ),
      );

      if (success && dataType == 'settings') {
        await _loadSettings();
      }
    }
  }

  void _showHelpDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Help & Support'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'TenantFlow Help',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              SizedBox(height: 12),
              Text('• Add tenants to manage your properties'),
              Text('• Generate monthly bills with electricity calculations'),
              Text('• Track payments and send reminders'),
              Text('• Backup your data to Google Drive'),
              Text('• View comprehensive reports and analytics'),
              SizedBox(height: 16),
              Text(
                'Need more help?',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 8),
              Text('Contact us at: support@tenantflow.com'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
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
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Data Privacy',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              SizedBox(height: 12),
              Text('• Your data is stored locally on your device'),
              Text('• Backups are securely stored in your Google Drive'),
              Text('• We do not collect or share personal information'),
              Text('• Authentication is handled by Google'),
              Text('• You have full control over your data'),
              SizedBox(height: 16),
              Text(
                'Data Security',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 8),
              Text('• All data transmission is encrypted'),
              Text('• Google Drive backups are protected by your Google account'),
              Text('• No third-party analytics or tracking'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Close'),
          ),
        ],
      ),
    );
  }

  // Helper function to format datetime
  // String _formatDateTime(String dateTimeStr) {
  //   try {
  //     final dateTime = DateTime.parse(dateTimeStr);
  //     final now = DateTime.now();
  //     final difference = now.difference(dateTime);
  //
  //     if (difference.inDays > 0) {
  //       return '${difference.inDays} days ago';
  //     } else if (difference.inHours > 0) {
  //       return '${difference.inHours} hours ago';
  //     } else if (difference.inMinutes > 0) {
  //       return '${difference.inMinutes} minutes ago';
  //     } else {
  //       return 'Just now';
  //     }
  //   } catch (e) {
  //     return 'Unknown';
  //   }
  // }

  // Helper function to format file size
  // String _formatFileSize(dynamic sizeStr) {
  //   if (sizeStr == null) return 'Unknown size';
  //
  //   try {
  //     final size = int.tryParse(sizeStr.toString()) ?? 0;
  //     if (size < 1024) return '${size}B';
  //     if (size < 1024 * 1024) return '${(size / 1024).toStringAsFixed(1)}KB';
  //     return '${(size / (1024 * 1024)).toStringAsFixed(1)}MB';
  //   } catch (e) {
  //     return 'Unknown size';
  //   }
  // }

  @override
  void dispose() {
    _ownerNameController.dispose();
    _ownerPhoneController.dispose();
    _ownerUPIController.dispose();
    _electricityRateController.dispose();
    super.dispose();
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

              // Connection Status
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: driveService.isConnected
                      ? Colors.green.withOpacity(0.1)
                      : Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: driveService.isConnected
                        ? Colors.green
                        : Colors.orange,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      driveService.isConnected
                          ? Icons.check_circle
                          : Icons.warning,
                      color: driveService.isConnected
                          ? Colors.green
                          : Colors.orange,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        driveService.isConnected
                            ? 'Connected to Google Drive'
                            : 'Not connected to Google Drive',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: driveService.isConnected
                              ? Colors.green[700]
                              : Colors.orange[700],
                        ),
                      ),
                    ),
                  ],
                ),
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

              // Restore from Backup
              ListTile(
                leading: Icon(Icons.restore, color: Colors.green),
                title: Text('Restore Data'),
                subtitle: Text('Restore data from Google Drive backup'),
                trailing: Icon(Icons.arrow_forward_ios),
                onTap: driveService.isLoading ? null : () => _performRestore(driveService),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),

              const Divider(height: 1),

              // Backup Info
              ListTile(
                leading: Icon(Icons.info_outline, color: Colors.purple),
                title: Text('Backup Information'),
                subtitle: Text('View backup details and status'),
                trailing: Icon(Icons.arrow_forward_ios),
                // onTap: () => _showBackupInfoDialog(driveService),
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

// Helper methods for backup operations
  Future<void> _performBackup(DriveService driveService) async {
    _showLoadingDialog('Creating backup...');

    try {
      final success = await driveService.backupToGoogleDrive();
      Navigator.of(context).pop(); // Close loading dialog

      if (success) {
        _showSuccessDialog('Backup completed successfully!');
      } else {
        _showErrorDialog('Backup failed. Please check your connection and try again.');
      }
    } catch (e) {
      Navigator.of(context).pop(); // Close loading dialog
      _showErrorDialog('Backup failed: ${e.toString()}');
    }
  }

  Future<void> _performRestore(DriveService driveService) async {
    // Show confirmation dialog first
    final confirmed = await _showConfirmationDialog(
      'Restore Data',
      'This will replace all current data with your backup from Google Drive. Are you sure?',
    );

    if (!confirmed) return;

    _showLoadingDialog('Restoring data...');

    try {
      final success = await driveService.restoreFromGoogleDrive();
      Navigator.of(context).pop(); // Close loading dialog

      if (success) {
        _showSuccessDialog('Data restored successfully! Please restart the app to see changes.');
        // Reload settings
        await _loadSettings();
      } else {
        _showErrorDialog('Restore failed. Please check your connection and try again.');
      }
    } catch (e) {
      Navigator.of(context).pop(); // Close loading dialog
      _showErrorDialog('Restore failed: ${e.toString()}');
    }
  }

  // void _showBackupInfoDialog(DriveService driveService) async {
  //   _showLoadingDialog('Getting backup information...');
  //
  //   try {
  //     final backupInfo = await driveService.getBackupInfo();
  //     Navigator.of(context).pop(); // Close loading dialog
  //
  //     showDialog(
  //       context: context,
  //       builder: (context) => AlertDialog(
  //         shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
  //         title: Text('Backup Information'),
  //         content: Column(
  //           mainAxisSize: MainAxisSize.min,
  //           crossAxisAlignment: CrossAxisAlignment.start,
  //           children: [
  //             if (backupInfo != null) ...[
  //               _buildInfoRow('Backup Status', 'Available'),
  //               _buildInfoRow('File Name', backupInfo['name'] ?? 'Unknown'),
  //               _buildInfoRow('Size', _formatFileSize(backupInfo['size'])),
  //               _buildInfoRow('Last Modified',
  //                   _formatDateTime(backupInfo['modifiedTime'] ?? '')),
  //               _buildInfoRow('Description', backupInfo['description'] ?? 'No description'),
  //             ] else ...[
  //               Row(
  //                 children: [
  //                   Icon(Icons.info_outline, color: Colors.orange),
  //                   SizedBox(width: 8),
  //                   Text('No backup found on Google Drive'),
  //                 ],
  //               ),
  //             ],
  //           ],
  //         ),
  //         actions: [
  //           TextButton(
  //             onPressed: () => Navigator.of(context).pop(),
  //             child: Text('Close'),
  //           ),
  //         ],
  //       ),
  //     );
  //   } catch (e) {
  //     Navigator.of(context).pop(); // Close loading dialog
  //     _showErrorDialog('Failed to get backup information: ${e.toString()}');
  //   }
  // }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(
            child: Text(value),
          ),
        ],
      ),
    );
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

  String _formatDateTime(String? dateTimeStr) {
    if (dateTimeStr == null || dateTimeStr.isEmpty) return 'Unknown';
    try {
      final dateTime = DateTime.parse(dateTimeStr);
      return '${dateTime.day}/${dateTime.month}/${dateTime.year} ${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return 'Invalid date';
    }
  }

  String _formatFileSize(dynamic sizeStr) {
    if (sizeStr == null) return 'Unknown size';
    try {
      final size = int.tryParse(sizeStr.toString()) ?? 0;
      if (size < 1024) return '${size}B';
      if (size < 1024 * 1024) return '${(size / 1024).toStringAsFixed(1)}KB';
      return '${(size / (1024 * 1024)).toStringAsFixed(1)}MB';
    } catch (e) {
      return 'Unknown size';
    }
  }
}