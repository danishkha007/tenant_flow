import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/bill.dart';
import '../models/tenant.dart';
import '../providers/bill_provider.dart';
import '../providers/payment_provider.dart';
import '../providers/tenant_provider.dart';
import '../services/storage_service.dart';
import '../services/calculation_service.dart';
import 'templates/templates.dart';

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
        title: const Text('Generate Bills'),
        elevation: 0,
        leading: IconButtonCustom(
          icon: Icons.close,
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          LoadingButton(
            text: 'Generate',
            loadingText: 'Generating...',
            isLoading: _isLoading,
            icon: Icons.receipt_long,
            onPressed: _generateBills,
          ),
        ],
      ),
      body: Consumer<TenantProvider>(
        builder: (context, tenantProvider, child) {
          if (tenantProvider.tenants.isEmpty) {
            return const EmptyState(
              icon: Icons.people_outline,
              title: 'No Tenants Available',
              subtitle: 'Add tenants first to generate bills',
            );
          }

          _initializeControllers(tenantProvider.tenants);
          return Form(
            key: _formKey,
            child: Column(
              children: [
                _buildHeader(),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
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

  Widget _buildHeader() {
    return GradientCard(
      gradientColors: [
        Theme.of(context).primaryColor,
        Theme.of(context).primaryColor.withOpacity(0.8),
      ],
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.bolt, color: Colors.white, size: 24),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Electricity Rate',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      '₹$_electricityRate per unit',
                      style: const TextStyle(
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
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Row(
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
        // FIXED: Use the tenant's lastElectricityReading for initialization
        _previousReadingControllers[tenant.id] = TextEditingController(
            text: tenant.lastElectricityReading?.toString() ?? '0'
        );
        _currentReadingControllers[tenant.id] = TextEditingController();
        _extraCharges[tenant.id] = [];
      }
    }
  }

  Widget _buildTenantCard(Tenant tenant, int index) {
    return ClassyCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          // Tenant Header with Arrear Information
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.blue.withOpacity(0.1),
                  Colors.blue.withOpacity(0.05),
                ],
              ),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: Theme.of(context).primaryColor,
                      radius: 24,
                      child: Text(
                        tenant.name.isNotEmpty ? tenant.name[0].toUpperCase() : 'T',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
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
                          Row(
                            children: [
                              Text(
                                'Room ${tenant.roomNumber} • Rent: ₹${tenant.currentRent.toStringAsFixed(0)}',
                                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  color: Colors.grey[600],
                                ),
                              ),
                              // FIXED: Display current electricity reading
                              if (tenant.lastElectricityReading != null) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.amber.withOpacity(0.2),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    'Last: ${tenant.lastElectricityReading!.toStringAsFixed(0)} units',
                                    style: TextStyle(
                                      color: Colors.amber[700],
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ],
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
                // FIXED: Enhanced arrear information display
                _buildArrearInfo(tenant),
              ],
            ),
          ),
          // Form Content
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildElectricitySection(tenant),
                const SizedBox(height: 24),
                _buildExtraChargesSection(tenant),
                if (_showCalculationPreview(tenant)) ...[
                  const SizedBox(height: 20),
                  _buildTotalPreview(tenant),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  // FIXED: Enhanced arrear information display with better tracking
  Widget _buildArrearInfo(Tenant tenant) {
    final billProvider = Provider.of<BillProvider>(context, listen: false);
    final totalPendingAmount = billProvider.getTotalPendingAmountForTenant(
      tenant.id,
      DateTime.now(),
    );

    if (totalPendingAmount <= 0) return const SizedBox.shrink();

    // Get the bills contributing to arrears
    final pendingBills = billProvider.bills
        .where((b) =>
    b.tenantId == tenant.id &&
        b.generatedDate.isBefore(DateTime.now()) &&
        b.status != 'paid' &&
        b.status != 'arrear_settled')
        .toList();

    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.orange.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.orange.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.warning_amber, color: Colors.orange[700], size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Previous Pending Amount',
                      style: TextStyle(
                        color: Colors.orange[700],
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      '₹${totalPendingAmount.toStringAsFixed(0)}',
                      style: TextStyle(
                        color: Colors.orange[800],
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'From ${pendingBills.length} bill(s)',
                  style: TextStyle(
                    color: Colors.orange[700],
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          if (pendingBills.length > 1) ...[
            const SizedBox(height: 8),
            Text(
              'Bills: ${pendingBills.map((b) => b.billMonth).join(', ')}',
              style: TextStyle(
                color: Colors.orange[600],
                fontSize: 11,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildElectricitySection(Tenant tenant) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: 'Electricity Readings',
          icon: Icons.electric_meter,
          iconColor: Colors.amber[600],
        ),
        const SizedBox(height: 16),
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
                  const SizedBox(height: 4),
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
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                    keyboardType: TextInputType.number,
                    readOnly: true, // FIXED: Make previous reading read-only since it comes from tenant data
                    style: TextStyle(
                      color: Colors.grey[700],
                      fontWeight: FontWeight.w600,
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) return 'Required';
                      if (double.tryParse(value) == null) return 'Invalid';
                      return null;
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.arrow_forward, color: Colors.blue, size: 20),
            ),
            const SizedBox(width: 16),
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
                  const SizedBox(height: 4),
                  TextFormField(
                    controller: _currentReadingControllers[tenant.id],
                    decoration: InputDecoration(
                      hintText: 'Enter current reading',
                      suffixText: 'units',
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.blue.withOpacity(0.3)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Theme.of(context).primaryColor, width: 2),
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      if (value == null || value.isEmpty) return 'Required';
                      if (double.tryParse(value) == null) return 'Invalid';
                      double current = double.parse(value);
                      String? prevText = _previousReadingControllers[tenant.id]?.text;
                      if (prevText != null && prevText.isNotEmpty) {
                        double previous = double.tryParse(prevText) ?? 0;
                        if (current < previous) {
                          return 'Current reading must be ≥ previous reading';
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
        if (_canCalculateElectricity(tenant.id)) ...[
          const SizedBox(height: 12),
          ElectricityReadingDisplay(
            previousReading: _getPreviousReading(tenant.id),
            currentReading: _getCurrentReading(tenant.id),
            unitsConsumed: _calculateUnits(tenant.id),
            ratePerUnit: _electricityRate,
            totalAmount: _calculateElectricityAmount(tenant.id),
          ),
        ],
      ],
    );
  }

  Widget _buildExtraChargesSection(Tenant tenant) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: 'Additional Charges',
          icon: Icons.add_business,
          iconColor: Colors.purple[600],
          trailing: SecondaryButton(
            text: 'Add Charge',
            icon: Icons.add_circle,
            onPressed: () => _addExtraCharge(tenant.id),
          ),
        ),
        const SizedBox(height: 12),
        if (_extraCharges[tenant.id]!.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey[50],
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey[300]!),
            ),
            child: Column(
              children: [
                Icon(Icons.receipt_long_outlined, color: Colors.grey[400], size: 32),
                const SizedBox(height: 8),
                Text(
                  'No additional charges',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontWeight: FontWeight.w500,
                  ),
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
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[300]!),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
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
              const Spacer(),
              IconButtonCustom(
                icon: Icons.remove_circle,
                onPressed: () => _removeExtraCharge(tenantId, index),
                color: Colors.red,
                size: 20,
              ),
            ],
          ),
          const SizedBox(height: 8),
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
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                  validator: (value) {
                    if (charge['amount']!.text.isNotEmpty &&
                        (value == null || value.isEmpty)) {
                      return 'Description required';
                    }
                    return null;
                  },
                ),
              ),
              const SizedBox(width: 12),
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
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                  keyboardType: TextInputType.number,
                  validator: (value) {
                    if (charge['label']!.text.isNotEmpty &&
                        (value == null || value.isEmpty)) {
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

    // FIXED: Get pending amounts with proper tracking
    final billProvider = Provider.of<BillProvider>(context, listen: false);
    final totalPendingAmount = billProvider.getTotalPendingAmountForTenant(
        tenant.id,
        DateTime.now()
    );

    return CalculationPreview(
      rentAmount: tenant.currentRent,
      electricityAmount: electricityAmount,
      extraAmount: extraAmount,
      pendingAmount: totalPendingAmount,
    );
  }

  // Calculation helper methods using CalculationService
  bool _canCalculateElectricity(String tenantId) {
    final prevText = _previousReadingControllers[tenantId]?.text;
    final currText = _currentReadingControllers[tenantId]?.text;
    return CalculationService.canCalculateElectricity(prevText, currText);
  }

  double _getPreviousReading(String tenantId) {
    return double.tryParse(_previousReadingControllers[tenantId]?.text ?? '0') ?? 0;
  }

  double _getCurrentReading(String tenantId) {
    return double.tryParse(_currentReadingControllers[tenantId]?.text ?? '0') ?? 0;
  }

  double _calculateUnits(String tenantId) {
    return _getCurrentReading(tenantId) - _getPreviousReading(tenantId);
  }

  double _calculateElectricityAmount(String tenantId) {
    return _calculateUnits(tenantId) * _electricityRate;
  }

  double _calculateExtraChargesTotal(String tenantId) {
    return _extraCharges[tenantId]?.fold(0.0, (sum, charge) {
      final amount = double.tryParse(charge['amount']?.text ?? '0') ?? 0;
      return sum! + amount;
    }) ?? 0.0;
  }

  bool _showCalculationPreview(Tenant tenant) {
    return _canCalculateElectricity(tenant.id) || _calculateExtraChargesTotal(tenant.id) > 0;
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
      final charge = _extraCharges[tenantId]![index];
      charge['label']?.dispose();
      charge['amount']?.dispose();
      _extraCharges[tenantId]!.removeAt(index);
    });
  }

  // FIXED: Enhanced bill generation with proper arrear tracking AND electricity reading update
  Future<void> _generateBills() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final tenantProvider = Provider.of<TenantProvider>(context, listen: false);
      final billProvider = Provider.of<BillProvider>(context, listen: false);
      final paymentProvider = Provider.of<PaymentProvider>(context, listen: false);

      int billsGenerated = 0;
      final now = DateTime.now();
      final billMonth = '${now.year}-${now.month.toString().padLeft(2, '0')}';
      final dueDate = now.add(const Duration(days: 10));

      for (final tenant in tenantProvider.tenants) {
        try {
          // Get electricity reading if provided
          ElectricityReading? electricityReading;
          if (_canCalculateElectricity(tenant.id)) {
            electricityReading = ElectricityReading(
              previousReading: _getPreviousReading(tenant.id),
              currentReading: _getCurrentReading(tenant.id),
              unitsConsumed: _calculateUnits(tenant.id),
              ratePerUnit: _electricityRate,
            );
          }

          // Get extra charges
          final extraCharges = <ExtraCharge>[];
          for (final charge in _extraCharges[tenant.id]!) {
            final label = charge['label']?.text ?? '';
            final amountText = charge['amount']?.text ?? '';
            if (label.isNotEmpty && amountText.isNotEmpty) {
              final amount = double.tryParse(amountText) ?? 0;
              if (amount > 0) {
                extraCharges.add(ExtraCharge(label: label, amount: amount));
              }
            }
          }

          // CRITICAL FIX: Pass tenant provider to bill generation for electricity reading update
          final bill = await billProvider.generateBillWithArrears(
            tenantId: tenant.id,
            billMonth: billMonth,
            rentAmount: tenant.currentRent,
            electricityAmount: _calculateElectricityAmount(tenant.id),
            extraCharges: extraCharges,
            generatedDate: now,
            dueDate: dueDate,
            electricityReading: electricityReading,
            tenantProvider: tenantProvider, // FIXED: Pass tenant provider for electricity update
          );

          billsGenerated++;
          print('Generated bill for ${tenant.name}: ${bill.id}');

          // Update tenant consolidated amounts
          await tenantProvider.updateTenantConsolidatedAmounts(
            tenant.id,
            billProvider.bills,
            paymentProvider.payments,
          );
        } catch (e) {
          print('Error generating bill for ${tenant.name}: $e');
        }
      }

      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.white),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('$billsGenerated bills generated successfully!'),
                    Text(
                      'Electricity readings updated for next billing cycle',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white.withOpacity(0.8),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 4),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 5),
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
          chargeMap.values.forEach((controller) => controller.dispose());
        });
      });
    } catch (e) {
      print('Error disposing controllers: $e');
    }
    super.dispose();
  }
}

