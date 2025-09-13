import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/bill.dart';
import '../models/tenant.dart';
import '../providers/bill_provider.dart';
import '../providers/tenant_provider.dart';
import '../services/storage_service.dart';

class GenerateBillsScreen extends StatefulWidget {
  @override
  _GenerateBillsScreenState createState() => _GenerateBillsScreenState();
}

class _GenerateBillsScreenState extends State<GenerateBillsScreen> {
  final _formKey = GlobalKey<FormState>();
  final StorageService _storageService = StorageService();

  Map<String, TextEditingController> _previousReadingControllers = {};
  Map<String, TextEditingController> _currentReadingControllers = {};
  Map<String, List<Map<String, TextEditingController>>> _extraCharges = {};

  double _electricityRate = 5.5;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadElectricityRate();
  }

  Future<void> _loadElectricityRate() async {
    try {
      final settings = await _storageService.readSettings();
      setState(() {
        _electricityRate = settings['electricityRate']?.toDouble() ?? 5.5;
      });
    } catch (e) {
      print('Error loading electricity rate: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Generate Bills'),
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          TextButton.icon(
            onPressed: _isLoading ? null : _generateBills,
            icon: _isLoading
                ? SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation<Color>(Colors.white)),
            )
                : Icon(Icons.receipt_long, color: Colors.white),
            label: Text(
              _isLoading ? 'Generating...' : 'Generate',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
      body: Consumer<TenantProvider>(
        builder: (context, tenantProvider, child) {
          if (tenantProvider.tenants.isEmpty) {
            return _buildEmptyTenantsState();
          }

          _initializeControllers(tenantProvider.tenants);

          return Form(
            key: _formKey,
            child: Column(
              children: [
                _buildHeader(),
                Expanded(
                  child: ListView.builder(
                    padding: EdgeInsets.all(16),
                    itemCount: tenantProvider.tenants.length,
                    itemBuilder: (context, index) {
                      final tenant = tenantProvider.tenants[index];
                      return _buildTenantCard(tenant, index);
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyTenantsState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.people_outline,
              size: 80,
              color: Colors.grey[400],
            ),
          ),
          SizedBox(height: 24),
          Text(
            'No Tenants Available',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: Colors.grey[700],
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Add tenants first to generate bills',
            style: TextStyle(color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Theme.of(context).primaryColor,
            Theme.of(context).primaryColor.withOpacity(0.8),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.bolt, color: Colors.white, size: 24),
              ),
              SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Electricity Rate',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      '₹$_electricityRate per unit',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 16),
          Container(
            padding: EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, color: Colors.white70, size: 16),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Enter electricity readings and additional charges for each tenant',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _initializeControllers(List<Tenant> tenants) {
    for (final tenant in tenants) {
      if (!_previousReadingControllers.containsKey(tenant.id)) {
        _previousReadingControllers[tenant.id] = TextEditingController(
            text: tenant.lastElectricityReading?.toString() ?? '0'
        );
        _currentReadingControllers[tenant.id] = TextEditingController();
        _extraCharges[tenant.id] = [];
      }
    }
  }

  Widget _buildTenantCard(Tenant tenant, int index) {
    return Card(
      margin: EdgeInsets.only(bottom: 20),
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          // Tenant Header
          Container(
            padding: EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.blue.withOpacity(0.1),
                  Colors.blue.withOpacity(0.05),
                ],
              ),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: Theme.of(context).primaryColor,
                  radius: 24,
                  child: Text(
                    tenant.name.isNotEmpty ? tenant.name[0].toUpperCase() : 'T',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ),
                SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tenant.name,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Room ${tenant.roomNumber} • Rent: ₹${tenant.currentRent.toStringAsFixed(0)}',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '#${index + 1}',
                  style: TextStyle(
                    color: Colors.grey[500],
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),

          // Form Content
          Padding(
            padding: EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildElectricitySection(tenant),
                SizedBox(height: 24),
                _buildExtraChargesSection(tenant),
                if (_showCalculationPreview(tenant)) ...[
                  SizedBox(height: 20),
                  _buildTotalPreview(tenant),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildElectricitySection(Tenant tenant) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.electric_meter, color: Colors.amber[600], size: 20),
            SizedBox(width: 8),
            Text(
              'Electricity Readings',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.grey[800],
              ),
            ),
          ],
        ),
        SizedBox(height: 16),

        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Previous Reading',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: Colors.grey[600],
                    ),
                  ),
                  SizedBox(height: 4),
                  TextFormField(
                    controller: _previousReadingControllers[tenant.id],
                    decoration: InputDecoration(
                      hintText: '0',
                      suffixText: 'units',
                      filled: true,
                      fillColor: Colors.grey[50],
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Required';
                      }
                      if (double.tryParse(value) == null) {
                        return 'Invalid';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),

            SizedBox(width: 16),

            Container(
              padding: EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.arrow_forward, color: Colors.blue, size: 20),
            ),

            SizedBox(width: 16),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Current Reading',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: Colors.grey[600],
                    ),
                  ),
                  SizedBox(height: 4),
                  TextFormField(
                    controller: _currentReadingControllers[tenant.id],
                    decoration: InputDecoration(
                      hintText: '0',
                      suffixText: 'units',
                      filled: true,
                      fillColor: Colors.grey[50],
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Required';
                      }
                      if (double.tryParse(value) == null) {
                        return 'Invalid';
                      }

                      double current = double.parse(value);
                      String? prevText = _previousReadingControllers[tenant.id]?.text;
                      if (prevText != null && prevText.isNotEmpty) {
                        double previous = double.tryParse(prevText) ?? 0;
                        if (current < previous) {
                          return 'Must be ≥ previous';
                        }
                      }
                      return null;
                    },
                    onChanged: (value) => setState(() {}),
                  ),
                ],
              ),
            ),
          ],
        ),

        if (_canCalculateUnits(tenant.id)) ...[
          SizedBox(height: 12),
          Container(
            padding: EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.green.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(width: 4, color: Colors.green),
            ),
            child: Row(
              children: [
                Icon(Icons.calculate, color: Colors.green, size: 16),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${_calculateUnits(tenant.id).toStringAsFixed(0)} units × ₹$_electricityRate = ₹${_calculateElectricityAmount(tenant.id).toStringAsFixed(0)}',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.green[700],
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildExtraChargesSection(Tenant tenant) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.add_business, color: Colors.purple[600], size: 20),
            SizedBox(width: 8),
            Text(
              'Additional Charges',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.grey[800],
              ),
            ),
            Spacer(),
            TextButton.icon(
              onPressed: () => _addExtraCharge(tenant.id),
              icon: Icon(Icons.add_circle, size: 18),
              label: Text('Add Charge'),
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(context).primaryColor,
              ),
            ),
          ],
        ),
        SizedBox(height: 12),

        if (_extraCharges[tenant.id]!.isEmpty)
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey[50],
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey[300]!),
            ),
            child: Column(
              children: [
                Icon(Icons.receipt_long_outlined, color: Colors.grey[400], size: 32),
                SizedBox(height: 8),
                Text(
                  'No additional charges',
                  style: TextStyle(color: Colors.grey[600], fontWeight: FontWeight.w500),
                ),
                Text(
                  'Add charges like maintenance, WiFi, etc.',
                  style: TextStyle(color: Colors.grey[500], fontSize: 12),
                ),
              ],
            ),
          )
        else
          Column(
            children: _extraCharges[tenant.id]!.asMap().entries.map((entry) {
              int index = entry.key;
              Map<String, TextEditingController> charge = entry.value;
              return _buildExtraChargeRow(tenant.id, index, charge);
            }).toList(),
          ),
      ],
    );
  }

  Widget _buildExtraChargeRow(String tenantId, int index, Map<String, TextEditingController> charge) {
    return Container(
      margin: EdgeInsets.only(bottom: 12),
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[300]!),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Text(
                'Charge ${index + 1}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[600],
                ),
              ),
              Spacer(),
              IconButton(
                onPressed: () => _removeExtraCharge(tenantId, index),
                icon: Icon(Icons.remove_circle, color: Colors.red, size: 20),
                constraints: BoxConstraints(),
                padding: EdgeInsets.zero,
              ),
            ],
          ),
          SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: TextFormField(
                  controller: charge['label']!,
                  decoration: InputDecoration(
                    labelText: 'Description',
                    hintText: 'e.g., Maintenance, WiFi',
                    filled: true,
                    fillColor: Colors.grey[50],
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                  validator: (value) {
                    if (charge['amount']!.text.isNotEmpty && (value == null || value.isEmpty)) {
                      return 'Description required';
                    }
                    return null;
                  },
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: charge['amount']!,
                  decoration: InputDecoration(
                    labelText: 'Amount',
                    prefixText: '₹ ',
                    filled: true,
                    fillColor: Colors.grey[50],
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                  keyboardType: TextInputType.number,
                  validator: (value) {
                    if (charge['label']!.text.isNotEmpty && (value == null || value.isEmpty)) {
                      return 'Amount required';
                    }
                    if (value != null && value.isNotEmpty) {
                      if (double.tryParse(value) == null || double.parse(value) < 0) {
                        return 'Invalid amount';
                      }
                    }
                    return null;
                  },
                  onChanged: (value) => setState(() {}),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTotalPreview(Tenant tenant) {
    final electricityAmount = _calculateElectricityAmount(tenant.id);
    final extraAmount = _calculateExtraChargesTotal(tenant.id);
    final pendingAmount = tenant.pendingAmount ?? 0;
    final total = tenant.currentRent + electricityAmount + extraAmount + pendingAmount;

    return Container(
      padding: EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Theme.of(context).primaryColor.withOpacity(0.1),
            Theme.of(context).primaryColor.withOpacity(0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).primaryColor.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(Icons.calculate, color: Theme.of(context).primaryColor),
              SizedBox(width: 8),
              Text(
                'Bill Preview',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).primaryColor,
                ),
              ),
            ],
          ),
          SizedBox(height: 12),
          _buildPreviewRow('Rent', tenant.currentRent),
          _buildPreviewRow('Electricity', electricityAmount),
          if (extraAmount > 0) _buildPreviewRow('Extra Charges', extraAmount),
          if (pendingAmount > 0) _buildPreviewRow('Previous Pending', pendingAmount),
          Divider(thickness: 2),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'TOTAL AMOUNT',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).primaryColor,
                ),
              ),
              Text(
                '₹${total.toStringAsFixed(0)}',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).primaryColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPreviewRow(String label, double amount) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Colors.grey[700])),
          Text('₹${amount.toStringAsFixed(0)}', style: TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  bool _canCalculateUnits(String tenantId) {
    final prevText = _previousReadingControllers[tenantId]?.text ?? '';
    final currText = _currentReadingControllers[tenantId]?.text ?? '';
    return prevText.isNotEmpty && currText.isNotEmpty &&
        double.tryParse(prevText) != null && double.tryParse(currText) != null;
  }

  double _calculateUnits(String tenantId) {
    final prev = double.tryParse(_previousReadingControllers[tenantId]?.text ?? '0') ?? 0;
    final curr = double.tryParse(_currentReadingControllers[tenantId]?.text ?? '0') ?? 0;
    return curr - prev;
  }

  double _calculateElectricityAmount(String tenantId) {
    return _calculateUnits(tenantId) * _electricityRate;
  }

  double _calculateExtraChargesTotal(String tenantId) {
    double total = 0;
    for (var charge in _extraCharges[tenantId]!) {
      String amountText = charge['amount']!.text;
      if (amountText.isNotEmpty) {
        total += double.tryParse(amountText) ?? 0;
      }
    }
    return total;
  }

  bool _showCalculationPreview(Tenant tenant) {
    return _canCalculateUnits(tenant.id) || _calculateExtraChargesTotal(tenant.id) > 0;
  }

  void _addExtraCharge(String tenantId) {
    setState(() {
      _extraCharges[tenantId]!.add({
        'label': TextEditingController(),
        'amount': TextEditingController(),
      });
    });
  }

  void _removeExtraCharge(String tenantId, int index) {
    setState(() {
      final charges = _extraCharges[tenantId]!;
      charges[index]['label']!.dispose();
      charges[index]['amount']!.dispose();
      charges.removeAt(index);
    });
  }

  Future<void> _generateBills() async {
    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Please fix the errors above'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final billProvider = Provider.of<BillProvider>(context, listen: false);
      final tenantProvider = Provider.of<TenantProvider>(context, listen: false);

      int billsGenerated = 0;

      for (final tenant in tenantProvider.tenants) {
        try {
          final previousReading = double.tryParse(_previousReadingControllers[tenant.id]?.text ?? '0') ?? 0.0;
          final currentReading = double.tryParse(_currentReadingControllers[tenant.id]?.text ?? '0') ?? 0.0;
          final unitsConsumed = currentReading - previousReading;
          final electricityAmount = unitsConsumed * _electricityRate;

          final extraCharges = <ExtraCharge>[];
          final chargesList = _extraCharges[tenant.id] ?? [];

          for (final chargeMap in chargesList) {
            try {
              final label = chargeMap['label']?.text?.trim() ?? '';
              final amountText = chargeMap['amount']?.text?.trim() ?? '';

              if (label.isNotEmpty && amountText.isNotEmpty) {
                final amount = double.tryParse(amountText) ?? 0.0;
                if (amount > 0) {
                  extraCharges.add(ExtraCharge(
                    label: label,
                    amount: amount,
                  ));
                }
              }
            } catch (e) {
              print('Error processing extra charge: $e');
            }
          }

          final extraChargesTotal = extraCharges.fold(0.0, (double sum, charge) => sum + charge.amount);
          final pendingAmount = tenant.pendingAmount ?? 0.0;

          // Check for previous arrear
          final previousBill = billProvider.getPreviousBillWithArrear(tenant.id, DateTime.now());
          final arrearAmount = previousBill?.remainingAmount ?? 0.0;

          final totalAmount = tenant.currentRent + electricityAmount + extraChargesTotal + arrearAmount;

          final electricityReading = ElectricityReading(
            previousReading: previousReading,
            currentReading: currentReading,
            unitsConsumed: unitsConsumed,
            ratePerUnit: _electricityRate,
          );

          final bill = Bill(
            id: '${DateTime.now().millisecondsSinceEpoch}_${tenant.id}',
            tenantId: tenant.id,
            billMonth: '${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}',
            rentAmount: tenant.currentRent,
            electricityAmount: electricityAmount,
            extraCharges: extraCharges,
            totalAmount: totalAmount,
            generatedDate: DateTime.now(),
            dueDate: DateTime.now().add(Duration(days: 10)),
            status: 'pending',
            electricityReading: electricityReading,
            arrearAmount: arrearAmount > 0 ? arrearAmount : null,
          );

          await billProvider.generateBill(bill);

          final updatedTenant = Tenant(
            id: tenant.id,
            name: tenant.name,
            phone: tenant.phone,
            email: tenant.email,
            roomNumber: tenant.roomNumber,
            baseRent: tenant.baseRent,
            moveInDate: tenant.moveInDate,
            billingDate: tenant.billingDate,
            currentRent: tenant.currentRent,
            status: tenant.status,
            lastElectricityReading: currentReading,
            pendingAmount: 0.0,
          );
          await tenantProvider.updateTenant(updatedTenant);

          billsGenerated++;

        } catch (e) {
          print('Error generating bill for ${tenant.name}: $e');
        }
      }

      Navigator.of(context).pop();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.check_circle, color: Colors.white),
              SizedBox(width: 8),
              Text('$billsGenerated bills generated successfully!'),
            ],
          ),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    try {
      _previousReadingControllers.values.forEach((c) => c.dispose());
      _currentReadingControllers.values.forEach((c) => c.dispose());
      _extraCharges.values.forEach((chargesList) {
        chargesList.forEach((chargeMap) {
          chargeMap['label']?.dispose();
          chargeMap['amount']?.dispose();
        });
      });
    } catch (e) {
      print('Error disposing controllers: $e');
    }
    super.dispose();
  }
}