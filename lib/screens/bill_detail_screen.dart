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
          if (widget.bill.status != 'paid')
            PopupMenuButton(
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
                  // SizedBox(height: 24),
                  // _buildTenantInfo(),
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
          // Icon(
          //   Icons.receipt_long,
          //   size: 48,
          //   color: Colors.white,
          // ),
          // SizedBox(height: 16, width: null,),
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
          )
          // Text(
          //   _ownerSettings['ownerName'] ?? 'Property Owner',
          //   style: TextStyle(
          //     fontSize: 18,
          //     color: Colors.white.withOpacity(0.9),
          //     fontWeight: FontWeight.w500,
          //   ),
          // ),
          // SizedBox(height: 16),
          //     Container(
          //       padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          //       decoration: BoxDecoration(
          //         color: Colors.white.withOpacity(0.2),
          //         borderRadius: BorderRadius.circular(20),
          //       ),
          //       child: Text(
          //         'Room No. ${widget.tenant.roomNumber}',
          //         style: const TextStyle(
          //           fontSize: 18,
          //           color: Colors.white,
          //           fontWeight: FontWeight.w600,
          //         ),
          //       ),
          // )
        ],
      ),
    );
  }

  Widget _buildTenantInfo() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      width: double.infinity,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        '${widget.tenant.name} - Room No. ${widget.tenant.roomNumber}',
        style: const TextStyle(
          fontSize: 18,
          color: Colors.white,
          fontWeight: FontWeight.w900,
        ),
      ),
    );

    //   Card(
    //   elevation: 3,
    //   shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    //   child: Padding(
    //     padding: EdgeInsets.all(20),
    //     child: Column(
    //       crossAxisAlignment: CrossAxisAlignment.start,
    //       children: [
    //         Row(
    //           children: [
    //             Icon(Icons.person, color: Theme.of(context).primaryColor, size: 24),
    //             SizedBox(width: 12),
    //             Align(alignment: Alignment.centerLeft),
    //             Text(
    //               'Tenant Information',
    //               style: Theme.of(context).textTheme.titleLarge?.copyWith(
    //                 fontWeight: FontWeight.bold,
    //               ),
    //             ),
    //           ],
    //         ),
    //         SizedBox(height: 16),
    //         _buildInfoRow('Name', widget.tenant.name),
    //         _buildInfoRow('Room Number', widget.tenant.roomNumber),
    //         _buildInfoRow('Phone', widget.tenant.phone),
    //         _buildInfoRow('Email', widget.tenant.email),
    //       ],
    //     ),
    //   ),
    // );
  }

  Widget _buildBillDetails() {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(width: 1, color: Colors.grey)),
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
                ])),
                // SizedBox(width: 12),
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
      color: Colors.white,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(width: 1, color: Colors.grey)),
      child: Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.electric_bolt, color: Colors.amber[600], size: 24),
                SizedBox(width: 12),
                Text(
                  'Electricity Usage',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ],
            ),
            SizedBox(height: 20),
            Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.blue.withOpacity(0.1),
                    Colors.green.withOpacity(0.1)
                  ],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          'Previous Reading',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          '${reading.previousReading.toStringAsFixed(0)}',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.blue[700],
                          ),
                        ),
                        Text('units',
                            style: TextStyle(
                                fontSize: 12, color: Colors.grey[600])),
                      ],
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.grey[200],
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.arrow_forward, color: Colors.grey[600]),
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          'Current Reading',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          '${reading.currentReading.toStringAsFixed(0)}',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.green[700],
                          ),
                        ),
                        Text('units',
                            style: TextStyle(
                                fontSize: 12, color: Colors.grey[600])),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 16),
            _buildInfoRow(
              'Units Consumed',
              '${reading.unitsConsumed.toStringAsFixed(0)} units',
              valueColor: Theme.of(context).primaryColor,
              valueWeight: FontWeight.bold,
            ),
            _buildInfoRow('Rate per Unit',
                '₹${reading.ratePerUnit.toStringAsFixed(2)} / kWh'),
            Divider(thickness: 1, height: 24),
            _buildInfoRow(
              'Electricity Bill',
              '₹${widget.bill.electricityAmount.toStringAsFixed(0)}',
              valueColor: Colors.green[600],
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
          side: BorderSide(width: 1, color: Colors.grey)),
      color: Colors.white,
      child: Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.add_business, color: Colors.purple[600], size: 24),
                SizedBox(width: 12),
                Text(
                  'Additional Charges',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ],
            ),
            SizedBox(height: 16),
            ...widget.bill.extraCharges.map((charge) => Container(
                  margin: EdgeInsets.only(bottom: 12),
                  padding: EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    // color: Colors.purple.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(8),
                    // border: Border.all(
                    //   width: 4,
                    //   color: Colors.purple,
                    // ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          charge.label,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 16,
                          ),
                        ),
                      ),
                      Text(
                        '₹${charge.amount.toStringAsFixed(0)}',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: Colors.purple[700],
                        ),
                      ),
                    ],
                  ),
                )),
            Divider(thickness: 1, height: 24),
            _buildInfoRow(
              'Total Additional Charges',
              '₹${widget.bill.extraCharges.fold(0.0, (double sum, charge) => sum + charge.amount).toStringAsFixed(0)}',
              valueColor: Colors.purple[600],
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
          side: BorderSide(width: 1, color: Colors.grey)),
      color: Colors.white,
      child: Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.calculate,
                    color: Theme.of(context).primaryColor, size: 24),
                SizedBox(width: 12),
                Text(
                  'Payment Summary',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ],
            ),
            SizedBox(height: 20),

            _buildAmountRow('Monthly Rent', widget.bill.rentAmount),
            _buildAmountRow('Electricity Bill', widget.bill.electricityAmount),
            if (widget.bill.extraCharges.isNotEmpty)
              _buildAmountRow(
                  'Additional Charges',
                  widget.bill.extraCharges
                      .fold(0.0, (sum, charge) => sum + charge.amount)),

            // Show arrear information
            if (widget.bill.hasArrear) ...[
              Container(
                margin: EdgeInsets.symmetric(vertical: 8),
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: widget.bill.isArrearPaid
                      ? Colors.green.withOpacity(0.1)
                      : Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color:
                        widget.bill.isArrearPaid ? Colors.green : Colors.orange,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          widget.bill.isArrearPaid
                              ? Icons.check_circle
                              : Icons.schedule,
                          size: 16,
                          color: widget.bill.isArrearPaid
                              ? Colors.green
                              : Colors.orange,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Previous Month Arrear',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: widget.bill.isArrearPaid
                                ? Colors.green[700]
                                : Colors.orange[700],
                          ),
                        ),
                        Spacer(),
                        Text(
                          '₹${widget.bill.arrearAmount!.toStringAsFixed(0)}',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: widget.bill.isArrearPaid
                                ? Colors.green[700]
                                : Colors.orange[700],
                          ),
                        ),
                      ],
                    ),
                    if (widget.bill.isArrearPaid) ...[
                      SizedBox(height: 4),
                      Text(
                        'Paid on ${_formatDate(widget.bill.arrearPaidDate!)}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.green[600],
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],

            Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Divider(thickness: 2),
            ),

            Container(
              padding: EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Theme.of(context).primaryColor.withOpacity(0.1),
                    Theme.of(context).primaryColor.withOpacity(0.05),
                  ],
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'TOTAL AMOUNT',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).primaryColor,
                    ),
                  ),
                  Text(
                    '₹${widget.bill.totalAmount.toStringAsFixed(0)}',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).primaryColor,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQRCode() {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(width: 1, color: Colors.grey)),
      color: Colors.white,
      child: Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              children: [
                Icon(Icons.qr_code_2,
                    color: Theme.of(context).primaryColor, size: 24),
                SizedBox(width: 12),
                Text(
                  'Scan to Pay',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ],
            ),
            SizedBox(height: 20),
            Container(
              padding: EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.2),
                    blurRadius: 10,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: QrImageView(
                data: _generateUPIString(),
                version: QrVersions.auto,
                size: 200.0,
                backgroundColor: Colors.white,
                foregroundColor: Colors.black,
              ),
            ),
            SizedBox(height: 20),
            Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.smartphone, size: 20, color: Colors.blue[700]),
                      SizedBox(width: 8),
                      Text(
                        'Scan with any UPI app',
                        style: TextStyle(
                          color: Colors.blue[700],
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 8),
                  Text(
                    'UPI ID: ${_ownerSettings['ownerUPI'] ?? 'owner@upi'}',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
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
          side: BorderSide(width: 1, color: Colors.grey)),
      color: Colors.white,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(24),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Colors.green.withOpacity(0.1),
              Colors.green.withOpacity(0.05),
            ],
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(
              Icons.verified,
              color: Colors.green,
              size: 48,
            ),
            SizedBox(height: 16),
            Text(
              widget.bill.status == 'paid'
                  ? 'Thank you for your payment!'
                  : 'Thank you for your partial payment!',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.green[700],
              ),
              textAlign: TextAlign.center,
            ),
            if (widget.bill.status == 'partial') ...[
              SizedBox(height: 12),
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orange),
                ),
                child: Column(
                  children: [
                    Text(
                      'Remaining Balance',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.orange[700],
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      '₹${widget.bill.remainingAmount!.toStringAsFixed(0)}',
                      style: TextStyle(
                        fontSize: 18,
                        color: Colors.orange[700],
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Will be added to next month\'s bill',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.orange[600],
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            SizedBox(height: 20),
            Divider(),
            SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Column(
                  children: [
                    Icon(Icons.phone, size: 16, color: Colors.grey[600]),
                    SizedBox(height: 4),
                    Text(
                      _ownerSettings['ownerPhone'] ?? '9999999999',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                Column(
                  children: [
                    Icon(Icons.access_time, size: 16, color: Colors.grey[600]),
                    SizedBox(height: 4),
                    Text(
                      _formatDate(DateTime.now()),
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value,
      {Color? valueColor, FontWeight? valueWeight}) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
              '$label:',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: Colors.grey[700],
                fontSize: 14,
              ),
            ),
          Text(
              value,
              style: TextStyle(
                color: valueColor ?? Colors.grey[800],
                fontWeight: valueWeight ?? FontWeight.w500,
                fontSize: 14,
              ),
          ),
        ],
      ),
    );
  }

  Widget _buildAmountRow(String label, double amount, {bool isTotal = false}) {
    if (amount <= 0) return Container();

    return Padding(
      padding: EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontWeight: isTotal ? FontWeight.bold : FontWeight.w500,
              fontSize: isTotal ? 16 : 14,
              color: Colors.grey[700],
            ),
          ),
          Text(
            '₹${amount.toStringAsFixed(0)}',
            style: TextStyle(
              fontWeight: isTotal ? FontWeight.bold : FontWeight.w600,
              fontSize: isTotal ? 16 : 14,
              color:
                  isTotal ? Theme.of(context).primaryColor : Colors.grey[800],
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  String _generateUPIString() {
    final ownerUPI = _ownerSettings['ownerUPI'] ?? 'owner@upi';
    final ownerName = _ownerSettings['ownerName'] ?? 'Property Owner';
    final amount = widget.bill.totalAmount;
    final note =
        'Rent Payment ${widget.bill.billMonth} - ${widget.tenant.name}';

    return 'upi://pay?pa=$ownerUPI&pn=$ownerName&am=$amount&cu=INR&tn=$note';
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'paid':
        return Colors.green;
      case 'pending':
        return Colors.orange;
      case 'overdue':
        return Colors.red;
      case 'partial':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }

  final GlobalKey globalKey = GlobalKey();
  Future<void> _shareReceipt() async {
    try {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white)),
              ),
              SizedBox(width: 12),
              Text('Creating receipt image...'),
            ],
          ),
          duration: Duration(seconds: 2),
        ),
      );

      final uint8List = await _screenshotController
          .captureFromLongWidget(_buildBillDetails());
      if (uint8List != null) {
        await Share.shareXFiles(
          [
            XFile.fromData(
              uint8List,
              name:
                  'rent_receipt_${widget.tenant.name}_${widget.bill.billMonth.replaceAll('-', '_')}.png',
              mimeType: 'image/png',
            )
          ],
          text:
              'Rent Receipt for ${widget.tenant.name} - ${widget.bill.billMonth}\nAmount: ₹${widget.bill.totalAmount.toStringAsFixed(0)}',
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.error, color: Colors.white),
              SizedBox(width: 8),
              Text('Error sharing receipt: $e'),
            ],
          ),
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
          setState(() {}); // Refresh the screen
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
              'Hi ${widget.tenant.name},\n\nYour rent bill for ${widget.bill.billMonth} is ready.\nAmount: ₹${widget.bill.totalAmount.toStringAsFixed(0)}\n\nPay using UPI: $upiString\n\nThank you!',
            );
          },
        ),
      ),
    );
  }
}

// Payment Dialog with Full/Partial Payment Options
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
      final tenantProvider =
          Provider.of<TenantProvider>(context, listen: false);

      final remainingAmount = widget.bill.totalAmount - paidAmount;
      final status = remainingAmount > 0 ? 'partial' : 'paid';

      await billProvider.updateBillStatus(
        widget.bill.id,
        status,
        paymentDate: DateTime.now(),
        paidAmount: paidAmount,
        remainingAmount: remainingAmount > 0 ? remainingAmount : null,
      );

      if (remainingAmount > 0) {
        final updatedTenant = Tenant(
          id: widget.tenant.id,
          name: widget.tenant.name,
          phone: widget.tenant.phone,
          email: widget.tenant.email,
          roomNumber: widget.tenant.roomNumber,
          baseRent: widget.tenant.baseRent,
          moveInDate: widget.tenant.moveInDate,
          billingDate: widget.tenant.billingDate,
          currentRent: widget.tenant.currentRent,
          status: widget.tenant.status,
          lastElectricityReading: widget.tenant.lastElectricityReading,
          pendingAmount: remainingAmount,
        );
        await tenantProvider.updateTenant(updatedTenant);
      }

      Navigator.of(context).pop();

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