// Template components for the screen
class GradientCard extends StatelessWidget {
  final Widget child;
  final List<Color> gradientColors;

  const GradientCard({Key? key, required this.child, required this.gradientColors}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: gradientColors),
      ),
      padding: const EdgeInsets.all(20),
      child: child,
    );
  }
}

class SectionHeader extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color? iconColor;
  final Widget? trailing;

  const SectionHeader({Key? key, required this.title, required this.icon, this.iconColor, this.trailing}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: iconColor ?? Theme.of(context).primaryColor),
        const SizedBox(width: 8),
        Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
        if (trailing != null) ...[
          const Spacer(),
          trailing!,
        ],
      ],
    );
  }
}

class ElectricityReadingDisplay extends StatelessWidget {
  final double previousReading;
  final double currentReading;
  final double unitsConsumed;
  final double ratePerUnit;
  final double totalAmount;

  const ElectricityReadingDisplay({
    Key? key,
    required this.previousReading,
    required this.currentReading,
    required this.unitsConsumed,
    required this.ratePerUnit,
    required this.totalAmount,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.amber.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.amber.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Units Consumed: ${unitsConsumed.toStringAsFixed(0)}'),
              Text('Total: ₹${totalAmount.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
        ],
      ),
    );
  }
}

class CalculationPreview extends StatelessWidget {
  final double rentAmount;
  final double electricityAmount;
  final double extraAmount;
  final double pendingAmount;

