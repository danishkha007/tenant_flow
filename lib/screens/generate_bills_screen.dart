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
        _previousReadingControllers[tenant.id] = TextEditingController(
            text: tenant.lastElectricityReading?.toString() ?? '0');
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
          // Tenant Header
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
            child: Row(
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
                      contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                    keyboardType: TextInputType.number,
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
                      hintText: '0',
                      suffixText: 'units',
                      filled: true,
                      fillColor: Colors.grey[50],
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      if (value == null || value.isEmpty) return 'Required';
                      if (double.tryParse(value) == null) return 'Invalid';

                      double current = double.parse(value);
                      String? prevText = _previousReadingControllers[tenant.id]?.text;
                      if (prevText != null && prevText.isNotEmpty) {
                        double previous = double.tryParse(prevText) ?? 0;
                        // IMPROVED: Validation to ensure current reading >= previous reading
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

    // IMPROVED: Get ALL pending amounts for this tenant
    final billProvider = Provider.of<BillProvider>(context, listen: false);
    final totalPendingAmount = billProvider.getTotalPendingAmountForTenant(
        tenant.id,
        DateTime.now()
    );

    return CalculationPreview(
      rentAmount: tenant.currentRent,
      electricityAmount: electricityAmount,
      extraAmount: extraAmount,
      pendingAmount: totalPendingAmount, // Use total pending instead of single arrear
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
    return CalculationService.calculateUnitsConsumed(
      _getPreviousReading(tenantId),
      _getCurrentReading(tenantId),
    );
  }

  double _calculateElectricityAmount(String tenantId) {
    return CalculationService.calculateElectricityAmount(
      _calculateUnits(tenantId),
      _electricityRate,
    );
  }

  double _calculateExtraChargesTotal(String tenantId) {
    return CalculationService.calculateExtraChargesTotal(_extraCharges[tenantId] ?? []);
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
      final charges = _extraCharges[tenantId]!;
      charges[index]['label']!.dispose();
      charges[index]['amount']!.dispose();
      charges.removeAt(index);
    });
  }

  Future<void> _generateBills() async {
    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fix the errors above'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // IMPROVED: Additional validation for electricity readings
    final tenantProvider = Provider.of<TenantProvider>(context, listen: false);
    for (final tenant in tenantProvider.tenants) {
      final previousReading = _getPreviousReading(tenant.id);
      final currentReading = _getCurrentReading(tenant.id);

      if (currentReading < previousReading) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: Current reading for ${tenant.name} (${currentReading}) cannot be less than previous reading (${previousReading})'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 4),
          ),
        );
        return;
      }
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final billProvider = Provider.of<BillProvider>(context, listen: false);
      final paymentProvider = Provider.of<PaymentProvider>(context, listen: false);
      int billsGenerated = 0;

      for (final tenant in tenantProvider.tenants) {
        try {
          final previousReading = _getPreviousReading(tenant.id);
          final currentReading = _getCurrentReading(tenant.id);

          final unitsConsumed = CalculationService.calculateUnitsConsumed(
            previousReading,
            currentReading,
          );

          final electricityAmount = CalculationService.calculateElectricityAmount(
            unitsConsumed,
            _electricityRate,
          );

          // Process extra charges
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

          // IMPROVED: Get ALL pending amounts for this tenant
          final totalPendingAmount = billProvider.getTotalPendingAmountForTenant(
            tenant.id,
            DateTime.now(),
          );

          final totalAmount = CalculationService.calculateBillTotal(
            rentAmount: tenant.currentRent,
            electricityAmount: electricityAmount,
            extraCharges: extraCharges,
            arrearAmount: totalPendingAmount, // Use total pending amount
          );

          final electricityReading = ElectricityReading(
            previousReading: previousReading,
            currentReading: currentReading,
            unitsConsumed: unitsConsumed,
            ratePerUnit: _electricityRate,
          );

          final bill = Bill(
            id: '${DateTime.now().millisecondsSinceEpoch}_${tenant.id}',
            tenantId: tenant.id,
            billMonth: CalculationService.generateBillMonth(),
            rentAmount: tenant.currentRent,
            electricityAmount: electricityAmount,
            extraCharges: extraCharges,
            totalAmount: totalAmount,
            generatedDate: DateTime.now(),
            dueDate: CalculationService.generateDueDate(),
            status: 'pending',
            electricityReading: electricityReading,
            arrearAmount: totalPendingAmount > 0 ? totalPendingAmount : null,
          );

          await billProvider.generateBill(bill);

          // Update tenant with latest reading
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
            pendingAmount: 0.0, // Clear pending amount since it's now in the new bill
          );

          await tenantProvider.updateTenant(updatedTenant);
          billsGenerated++;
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
          chargeMap.values.forEach((controller) => controller.dispose());
        });
      });
    } catch (e) {
      print('Error disposing controllers: $e');
    }
    super.dispose();
  }
}
