import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/bill_provider.dart';
import '../providers/tenant_provider.dart';
import '../models/bill.dart';
import '../models/tenant.dart';
import '../services/calculation_service.dart';
import 'bill_detail_screen.dart';
import 'generate_bills_screen.dart' hide ClassyCard, EmptyState, IconButtonCustom;
import 'templates/templates.dart';

class BillsScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bills Generated'),
        actions: [
          IconButtonCustom(
            icon: Icons.add,
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => GenerateBillsScreen(),
                ),
              );
            },
            tooltip: 'Generate Bills',
          ),
        ],
      ),
      body: Consumer2<BillProvider, TenantProvider>(
        builder: (context, billProvider, tenantProvider, child) {
          if (billProvider.bills.isEmpty) {
            return EmptyState(
              icon: Icons.receipt_long_outlined,
              title: 'No Bills Generated Yet',
              subtitle: 'Generate bills for your tenants to get started',
              buttonText: 'Generate Bills',
              onButtonPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => GenerateBillsScreen(),
                  ),
                );
              },
            );
          }

          final sortedBills = List<Bill>.from(billProvider.bills)
            ..sort((a, b) => b.generatedDate.compareTo(a.generatedDate));

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: sortedBills.length,
            itemBuilder: (context, index) {
              final bill = sortedBills[index];
              final tenant = tenantProvider.tenants.firstWhere(
                    (t) => t.id == bill.tenantId,
              );
              return _buildBillCard(context, bill, tenant);
            },
          );
        },
      ),
    );
  }

  Widget _buildBillCard(BuildContext context, Bill bill, Tenant tenant) {
    return ClassyCard(
      child: InkWell(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => BillDetailScreen(bill: bill, tenant: tenant),
            ),
          );
        },
        borderRadius: BorderRadius.circular(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Row
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: TemplateUtils.getStatusColor(bill.status).withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    TemplateUtils.getStatusIcon(bill.status),
                    color: TemplateUtils.getStatusColor(bill.status),
                    size: 24,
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
                      TemplateUtils.formatCurrency(bill.totalAmount),
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).primaryColor,
                      ),
                    ),
                    const SizedBox(height: 4),
                    StatusChip(status: bill.status),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Amount Breakdown Row
            Row(
              children: [
                Expanded(
                  child: AmountChip(
                    label: 'Rent',
                    amount: bill.rentAmount,
                    icon: Icons.home,
                    color: Colors.blue,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: AmountChip(
                    label: 'Electricity',
                    amount: bill.electricityAmount,
                    icon: Icons.bolt,
                    color: Colors.amber,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: AmountChip(
                    label: 'Extra',
                    amount: CalculationService.getTotalExtraCharges(bill.extraCharges),
                    icon: Icons.add_circle,
                    color: Colors.purple,
                  ),
                ),
              ],
            ),

            // Special Status Indicators
            if (bill.hasArrear && !bill.isArrearSettledElsewhere) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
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
                    const SizedBox(width: 8),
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
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue, width: 1),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.payment, size: 16, color: Colors.blue),
                    const SizedBox(width: 8),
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

            // Additional Details
            // if (bill.electricityReading != null || bill.extraCharges.isNotEmpty) ...[
            //   const SizedBox(height: 12),
            //   Wrap(
            //     spacing: 8,
            //     runSpacing: 4,
            //     children: [
            //       if (bill.electricityReading != null)
            //         Container(
            //           padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            //           decoration: BoxDecoration(
            //             color: Colors.amber.withOpacity(0.1),
            //             borderRadius: BorderRadius.circular(6),
            //             border: Border.all(color: Colors.amber.withOpacity(0.5)),
            //           ),
            //           child: Text(
            //             'Electricity: ${bill.electricityReading!.unitsConsumed.toStringAsFixed(0)} units (${bill.electricityReading!.previousReading.toStringAsFixed(0)} → ${bill.electricityReading!.currentReading.toStringAsFixed(0)})',
            //             style: TextStyle(
            //               fontSize: 10,
            //               color: Colors.amber[800],
            //               fontWeight: FontWeight.w500,
            //             ),
            //           ),
            //         ),
            //       if (bill.extraCharges.isNotEmpty)
            //         Container(
            //           padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            //           decoration: BoxDecoration(
            //             color: Colors.purple.withOpacity(0.1),
            //             borderRadius: BorderRadius.circular(6),
            //             border: Border.all(color: Colors.purple.withOpacity(0.5)),
            //           ),
            //           child: Text(
            //             'Extra: ${bill.extraCharges.map((c) => c.label).join(', ')}',
            //             style: TextStyle(
            //               fontSize: 10,
            //               color: Colors.purple[700],
            //               fontWeight: FontWeight.w500,
            //             ),
            //             maxLines: 1,
            //             overflow: TextOverflow.ellipsis,
            //           ),
            //         ),
            //     ],
            //   ),
            // ],
          ],
        ),
      ),
    );
  }
}