  const CalculationPreview({
    Key? key,
    required this.rentAmount,
    required this.electricityAmount,
    required this.extraAmount,
    required this.pendingAmount,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final total = rentAmount + electricityAmount + extraAmount + pendingAmount;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.green.withOpacity(0.1), Colors.blue.withOpacity(0.1)],
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.green.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          const Text('Bill Preview', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 12),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('Rent'), Text('₹${rentAmount.toStringAsFixed(0)}')
          ]),
          if (electricityAmount > 0)
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const Text('Electricity'), Text('₹${electricityAmount.toStringAsFixed(0)}')
            ]),
          if (extraAmount > 0)
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const Text('Extra Charges'), Text('₹${extraAmount.toStringAsFixed(0)}')
            ]),
          if (pendingAmount > 0)
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text('Previous Pending', style: TextStyle(color: Colors.orange[700])),
              Text('₹${pendingAmount.toStringAsFixed(0)}', style: TextStyle(color: Colors.orange[700]))
            ]),
          const Divider(),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('Total Amount', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            Text('₹${total.toStringAsFixed(0)}', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.green[700]))
          ]),
        ],
      ),
    );
  }
}

// Placeholder classes for missing widgets
class LoadingButton extends StatelessWidget {
  final String text;
  final String loadingText;
  final bool isLoading;
  final IconData? icon;
  final VoidCallback? onPressed;

