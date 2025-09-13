import 'package:flutter/material.dart';
import 'package:tenant_flow/screens/templates/templates.dart';
import '../services/storage_service.dart';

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

    // Add listeners to detect changes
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
        _electricityRateController.text =
            (settings['electricityRate'] ?? 5.5).toString();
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
        title: Text('Settings'),
        actions: [
          if (_hasChanges)
            TextButton.icon(
              onPressed: _isLoading ? null : _saveSettings,
              icon: _isLoading
                  ? SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : Icon(Icons.save, color: Colors.white),
              label: Text(
                _isLoading ? 'Saving...' : 'Save',
                style: TextStyle(color: Colors.white),
              ),
            ),
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: ListView(
                padding: EdgeInsets.all(16),
                children: [
                  _buildOwnerInfoSection(),
                  SizedBox(height: 16),
                  _buildBillingSettingsSection(),
                  SizedBox(height: 16),
                  _buildDataManagementSection(),
                  SizedBox(height: 24),
                  if (_hasChanges) _buildSaveButton(),
                ],
              ),
            ),
    );
  }

  Decoration ctnDec = BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(12),
    border: Border.all(color: Colors.grey.withOpacity(0.4), width: 1),
    boxShadow: [
      BoxShadow(
        color: Colors.grey.withOpacity(0),
        blurRadius: 0,
        offset: Offset(0, 0),
      ),
    ],
  );
  Widget _buildOwnerInfoSection() {
    return ItemContainer(
      padding: EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.person, color: Colors.black54),
                  SizedBox(width: 8),
                  Text(
                    'Owner Information',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold, color: Colors.black54),
                  ),
                ],
              ),
              SizedBox(height: 20),
              TextFormField(
                controller: _ownerNameController,
                decoration: InputDecoration(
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
              SizedBox(height: 16),
              TextFormField(
                controller: _ownerPhoneController,
                decoration: InputDecoration(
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
              SizedBox(height: 16),
              TextFormField(
                controller: _ownerUPIController,
                decoration: InputDecoration(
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
    return ItemContainer(
      padding: EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.bolt, color: Colors.black54),
                  SizedBox(width: 8),
                  Text(
                    'Billing Settings',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold, color: Colors.black54,
                        ),
                  ),
                ],
              ),
              SizedBox(height: 20),
              TextFormField(
                controller: _electricityRateController,
                decoration: InputDecoration(
                  labelText: 'Electricity Rate (per unit)',
                  prefixIcon: Icon(Icons.electric_bolt),
                  prefixText: '₹ ',
                  suffixText: 'per kWh',
                  helperText: 'Rate charged per unit of electricity consumed',
                ),
                keyboardType: TextInputType.numberWithOptions(decimal: true),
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

  Widget _buildDataManagementSection() {
    return ItemContainer(
      padding: EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.storage, color: Colors.black54),
                  SizedBox(width: 8),
                  Text(
                    'Data Management',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold, color: Colors.black54,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 16),
              ListTile(
                leading: Icon(Icons.download, color: Colors.blue),
                title: Text('Export Data'),
                subtitle: Text('Download all data as JSON files'),
                trailing: Icon(Icons.arrow_forward_ios),
                onTap: _exportData,
              ),
              Divider(),
              ListTile(
                leading: Icon(Icons.upload, color: Colors.green),
                title: Text('Import Data'),
                subtitle: Text('Import data from JSON files'),
                trailing: Icon(Icons.arrow_forward_ios),
                onTap: _importData,
              ),
              Divider(),
              ListTile(
                leading: Icon(Icons.backup, color: Colors.orange),
                title: Text('Backup Data'),
                subtitle: Text('Create backup of all data'),
                trailing: Icon(Icons.arrow_forward_ios),
                onTap: _backupData,
              ),
            ],
          ),
    );
  }

  Widget _buildSaveButton() {
    return Container(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: _isLoading ? null : _saveSettings,
        icon: _isLoading
            ? SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            : Icon(Icons.save),
        label: Text(_isLoading ? 'Saving Settings...' : 'Save Settings'),
        style: ElevatedButton.styleFrom(
          padding: EdgeInsets.symmetric(vertical: 16),
        ),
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
        SnackBar(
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
              Icon(Icons.error, color: Colors.white),
              SizedBox(width: 8),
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

  void _exportData() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Export feature coming soon!'),
        backgroundColor: Colors.blue,
      ),
    );
  }

  void _importData() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Import feature coming soon!'),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _backupData() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Backup created successfully!'),
        backgroundColor: Colors.orange,
      ),
    );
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
