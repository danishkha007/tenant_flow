import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'package:screenshot/screenshot.dart';
import '../models/bill.dart';
import '../models/tenant.dart';
import '../providers/bill_provider.dart';
import '../providers/payment_provider.dart';
import '../providers/tenant_provider.dart';
import '../services/storage_service.dart';

class BillDetailScreen extends StatefulWidget {
  final Bill bill;
  final Tenant tenant;

  BillDetailScreen({required this.bill, required this.tenant});

  @override
  _BillDetailScreenState createState() => _BillDetailScreenState();
}

class _BillDetailScreenState extends State<BillDetailScreen> {
  final ScreenshotController _screenshotController = ScreenshotController();
  final StorageService _storageService = StorageService();
  Map<String, dynamic> _ownerSettings = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadOwnerSettings();
  }

  Future<void> _loadOwnerSettings() async {
    try {
      final settings = await _storageService.readSettings();
      setState(() {
        _ownerSettings = settings;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: Text('Bill Details')),
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Bill Details'),
        actions: [
          IconButton(
            icon: Icon(Icons.share),
            onPressed: _shareReceipt,
            tooltip: 'Share Receipt',
          ),
          if (widget.bill.status != 'paid' && !widget.bill.isArrearSettledElsewhere && !widget.bill.isArrearIncludedElsewhere )
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'mark_paid') {
                  _showPaymentDialog();
                } else if (value == 'send_reminder') {
                  _sendReminder();
                }
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: 'mark_paid',
                  child: Row(
                    children: [
                      Icon(Icons.payment, size: 18),
                      SizedBox(width: 8),
                      Text('Mark as Paid'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'send_reminder',
                  child: Row(
                    children: [
                      Icon(Icons.send, size: 18),
                      SizedBox(width: 8),
                      Text('Send Reminder'),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
      body: Screenshot(
        controller: _screenshotController,
        child: SingleChildScrollView(
          child: Container(
            color: Colors.white70,
            child: SingleChildScrollView(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildReceiptHeader(),
                  SizedBox(height: 20),
                  _buildBillDetails(),
                  SizedBox(height: 20),
                  if (widget.bill.electricityReading != null)
                    _buildElectricityDetails(),
                  if (widget.bill.electricityReading != null)
                    SizedBox(height: 20),
                  if (widget.bill.extraCharges.isNotEmpty)
                    _buildExtraChargesDetails(),
                  if (widget.bill.extraCharges.isNotEmpty) SizedBox(height: 20),
                  _buildAmountBreakdown(),
                  SizedBox(height: 24),
                  if (widget.bill.status != 'paid') _buildQRCode(),
                  if (widget.bill.status != 'paid') SizedBox(height: 24),
                  if (widget.bill.status == 'paid' ||
                      widget.bill.status == 'partial')
                    _buildThankYouSection(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildReceiptHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Theme.of(context).primaryColor,
            Theme.of(context).primaryColor.withOpacity(0.8),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          const Text(
            'RENT RECEIPT',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Colors.white,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            width: double.infinity,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              '${widget.tenant.name} - Room No. ${widget.tenant.roomNumber}',
              style: const TextStyle(
                fontSize: 18,
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBillDetails() {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(width: 1, color: Colors.grey),
      ),
      color: Colors.white,
      child: Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                    child: Row(children: [
                      Icon(Icons.calendar_today,
                          color: Theme.of(context).primaryColor, size: 24),
                      SizedBox(width: 12),
                      Text(
                        'Bill Information',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ])
                ),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.blue,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    widget.bill.billMonth,
                    style: const TextStyle(
                      fontSize: 14,
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            Divider(thickness: 1, height: 24),
            _buildInfoRow(
                'Generated Date', _formatDate(widget.bill.generatedDate)),
            _buildInfoRow('Due Date', _formatDate(widget.bill.dueDate)),
            _buildInfoRow('Status', widget.bill.status.toUpperCase(),
                valueColor: _getStatusColor(widget.bill.status),
                valueWeight: FontWeight.bold),
            if (widget.bill.paymentDate != null)
              _buildInfoRow(
                  'Payment Date', _formatDate(widget.bill.paymentDate!)),
            if (widget.bill.paidAmount != null)
              _buildInfoRow(
                'Paid Amount',
                '₹${widget.bill.paidAmount!.toStringAsFixed(0)}',
                valueColor: Colors.green[600],
                valueWeight: FontWeight.w600,
              ),
            if (widget.bill.remainingAmount != null &&
                widget.bill.remainingAmount! > 0)
              _buildInfoRow(
                'Remaining Amount',
                '₹${widget.bill.remainingAmount!.toStringAsFixed(0)}',
                valueColor: Colors.red[600],
                valueWeight: FontWeight.w600,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildElectricityDetails() {
    final reading = widget.bill.electricityReading!;
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(width: 1, color: Colors.grey),
      ),
      color: Colors.white,
      child: Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(Icons.bolt, color: Colors.amber, size: 24),
              SizedBox(width: 12),
              Text(
                'Electricity Details',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ]),
            Divider(thickness: 1, height: 24),
            _buildInfoRow('Previous Reading',
                '${reading.previousReading.toStringAsFixed(0)} units'),
            _buildInfoRow('Current Reading',
                '${reading.currentReading.toStringAsFixed(0)} units'),
            _buildInfoRow('Units Consumed',
                '${reading.unitsConsumed.toStringAsFixed(0)} units'),
            _buildInfoRow('Rate per Unit',
                '₹${reading.ratePerUnit.toStringAsFixed(2)}'),
            Divider(thickness: 1, height: 24),
            _buildInfoRow(
              'Electricity Amount',
              '₹${widget.bill.electricityAmount.toStringAsFixed(0)}',
              valueColor: Colors.amber[700],
              valueWeight: FontWeight.bold,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExtraChargesDetails() {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(width: 1, color: Colors.grey),
      ),
      color: Colors.white,
      child: Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(Icons.add_circle, color: Colors.purple, size: 24),
              SizedBox(width: 12),
              Text(
                'Extra Charges',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ]),
            Divider(thickness: 1, height: 24),
            ...widget.bill.extraCharges.map((charge) =>
                _buildInfoRow(charge.label, '₹${charge.amount.toStringAsFixed(0)}')),
            Divider(thickness: 1, height: 24),
            _buildInfoRow(
              'Total Extra Charges',
              '₹${widget.bill.extraCharges.fold(0.0, (double sum, charge) => sum + charge.amount).toStringAsFixed(0)}',
              valueColor: Colors.purple[700],
              valueWeight: FontWeight.bold,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAmountBreakdown() {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(width: 1, color: Colors.grey),
      ),
      color: Colors.white,
      child: Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(Icons.calculate, color: Theme.of(context).primaryColor, size: 24),
              SizedBox(width: 12),
              Text(
                'Amount Breakdown',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ]),
            Divider(thickness: 1, height: 24),
            _buildInfoRow('Rent Amount', '₹${widget.bill.rentAmount.toStringAsFixed(0)}'),
            _buildInfoRow('Electricity Amount', '₹${widget.bill.electricityAmount.toStringAsFixed(0)}'),
            if (widget.bill.extraCharges.isNotEmpty)
              _buildInfoRow(
                'Extra Charges',
                '₹${widget.bill.extraCharges.fold(0.0, (double sum, charge) => sum + charge.amount).toStringAsFixed(0)}',
              ),
            if (widget.bill.arrearAmount != null && widget.bill.arrearAmount! > 0)
              _buildInfoRow(
                'Previous Arrear',
                '₹${widget.bill.arrearAmount!.toStringAsFixed(0)}',
                valueColor: Colors.red[600],
              ),
            Divider(thickness: 2, height: 24),
            _buildInfoRow(
              'Total Amount',
              '₹${widget.bill.totalAmount.toStringAsFixed(0)}',
              valueColor: Theme.of(context).primaryColor,
              valueWeight: FontWeight.bold,
              valueSize: 18,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQRCode() {
    final upiString = _generateUPIString();
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(width: 1, color: Colors.grey),
      ),
      color: Colors.white,
      child: Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          children: [
            Text(
              'Pay using UPI',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 16),
            Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
              ),
              child: QrImageView(
                data: upiString,
                version: QrVersions.auto,
                size: 200.0,
              ),
            ),
            SizedBox(height: 16),
            Text(
              'Scan to pay ₹${widget.bill.totalAmount.toStringAsFixed(0)}',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildThankYouSection() {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(width: 1, color: Colors.green),
      ),
      color: Colors.green.withOpacity(0.05),
      child: Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          children: [
            Icon(
              Icons.check_circle,
              color: Colors.green,
              size: 48,
            ),
            SizedBox(height: 16),
            Text(
              widget.bill.status == 'paid' ? 'Thank You!' : 'Partial Payment Received',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: Colors.green[700],
              ),
            ),
            SizedBox(height: 8),
            Text(
              widget.bill.status == 'paid'
                  ? 'Payment completed successfully'
                  : 'Balance: ₹${widget.bill.remainingAmount?.toStringAsFixed(0) ?? '0'}',
              style: TextStyle(
                fontSize: 16,
                color: Colors.green[600],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, {
    Color? valueColor,
    FontWeight? valueWeight,
    double? valueSize,
  }) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[700],
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: valueSize ?? 14,
              color: valueColor ?? Colors.grey[900],
              fontWeight: valueWeight ?? FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'paid':
        return Colors.green;
      case 'partial':
        return Colors.blue;
      case 'overdue':
        return Colors.red;
      default:
        return Colors.orange;
    }
  }

  String _generateUPIString() {
    final upiId = _ownerSettings['ownerUPI'] ?? 'owner@upi';
    final ownerName = _ownerSettings['ownerName'] ?? 'Property Owner';
    final amount = widget.bill.totalAmount;
    final billMonth = widget.bill.billMonth;
    final tenantName = widget.tenant.name;
    final roomNumber = widget.tenant.roomNumber;

    return 'upi://pay?pa=$upiId&pn=$ownerName&am=${amount.toStringAsFixed(2)}&cu=INR&tn=Rent for $billMonth - $tenantName (Room $roomNumber)';
  }

  Future<void> _shareReceipt() async {
    try {
      final image = await _screenshotController.capture();
      if (image != null) {
        await Share.shareXFiles(
          [XFile.fromData(image, name: 'receipt_${widget.bill.billMonth}.png', mimeType: 'image/png')],
          text: 'Rent receipt for ${widget.bill.billMonth} - ${widget.tenant.name}',
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error sharing receipt: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showPaymentDialog() {
    showDialog(
      context: context,
      builder: (context) => PaymentDialog(
        bill: widget.bill,
        tenant: widget.tenant,
        onPaymentComplete: () {
          setState(() {
            // Refresh the screen after payment
          });
        },
      ),
    );
  }

  void _sendReminder() {
    final upiString = _generateUPIString();
    Clipboard.setData(ClipboardData(text: upiString));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.copy, color: Colors.white),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                  'Payment link copied! Share it with ${widget.tenant.name}'),
            ),
          ],
        ),
        backgroundColor: Colors.blue,
        action: SnackBarAction(
          label: 'Share',
          textColor: Colors.white,
          onPressed: () {
            Share.share(
              'Hi ${widget.tenant.name},\\n\\nYour rent bill for ${widget.bill.billMonth} is ready.\\nAmount: ₹${widget.bill.totalAmount.toStringAsFixed(0)}\\n\\nPay using UPI: $upiString\\n\\nThank you!',
            );
          },
        ),
      ),
    );
  }
}

// FIXED: Payment Dialog with proper integration
class PaymentDialog extends StatefulWidget {
  final Bill bill;
  final Tenant tenant;
  final VoidCallback onPaymentComplete;

  PaymentDialog({
    required this.bill,
    required this.tenant,
    required this.onPaymentComplete,
  });

  @override
  _PaymentDialogState createState() => _PaymentDialogState();
}

class _PaymentDialogState extends State<PaymentDialog> {
  final _amountController = TextEditingController();
  bool _isFullPayment = true;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _amountController.text = widget.bill.totalAmount.toStringAsFixed(0);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Row(
        children: [
          Icon(Icons.payment, color: Theme.of(context).primaryColor),
          SizedBox(width: 8),
          Text('Record Payment'),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).primaryColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(Icons.receipt, color: Theme.of(context).primaryColor),
                SizedBox(width: 8),
                Text(
                  'Total Bill: ₹${widget.bill.totalAmount.toStringAsFixed(0)}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).primaryColor,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 20),
          RadioListTile<bool>(
            title: Text('Full Payment'),
            subtitle: Text('₹${widget.bill.totalAmount.toStringAsFixed(0)}'),
            value: true,
            groupValue: _isFullPayment,
            onChanged: (value) {
              setState(() {
                _isFullPayment = value!;
                _amountController.text =
                    widget.bill.totalAmount.toStringAsFixed(0);
              });
            },
          ),
          RadioListTile<bool>(
            title: Text('Partial Payment'),
            subtitle: Text('Enter custom amount'),
            value: false,
            groupValue: _isFullPayment,
            onChanged: (value) {
              setState(() {
                _isFullPayment = value!;
                if (!_isFullPayment) {
                  _amountController.clear();
                }
              });
            },
          ),
          SizedBox(height: 16),
          TextFormField(
            controller: _amountController,
            decoration: InputDecoration(
              labelText: 'Payment Amount',
              prefixText: '₹ ',
              border:
              OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              enabled: !_isFullPayment,
            ),
            keyboardType: TextInputType.number,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _isLoading ? null : () => Navigator.of(context).pop(),
          child: Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _isLoading ? null : _processPayment,
          child: _isLoading
              ? Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              SizedBox(width: 8),
              Text('Processing...'),
            ],
          )
              : Text('Record Payment'),
        ),
      ],
    );
  }

  // FIXED: Enhanced payment processing with proper provider integration
  Future<void> _processPayment() async {
    final paidAmount = double.tryParse(_amountController.text) ?? 0;
    if (paidAmount <= 0 || paidAmount > widget.bill.totalAmount) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Invalid payment amount'),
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
      final paymentProvider = Provider.of<PaymentProvider>(context, listen: false);

      // FIXED: Use the corrected payment recording method
      await billProvider.recordPaymentForBill(
        billId: widget.bill.id,
        paymentAmount: paidAmount,
        paymentDate: DateTime.now(),
        paymentMethod: 'cash',
        notes: 'Payment recorded via bill detail screen',
      );

      // Update tenant consolidated amounts
      await tenantProvider.updateTenantConsolidatedAmounts(
        widget.tenant.id,
        billProvider.bills,
        paymentProvider.payments,
      );

      Navigator.of(context).pop();

      final status = paidAmount >= widget.bill.totalAmount ? 'paid' : 'partial';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.check_circle, color: Colors.white),
              SizedBox(width: 8),
              Expanded(
                child: Text(status == 'paid'
                    ? 'Bill marked as paid!'
                    : 'Partial payment of ₹${paidAmount.toStringAsFixed(0)} recorded!'),
              ),
            ],
          ),
          backgroundColor: Colors.green,
        ),
      );

      widget.onPaymentComplete();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error processing payment: $e'),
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
    _amountController.dispose();
    super.dispose();
  }
}