  const LoadingButton({
    Key? key,
    required this.text,
    required this.loadingText,
    required this.isLoading,
    this.icon,
    this.onPressed,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: isLoading ? null : onPressed,
      child: isLoading
          ? Row(mainAxisSize: MainAxisSize.min, children: [
        const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
        const SizedBox(width: 8),
        Text(loadingText),
      ])
          : icon != null
          ? Row(mainAxisSize: MainAxisSize.min, children: [Icon(icon), const SizedBox(width: 8), Text(text)])
          : Text(text),
    );
  }
}

class SecondaryButton extends StatelessWidget {
  final String text;
  final IconData? icon;
  final VoidCallback? onPressed;

  const SecondaryButton({Key? key, required this.text, this.icon, this.onPressed}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onPressed,
      child: icon != null
          ? Row(mainAxisSize: MainAxisSize.min, children: [Icon(icon), const SizedBox(width: 8), Text(text)])
          : Text(text),
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const EmptyState({Key? key, required this.icon, required this.title, required this.subtitle}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          Text(subtitle, style: TextStyle(color: Colors.grey[600])),
        ],
      ),
    );
  }
}

class IconButtonCustom extends StatelessWidget {
  final IconData icon;
  final VoidCallback onPressed;
  final Color? color;
  final double? size;

  const IconButtonCustom({Key? key, required this.icon, required this.onPressed, this.color, this.size}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return IconButton(icon: Icon(icon, color: color, size: size), onPressed: onPressed);
  }
}

class ClassyCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;

  const ClassyCard({Key? key, required this.child, this.padding}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey[300]!),
      ),
      child: padding != null ? Padding(padding: padding!, child: child) : child,
    );
  }
}