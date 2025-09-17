import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/tenant.dart';
import '../models/bill.dart';
import '../models/payment.dart';
import '../providers/bill_provider.dart';
import '../providers/payment_provider.dart';
import '../providers/tenant_provider.dart';
import 'templates/templates.dart';

class AddPaymentScreen extends StatefulWidget {
  final Tenant tenant;
  final Bill? specificBill; // If payment is for a specific bill

  const AddPaymentScreen({
    Key? key,
    required this.tenant,
    this.specificBill,
  }) : super(key: key);

  @override
  _AddPaymentScreenState createState() => _AddPaymentScreenState();
}

class _AddPaymentScreenState extends State<AddPaymentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _notesController = TextEditingController();
  DateTime _paymentDate = DateTime.now();
  String _paymentMethod = 'cash';
  Bill? _selectedBill;
  bool _isLoading = false;

  final List<String> _paymentMethods = [
    'cash',
    'online',
    'cheque',
    'bank_transfer',
    'upi',
    'card',
  ];

  @override
  void initState() {
    super.initState();
    _selectedBill = widget.specificBill;
  }

  @override
  void dispose() {
    _amountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Record Payment'),
        actions: [
          LoadingButton(
            text: 'Save',
            loadingText: 'Saving...',
            isLoading: _isLoading,
            icon: Icons.save,
            onPressed: _savePayment,
          ),
        ],
      ),
      body: Consumer<BillProvider>(
        builder: (context, billProvider, child) {
          final unpaidBills = billProvider
              .getBillsForTenant(widget.tenant.id)
              .where((bill) => bill.status != 'paid')
              .toList();

          return Form(
            key: _formKey,
            child: ListView(
              padding: EdgeInsets.all(16),
              children: [
                _buildTenantInfoCard(),
                SizedBox(height: 16),
                _buildPaymentDetailsCard(unpaidBills),
                SizedBox(height: 16),
                if (_selectedBill != null) _buildBillDetailsCard(),
                SizedBox(height: 24),
                PrimaryButton(
                  text: 'Record Payment',
                  isLoading: _isLoading,
                  icon: Icons.payment,
                  onPressed: _savePayment,
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildTenantInfoCard() {
    return ClassyCard(
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: Theme.of(context).primaryColor,
            radius: 25,
            child: Text(
              widget.tenant.name.isNotEmpty ? widget.tenant.name[0].toUpperCase() : 'T',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.tenant.name,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Room ${widget.tenant.roomNumber}',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentDetailsCard(List<Bill> unpaidBills) {
    return ClassyCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Payment Details',
            icon: Icons.payment,
          ),
          SizedBox(height: 20),

          // Bill Selection
          if (widget.specificBill == null) ...[
            Text(
              'Select Bill',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Theme.of(context).primaryColor,
              ),
            ),
            SizedBox(height: 12),
            if (unpaidBills.isEmpty)
              Container(
                padding: EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orange.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info, color: Colors.orange),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'No unpaid bills found for this tenant',
                        style: TextStyle(color: Colors.orange[700]),
                      ),
                    ),
                  ],
                ),
              )
            else
              Container(
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey[300]!),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  children: unpaidBills.map((bill) {
                    final isSelected = _selectedBill?.id == bill.id;
                    return InkWell(
                      onTap: () {
                        setState(() {
                          _selectedBill = bill;
                          // Pre-fill amount with remaining amount if partial
                          if (bill.status == 'partial' && bill.remainingAmount != null) {
                            _amountController.text = bill.remainingAmount!.toStringAsFixed(0);
                          } else {
                            _amountController.text = bill.totalAmount.toStringAsFixed(0);
                          }
                        });
                      },
                      child: Container(
                        padding: EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isSelected ? Theme.of(context).primaryColor.withOpacity(0.1) : null,
                          border: isSelected
                              ? Border.all(color: Theme.of(context).primaryColor, width: 2)
                              : null,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            Radio<Bill>(
                              value: bill,
                              groupValue: _selectedBill,
                              onChanged: (Bill? value) {
                                setState(() {
                                  _selectedBill = value;
                                  if (bill.status == 'partial' && bill.remainingAmount != null) {
                                    _amountController.text = bill.remainingAmount!.toStringAsFixed(0);
                                  } else {
                                    _amountController.text = bill.totalAmount.toStringAsFixed(0);
                                  }
                                });
                              },
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Bill - ${bill.billMonth}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 16,
                                    ),
                                  ),
                                  Text(
                                    'Total: ₹${bill.totalAmount.toStringAsFixed(0)}',
                                    style: TextStyle(color: Colors.grey[600]),
                                  ),
                                  if (bill.status == 'partial')
                                    Text(
                                      'Remaining: ₹${bill.remainingAmount?.toStringAsFixed(0) ?? '0'}',
                                      style: TextStyle(
                                        color: Colors.red[600],
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            StatusChip(status: bill.status),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            SizedBox(height: 20),
          ],

          // Payment Amount
          TextFormField(
            controller: _amountController,
            decoration: InputDecoration(
              labelText: 'Payment Amount *',
              prefixIcon: Icon(Icons.currency_rupee),
              prefixText: '₹ ',
              hintText: 'Enter payment amount',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            keyboardType: TextInputType.numberWithOptions(decimal: true),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Please enter payment amount';
              }

              final amount = double.tryParse(value);
              if (amount == null || amount <= 0) {
                return 'Please enter valid amount';
              }

              if (_selectedBill != null) {
                final maxAmount = _selectedBill!.status == 'partial'
                    ? (_selectedBill!.remainingAmount ?? _selectedBill!.totalAmount)
                    : _selectedBill!.totalAmount;
                if (amount > maxAmount) {
                  return 'Amount cannot exceed ₹${maxAmount.toStringAsFixed(0)}';
                }
              }
              return null;
            },
          ),
          SizedBox(height: 16),

          // Payment Method
          Text(
            'Payment Method',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Theme.of(context).primaryColor,
            ),
          ),
          SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _paymentMethods.map((method) {
              final isSelected = _paymentMethod == method;
              return FilterChip(
                label: Text(_getPaymentMethodLabel(method)),
                selected: isSelected,
                onSelected: (selected) {
                  setState(() {
                    _paymentMethod = method;
                  });
                },
                selectedColor: Theme.of(context).primaryColor.withOpacity(0.2),
                checkmarkColor: Theme.of(context).primaryColor,
              );
            }).toList(),
          ),
          SizedBox(height: 16),

          // Payment Date
          InkWell(
            onTap: _selectPaymentDate,
            child: Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey[300]!),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(Icons.calendar_today, color: Theme.of(context).primaryColor),
                  SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Payment Date',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                      Text(
                        '${_paymentDate.day}/${_paymentDate.month}/${_paymentDate.year}',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: 16),

          // Notes
          TextFormField(
            controller: _notesController,
            decoration: InputDecoration(
              labelText: 'Notes (Optional)',
              prefixIcon: Icon(Icons.note),
              hintText: 'Add any notes about this payment',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            maxLines: 3,
            textCapitalization: TextCapitalization.sentences,
          ),
        ],
      ),
    );
  }

  Widget _buildBillDetailsCard() {
    if (_selectedBill == null) return SizedBox.shrink();

    return ClassyCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Bill Details',
            icon: Icons.receipt,
          ),
          SizedBox(height: 16),
          InfoRow(
            label: 'Bill Month',
            value: _selectedBill!.billMonth,
          ),
          InfoRow(
            label: 'Total Amount',
            value: '₹${_selectedBill!.totalAmount.toStringAsFixed(0)}',
          ),
          if (_selectedBill!.paidAmount != null)
            InfoRow(
              label: 'Already Paid',
              value: '₹${_selectedBill!.paidAmount!.toStringAsFixed(0)}',
              valueColor: Colors.green,
            ),
          if (_selectedBill!.remainingAmount != null)
            InfoRow(
              label: 'Remaining Amount',
              value: '₹${_selectedBill!.remainingAmount!.toStringAsFixed(0)}',
              valueColor: Colors.red,
            ),
          InfoRow(
            label: 'Due Date',
            value: '${_selectedBill!.dueDate.day}/${_selectedBill!.dueDate.month}/${_selectedBill!.dueDate.year}',
          ),
          InfoRow(
            label: 'Status',
            value: _selectedBill!.status.toUpperCase(),
            valueColor: TemplateUtils.getStatusColor(_selectedBill!.status),
          ),
        ],
      ),
    );
  }

  Future<void> _selectPaymentDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _paymentDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null && picked != _paymentDate) {
      setState(() {
        _paymentDate = picked;
      });
    }
  }

  String _getPaymentMethodLabel(String method) {
    switch (method) {
      case 'cash':
        return 'Cash';
      case 'online':
        return 'Online';
      case 'cheque':
        return 'Cheque';
      case 'bank_transfer':
        return 'Bank Transfer';
      case 'upi':
        return 'UPI';
      case 'card':
        return 'Card';
      default:
        return method.toUpperCase();
    }
  }

  // FIXED: Unified payment processing using the same method as bill detail screen
  Future<void> _savePayment() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedBill == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Please select a bill for this payment'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final paymentAmount = double.parse(_amountController.text);
      final notes = _notesController.text.trim();

      // FIXED: Use the same unified payment recording method
      final billProvider = Provider.of<BillProvider>(context, listen: false);
      final tenantProvider = Provider.of<TenantProvider>(context, listen: false);
      final paymentProvider = Provider.of<PaymentProvider>(context, listen: false);

      // Record the payment through BillProvider which handles bill updates
      await billProvider.recordPaymentForBill(
        billId: _selectedBill!.id,
        paymentAmount: paymentAmount,
        paymentDate: _paymentDate,
        paymentMethod: _paymentMethod,
        notes: notes.isNotEmpty ? notes : null,
      );

      // Update tenant consolidated amounts
      await tenantProvider.updateTenantConsolidatedAmounts(
        widget.tenant.id,
        billProvider.bills,
        paymentProvider.payments,
      );

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.check_circle, color: Colors.white),
              SizedBox(width: 8),
              Text('Payment recorded successfully!'),
            ],
          ),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.of(context).pop();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error recording payment: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }
}

