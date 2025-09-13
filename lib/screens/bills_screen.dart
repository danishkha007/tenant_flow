import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:tenant_flow/screens/templates/templates.dart';
import '../providers/bill_provider.dart';
import '../providers/tenant_provider.dart';
import '../models/bill.dart';
import '../models/tenant.dart';
import 'bill_detail_screen.dart';
import 'generate_bills_screen.dart';

class BillsScreen extends StatelessWidget {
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
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Bills Generated'),
        actions: [
          IconButton(
            icon: Icon(Icons.add),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => GenerateBillsScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: Consumer2<BillProvider, TenantProvider>(
        builder: (context, billProvider, tenantProvider, child) {
          if (billProvider.bills.isEmpty) {
            return _buildEmptyState(context);
          }

          final sortedBills = List<Bill>.from(billProvider.bills)
            ..sort((a, b) => b.generatedDate.compareTo(a.generatedDate));

          return ListView.builder(
            padding: EdgeInsets.all(16),
            itemCount: sortedBills.length,
            itemBuilder: (context, index) {
              final bill = sortedBills[index];
              final tenant = tenantProvider.tenants
                  .firstWhere((t) => t.id == bill.tenantId);

              return _buildBillCard(context, bill, tenant);
            },
          );
        },
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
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
              Icons.receipt_long_outlined,
              size: 80,
              color: Colors.grey[400],
            ),
          ),
          SizedBox(height: 24),
          Text(
            'No Bills Generated Yet',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[700],
                ),
          ),
          SizedBox(height: 8),
          Text(
            'Generate bills for your tenants to get started',
            style: TextStyle(color: Colors.grey[600]),
          ),
          SizedBox(height: 32),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => GenerateBillsScreen(),
                ),
              );
            },
            icon: Icon(Icons.add_circle_outline),
            label: Text('Generate Bills'),
            style: ElevatedButton.styleFrom(
              padding: EdgeInsets.symmetric(horizontal: 32, vertical: 16),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBillCard(BuildContext context, Bill bill, Tenant tenant) {
    return ItemContainer(
      // padding: EdgeInsets.all(20),
      child: InkWell(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) =>
                  BillDetailScreen(bill: bill, tenant: tenant),
            ),
          );
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Row
            Row(
              children: [
                Container(
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _getStatusColor(bill.status).withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _getStatusIcon(bill.status),
                    color: _getStatusColor(bill.status),
                    size: 24,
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
                        'Room ${tenant.roomNumber} • ${bill.billMonth}',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Colors.grey[600],
                            ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '₹${bill.totalAmount.toStringAsFixed(0)}',
                      style:
                          Theme.of(context).textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).primaryColor,
                              ),
                    ),
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: _getStatusColor(bill.status),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        bill.status.toUpperCase(),
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),

            SizedBox(height: 16),

            // Amount Breakdown Row
            Row(
              children: [
                Expanded(
                    child:
                        _buildAmountChip('Rent', bill.rentAmount, Icons.home)),
                SizedBox(width: 8),
                Expanded(
                    child: _buildAmountChip(
                        'Electricity', bill.electricityAmount, Icons.bolt)),
                SizedBox(width: 8),
                Expanded(
                    child: _buildAmountChip(
                        'Extra',
                        bill.extraCharges
                            .fold(0.0, (sum, charge) => sum + charge.amount),
                        Icons.add_circle)),
              ],
            ),

            // Special Status Indicators
            if (bill.hasArrear) ...[
              SizedBox(height: 12),
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: bill.isArrearPaid
                      ? Colors.green.withOpacity(0.1)
                      : Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: bill.isArrearPaid ? Colors.green : Colors.orange,
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      bill.isArrearPaid
                          ? Icons.check_circle
                          : Icons.account_balance_wallet,
                      size: 16,
                      color: bill.isArrearPaid ? Colors.green : Colors.orange,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        bill.isArrearPaid
                            ? 'Previous arrear ₹${bill.arrearAmount!.toStringAsFixed(0)} was paid'
                            : 'Includes arrear ₹${bill.arrearAmount!.toStringAsFixed(0)} from previous month',
                        style: TextStyle(
                          fontSize: 12,
                          color: bill.isArrearPaid
                              ? Colors.green[700]
                              : Colors.orange[700],
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            if (bill.status == 'partial' && bill.remainingAmount != null) ...[
              SizedBox(height: 12),
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue, width: 1),
                ),
                child: Row(
                  children: [
                    Icon(Icons.payment, size: 16, color: Colors.blue),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Partial Payment: ₹${bill.paidAmount!.toStringAsFixed(0)} paid, ₹${bill.remainingAmount!.toStringAsFixed(0)} remaining',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.blue[700],
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            Container(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  if (bill.electricityReading != null) ...[
                    SizedBox(height: 12),
                    Container(
                      padding:
                          EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      margin: EdgeInsets.only(right: 4),
                      decoration: BoxDecoration(
                        color: Colors.amber.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'Electricity: ${bill.electricityReading!.unitsConsumed.toStringAsFixed(0)} units (${bill.electricityReading!.previousReading.toStringAsFixed(0)} → ${bill.electricityReading!.currentReading.toStringAsFixed(0)})',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.amber[800],
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                  if (bill.extraCharges.isNotEmpty) ...[
                    SizedBox(height: 8),
                    Container(
                      padding:
                          EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.purple.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'Extra: ${bill.extraCharges.map((c) => c.label).join(', ')}',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.purple[700],
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAmountChip(String label, double amount, IconData icon) {
    if (amount <= 0) return Container();

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Column(
        children: [
          Icon(icon, size: 16, color: Colors.grey[600]),
          SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
          Text(
            '₹${amount.toStringAsFixed(0)}',
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[800],
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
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

  IconData _getStatusIcon(String status) {
    switch (status.toLowerCase()) {
      case 'paid':
        return Icons.check_circle;
      case 'pending':
        return Icons.schedule;
      case 'overdue':
        return Icons.warning;
      case 'partial':
        return Icons.incomplete_circle;
      default:
        return Icons.receipt;
    }
  }
}