// Custom template components (assuming these don't exist)
// class ClassyCard extends StatelessWidget {
//   final Widget child;
//
//   const ClassyCard({Key? key, required this.child}) : super(key: key);
//
//   @override
//   Widget build(BuildContext context) {
//     return Card(
//       elevation: 0,
//       shape: RoundedRectangleBorder(
//         borderRadius: BorderRadius.circular(12),
//         side: BorderSide(color: Colors.grey[300]!),
//       ),
//       child: Padding(
//         padding: EdgeInsets.all(16),
//         child: child,
//       ),
//     );
//   }
// }

// class SectionHeader extends StatelessWidget {
//   final String title;
//   final IconData icon;
//
//   const SectionHeader({Key? key, required this.title, required this.icon}) : super(key: key);
//
//   @override
//   Widget build(BuildContext context) {
//     return Row(
//       children: [
//         Icon(icon, color: Theme.of(context).primaryColor),
//         SizedBox(width: 8),
//         Text(
//           title,
//           style: Theme.of(context).textTheme.titleLarge?.copyWith(
//             fontWeight: FontWeight.bold,
//           ),
//         ),
//       ],
//     );
//   }
// }

// class StatusChip extends StatelessWidget {
//   final String status;
//
//   const StatusChip({Key? key, required this.status}) : super(key: key);
//
//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
//       decoration: BoxDecoration(
//         color: TemplateUtils.getStatusColor(status).withOpacity(0.1),
//         borderRadius: BorderRadius.circular(12),
//         border: Border.all(color: TemplateUtils.getStatusColor(status)),
//       ),
//       child: Text(
//         status.toUpperCase(),
//         style: TextStyle(
//           color: TemplateUtils.getStatusColor(status),
//           fontSize: 12,
//           fontWeight: FontWeight.w600,
//         ),
//       ),
//     );
//   }
// }

class InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const InfoRow({Key? key, required this.label, required this.value, this.valueColor}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(color: Colors.grey[600]),
          ),
          Text(
            value,
            style: TextStyle(
              color: valueColor ?? Colors.black87,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class LoadingButton extends StatelessWidget {
  final String text;
  final String loadingText;
  final bool isLoading;
  final VoidCallback? onPressed;
  final IconData? icon;

  const LoadingButton({
    Key? key,
    required this.text,
    required this.loadingText,
    required this.isLoading,
    this.onPressed,
    this.icon,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: isLoading ? null : onPressed,
      child: isLoading
          ? Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          SizedBox(width: 8),
          Text(loadingText),
        ],
      )
          : icon != null
          ? Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon),
          SizedBox(width: 8),
          Text(text),
        ],
      )
          : Text(text),
    );
  }
}

class PrimaryButton extends StatelessWidget {
  final String text;
  final bool isLoading;
  final IconData? icon;
  final VoidCallback? onPressed;

  const PrimaryButton({
    Key? key,
    required this.text,
    this.isLoading = false,
    this.icon,
    this.onPressed,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        child: isLoading
            ? Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: 8),
            Text('$text...'),
          ],
        )
            : icon != null
            ? Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon),
            SizedBox(width: 8),
            Text(text),
          ],
        )
            : Text(text),
      ),
    );
  }
}

// class TemplateUtils {
//   static Color getStatusColor(String status) {
//     switch (status.toLowerCase()) {
//       case 'paid':
//         return Colors.green;
//       case 'partial':
//         return Colors.blue;
//       case 'overdue':
//         return Colors.red;
//       case 'pending':
//         return Colors.orange;
//       default:
//         return Colors.grey;
//     }
//   }
// }