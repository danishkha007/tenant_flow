import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/tenant.dart';
import '../models/bill.dart';
import '../models/payment.dart';
import '../providers/payment_provider.dart';
import '../providers/tenant_provider.dart';
import '../providers/bill_provider.dart';
import 'add_tenant_screen.dart';
import 'templates/templates.dart';
import 'add_payment_screen.dart';
import 'bill_detail_screen.dart';

class TenantDetailScreen extends StatefulWidget {
  final Tenant tenant;

  const TenantDetailScreen({Key? key, required this.tenant}) : super(key: key);

  @override
  _TenantDetailScreenState createState() => _TenantDetailScreenState();
}

class _TenantDetailScreenState extends State<TenantDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.tenant.name),
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(Icons.payment),
            onPressed: () => _addPayment(context),
            tooltip: 'Add Payment',
          ),
          IconButton(
              onPressed: () => _navigateToEditTenant(context, widget.tenant),
              icon: Icon(Icons.edit),
            tooltip: 'Edit Tenant',
          ),
          // PopupMenuButton<String>(
          //   onSelected: (value) {
          //     switch (value) {
          //       case 'edit':
          //         _navigateToEditTenant(context, widget.tenant);
          //         break;
          //     //   case 'generate_bill':
          //     //     Navigator.of(context).push(
          //     //       MaterialPageRoute(
          //     //         builder: (context) => BillDetailScreen(bill: bill, tenant: tenant),
          //     //       ),
          //     //     );
          //     //     break;
          //     }
          //   },
          //   itemBuilder: (context) => [
          //     PopupMenuItem(
          //       value: 'edit',
          //       child: Row(
          //         children: [
          //           Icon(Icons.edit, size: 18),
          //           SizedBox(width: 8),
          //           Text('Edit Tenant'),
          //         ],
          //       ),
          //     ),
          //     // PopupMenuItem(
          //     //   value: 'generate_bill',
          //     //   child: Row(
          //     //     children: [
          //     //       Icon(Icons.receipt, size: 18),
          //     //       SizedBox(width: 8),
          //     //       Text('Generate Bill'),
          //     //     ],
          //     //   ),
          //     // ),
          //   ],
          // ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(text: 'Overview'),
            Tab(text: 'Bills'),
            Tab(text: 'Payments'),
          ],
        ),
      ),
      body: Consumer3<TenantProvider, BillProvider, PaymentProvider>(
        builder: (context, tenantProvider, billProvider, paymentProvider, child) {
          return TabBarView(
            controller: _tabController,
            children: [
              _buildOverviewTab(tenantProvider, billProvider, paymentProvider),
              _buildBillsTab(billProvider, paymentProvider),
              _buildPaymentsTab(paymentProvider, billProvider),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _addPayment(context),
        child: Icon(Icons.payment),
        tooltip: 'Record Payment',
      ),
    );
  }

  Widget _buildOverviewTab(TenantProvider tenantProvider, BillProvider billProvider, PaymentProvider paymentProvider) {
    // CRITICAL FIX: Use the enhanced financial summary from tenant provider
    final financialSummary = tenantProvider.getTenantFinancialSummary(
        widget.tenant.id,
        billProvider.bills,
        paymentProvider.payments
    );

    final billSummary = _getBillSummary(billProvider);
    final paymentSummary = _getPaymentSummary(paymentProvider);

    // CRITICAL FIX: Use corrected amounts from financial summary
    final consolidatedSummary = {
      'totalBilled': financialSummary['amounts']['effectiveBilled'] as double, // CRITICAL: Use effective billed amount
      'totalPaid': financialSummary['amounts']['totalPaid'] as double,
      'outstanding': financialSummary['amounts']['outstanding'] as double, // CRITICAL: Use actual outstanding
      'isAdvancePaid': (financialSummary['amounts']['totalPaid'] as double) > (financialSummary['amounts']['effectiveBilled'] as double),
      'paymentPercentage': financialSummary['percentages']['paymentRate'] as double,
    };

    return SingleChildScrollView(
      padding: EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTenantInfoCard(),
          SizedBox(height: 16),
          _buildConsolidatedSummaryCard(consolidatedSummary),
          SizedBox(height: 16),
          _buildInflationPreventionCard(financialSummary), // CRITICAL NEW: Show inflation prevention details
          SizedBox(height: 16),
          _buildQuickStatsCards(billSummary, paymentSummary),
          SizedBox(height: 16),
          _buildRecentActivityCard(billProvider, paymentProvider),
        ],
      ),
    );
  }

  Widget _buildTenantInfoCard() {
    return ClassyCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Tenant Information',
            icon: Icons.person,
          ),
          SizedBox(height: 16),
          Row(
            children: [
              CircleAvatar(
                backgroundColor: Theme.of(context).primaryColor,
                radius: 30,
                child: Text(
                  widget.tenant.name.isNotEmpty ? widget.tenant.name[0].toUpperCase() : 'T',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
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
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Room ${widget.tenant.roomNumber}',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _InfoTile(
                  icon: Icons.phone,
                  label: 'Phone',
                  value: widget.tenant.phone,
                  color: Colors.blue,
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: _InfoTile(
                  icon: Icons.email,
                  label: 'Email',
                  value: widget.tenant.email,
                  color: Colors.green,
                ),
              ),
            ],
          ),
          SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _InfoTile(
                  icon: Icons.currency_rupee,
                  label: 'Current Rent',
                  value: '₹${widget.tenant.currentRent.toStringAsFixed(0)}',
                  color: Colors.orange,
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: _InfoTile(
                  icon: Icons.calendar_today,
                  label: 'Move-in Date',
                  value: '${widget.tenant.moveInDate.day}/${widget.tenant.moveInDate.month}/${widget.tenant.moveInDate.year}',
                  color: Colors.purple,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // CRITICAL FIX: Updated consolidated summary card using corrected amounts
  Widget _buildConsolidatedSummaryCard(Map<String, dynamic> summary) {
    final totalBilled = summary['totalBilled'] as double;
    final totalPaid = summary['totalPaid'] as double;
    final outstanding = summary['outstanding'] as double;
    final isAdvancePaid = summary['isAdvancePaid'] as bool;

    return ClassyCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Financial Summary',
            icon: Icons.account_balance_wallet,
            // subtitle: 'Amounts exclude inflation from double-counting', // CRITICAL: Inform user about correction
          ),
          SizedBox(height: 20),
          // Total Billed vs Total Paid
          Row(
            children: [
              Expanded(
                child: _SummaryTile(
                  title: 'Total Billed',
                  subtitle: 'Corrected Amount', // CRITICAL: Show this is corrected
                  amount: totalBilled,
                  color: Colors.blue,
                  icon: Icons.receipt_long,
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: _SummaryTile(
                  title: 'Total Paid',
                  subtitle: 'All Payments',
                  amount: totalPaid,
                  color: Colors.green,
                  icon: Icons.payment,
                ),
              ),
            ],
          ),
          SizedBox(height: 16),
          // Outstanding or Advance
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isAdvancePaid
                    ? [Colors.blue.withOpacity(0.1), Colors.blue.withOpacity(0.05)]
                    : outstanding > 0
                    ? [Colors.red.withOpacity(0.1), Colors.red.withOpacity(0.05)]
                    : [Colors.green.withOpacity(0.1), Colors.green.withOpacity(0.05)],
              ),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isAdvancePaid
                    ? Colors.blue.withOpacity(0.3)
                    : outstanding > 0
                    ? Colors.red.withOpacity(0.3)
                    : Colors.green.withOpacity(0.3),
              ),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      isAdvancePaid
                          ? Icons.trending_up
                          : outstanding > 0
                          ? Icons.warning
                          : Icons.check_circle,
                      color: isAdvancePaid
                          ? Colors.blue
                          : outstanding > 0
                          ? Colors.red
                          : Colors.green,
                    ),
                    SizedBox(width: 8),
                    Text(
                      isAdvancePaid
                          ? 'ADVANCE PAID'
                          : outstanding > 0
                          ? 'OUTSTANDING AMOUNT'
                          : 'ALL CLEARED',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: isAdvancePaid
                            ? Colors.blue
                            : outstanding > 0
                            ? Colors.red
                            : Colors.green,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 8),
                Text(
                  '₹${outstanding.abs().toStringAsFixed(0)}',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: isAdvancePaid
                        ? Colors.blue
                        : outstanding > 0
                        ? Colors.red
                        : Colors.green,
                  ),
                ),
                if (totalBilled > 0)
                  Text(
                    '${((totalPaid / totalBilled) * 100).toStringAsFixed(1)}% paid',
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
    );
  }

  // CRITICAL NEW: Show inflation prevention information
  Widget _buildInflationPreventionCard(Map<String, dynamic> financialSummary) {
    final inflationPrevention = financialSummary['inflationPrevention'] as Map<String, dynamic>;
    final inflationPrevented = inflationPrevention['inflationPrevented'] as double;
    final excludedBills = inflationPrevention['excludedBills'] as int;

    // Only show if there's actually inflation being prevented
    if (inflationPrevented <= 0) return SizedBox.shrink();

    return ClassyCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Inflation Prevention',
            icon: Icons.shield,
            // subtitle: 'System prevents double-counting of arrear amounts',
          ),
          SizedBox(height: 16),
          Container(
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.green.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.green.withOpacity(0.3)),
            ),
            child: Row(
              children: [
                Icon(Icons.security, color: Colors.green, size: 32),
                SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Inflation Prevented',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.green[700],
                        ),
                      ),
                      Text(
                        '₹${inflationPrevented.toStringAsFixed(0)}',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.green[700],
                        ),
                      ),
                      Text(
                        '$excludedBills bills excluded from totals',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickStatsCards(Map<String, dynamic> billSummary, Map<String, dynamic> paymentSummary) {
    return Row(
      children: [
        Expanded(
          child: _StatCard(
            title: 'Total Bills',
            value: '${billSummary['totalBills']}',
            subtitle: '${billSummary['effectiveBills']} effective', // CRITICAL: Show effective bills count
            icon: Icons.receipt,
            color: Colors.blue,
          ),
        ),
        SizedBox(width: 12),
        Expanded(
          child: _StatCard(
            title: 'Total Payments',
            value: '${paymentSummary['totalPayments']}',
            subtitle: 'Last: ${paymentSummary['lastPaymentDate']}',
            icon: Icons.payments,
            color: Colors.green,
          ),
        ),
      ],
    );
  }

  Widget _buildRecentActivityCard(BillProvider billProvider, PaymentProvider paymentProvider) {
    final recentBills = billProvider.getBillsForTenant(widget.tenant.id).take(3).toList();
    final recentPayments = paymentProvider.getPaymentsForTenant(widget.tenant.id).take(3).toList();

    return ClassyCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Recent Activity',
            icon: Icons.history,
          ),
          SizedBox(height: 16),
          if (recentBills.isEmpty && recentPayments.isEmpty)
            Center(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text('No recent activity'),
              ),
            )
          else
            Column(
              children: [
                ...recentBills.map((bill) => _buildActivityItem(
                  title: 'Bill Generated - ${bill.billMonth}',
                  subtitle: '₹${bill.totalAmount.toStringAsFixed(0)}',
                  date: bill.generatedDate,
                  icon: Icons.receipt,
                  color: Colors.blue,
                  onTap: () => _viewBillDetail(bill),
                )),
                ...recentPayments.map((payment) => _buildActivityItem(
                  title: 'Payment Received',
                  subtitle: '₹${payment.amount.toStringAsFixed(0)} via ${payment.paymentMethod}',
                  date: payment.paymentDate,
                  icon: Icons.payment,
                  color: Colors.green,
                )),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildActivityItem({
    required String title,
    required String subtitle,
    required DateTime date,
    required IconData icon,
    required Color color,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        margin: EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: Colors.grey[50],
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Container(
              padding: EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              _formatDate(date),
              style: TextStyle(
                color: Colors.grey[500],
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // CRITICAL FIX: Enhanced bills tab with proper status display
  Widget _buildBillsTab(BillProvider billProvider, PaymentProvider paymentProvider) {
    final bills = billProvider.getBillsForTenant(widget.tenant.id);

    if (bills.isEmpty) {
      return EmptyState(
        icon: Icons.receipt_long_outlined,
        title: 'No Bills Generated',
        subtitle: 'No billing history found for this tenant',
      );
    }

    return ListView.builder(
      padding: EdgeInsets.all(16),
      itemCount: bills.length,
      itemBuilder: (context, index) {
        final bill = bills[index];
        final billPayments = paymentProvider.getPaymentsForBill(bill.id);
        return _buildBillCard(bill, billPayments, billProvider);
      },
    );
  }

  // CRITICAL FIX: Enhanced bill card with proper status information
  Widget _buildBillCard(Bill bill, List<Payment> payments, BillProvider billProvider) {
    return ClassyCard(
      child: InkWell(
        onTap: () => _viewBillDetail(bill),
        borderRadius: BorderRadius.circular(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Bill Header
            Row(
              children: [
                Container(
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: TemplateUtils.getStatusColor(bill.status).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    TemplateUtils.getStatusIcon(bill.status),
                    color: TemplateUtils.getStatusColor(bill.status),
                  ),
                ),
                SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Bill - ${bill.billMonth}',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Generated: ${_formatDate(bill.generatedDate)}',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 14,
                        ),
                      ),
                      // CRITICAL: Show if bill is excluded from totals
                      if (bill.shouldExcludeFromTotals)
                        Text(
                          'Excluded from totals (prevents inflation)',
                          style: TextStyle(
                            color: Colors.orange[600],
                            fontSize: 12,
                            fontStyle: FontStyle.italic,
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
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).primaryColor,
                      ),
                    ),
                    StatusChip(status: bill.status),
                  ],
                ),
              ],
            ),

            // CRITICAL NEW: Arrear Settlement Information
            if (bill.status == 'arrear_settled') ...[
              SizedBox(height: 12),
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.check_circle, color: Colors.blue, size: 16),
                    SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Arrear Settled',
                            style: TextStyle(
                              color: Colors.blue[700],
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (bill.arrearSettledByBillId != null) ...[
                            FutureBuilder<Bill?>(
                              future: _getBillById(billProvider, bill.arrearSettledByBillId!),
                              builder: (context, snapshot) {
                                if (snapshot.hasData && snapshot.data != null) {
                                  return Text(
                                    'Settled by payment for ${snapshot.data!.billMonth}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey[600],
                                    ),
                                  );
                                }
                                return Text(
                                  'Settled by another payment',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey[600],
                                  ),
                                );
                              },
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // CRITICAL NEW: Arrear Inclusion Information
            if (bill.status == 'arrear_included') ...[
              SizedBox(height: 12),
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.purple.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.merge_type, color: Colors.purple, size: 16),
                    SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Amount Included as Arrear',
                            style: TextStyle(
                              color: Colors.purple[700],
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (bill.arrearIncludedInBillId != null) ...[
                            FutureBuilder<Bill?>(
                              future: _getBillById(billProvider, bill.arrearIncludedInBillId!),
                              builder: (context, snapshot) {
                                if (snapshot.hasData && snapshot.data != null) {
                                  return Text(
                                    'Included in bill for ${snapshot.data!.billMonth}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey[600],
                                    ),
                                  );
                                }
                                return Text(
                                  'Included in another bill',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey[600],
                                  ),
                                );
                              },
                            ),
                          ],
                          if (bill.arrearIncludedAmount != null)
                            Text(
                              'Amount: ₹${bill.arrearIncludedAmount!.toStringAsFixed(0)}',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[600],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // Payment Summary
            if (payments.isNotEmpty) ...[
              SizedBox(height: 16),
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Payment History (${payments.length} payments)',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: Colors.green[700],
                      ),
                    ),
                    SizedBox(height: 8),
                    ...payments.map((payment) => Padding(
                      padding: EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _formatDate(payment.paymentDate),
                            style: TextStyle(fontSize: 12),
                          ),
                          Text(
                            '₹${payment.amount.toStringAsFixed(0)} (${payment.paymentMethod})',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    )).toList(),
                  ],
                ),
              ),
            ],

            // Bill Status Details
            if (bill.status == 'partial' && bill.remainingAmount != null) ...[
              SizedBox(height: 12),
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.schedule, color: Colors.orange, size: 16),
                    SizedBox(width: 8),
                    Text(
                      'Remaining: ₹${bill.remainingAmount!.toStringAsFixed(0)}',
                      style: TextStyle(
                        color: Colors.orange[700],
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // CRITICAL: Show actual outstanding amount vs total amount
            if (bill.actualOutstandingAmount != bill.totalAmount) ...[
              SizedBox(height: 8),
              Text(
                'Actual Outstanding: ₹${bill.actualOutstandingAmount.toStringAsFixed(0)}',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentsTab(PaymentProvider paymentProvider, BillProvider billProvider) {
    final payments = paymentProvider.getPaymentsForTenant(widget.tenant.id);

    if (payments.isEmpty) {
      return EmptyState(
        icon: Icons.payments_outlined,
        title: 'No Payments Recorded',
        subtitle: 'No payment history found for this tenant',
        buttonText: 'Record Payment',
        onButtonPressed: () => _addPayment(context),
      );
    }

    return ListView.builder(
      padding: EdgeInsets.all(16),
      itemCount: payments.length,
      itemBuilder: (context, index) {
        final payment = payments[index];
        final bill = billProvider.bills.firstWhere(
              (b) => b.id == payment.billId,
          orElse: () => Bill(
            id: '',
            tenantId: '',
            billMonth: 'Unknown',
            rentAmount: 0,
            electricityAmount: 0,
            extraCharges: [],
            totalAmount: 0,
            generatedDate: DateTime.now(),
            dueDate: DateTime.now(),
            status: 'unknown',
          ),
        );
        return _buildPaymentCard(payment, bill);
      },
    );
  }

  Widget _buildPaymentCard(Payment payment, Bill bill) {
    return ClassyCard(
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.green.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.payment,
              color: Colors.green,
            ),
          ),
          SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '₹${payment.amount.toStringAsFixed(0)}',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.green[700],
                      ),
                    ),
                    Text(
                      _formatDate(payment.paymentDate),
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 4),
                Text(
                  'Bill: ${bill.billMonth}',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  'Method: ${payment.paymentMethod}',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 12,
                  ),
                ),
                if (payment.notes != null && payment.notes!.isNotEmpty) ...[
                  SizedBox(height: 4),
                  Text(
                    'Notes: ${payment.notes}',
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  // CRITICAL FIX: Enhanced helper methods using corrected bill summary
  Map<String, dynamic> _getBillSummary(BillProvider billProvider) {
    final billSummary = billProvider.getBillSummaryForTenant(widget.tenant.id);

    return {
      'totalBills': billSummary['totalBills'],
      'effectiveBills': billSummary['effectiveBills'], // CRITICAL: Show effective bills
      'paidBills': billSummary['paidBills'],
      'pendingBills': billSummary['pendingBills'],
      'partialBills': billSummary['partialBills'],
      'overdueBills': billSummary['overdueBills'],
      'arrearSettledBills': billSummary['arrearSettledBills'],
      'arrearIncludedBills': billSummary['arrearIncludedBills'], // CRITICAL: Show arrear included bills
      'totalBilledAmount': billSummary['effectiveBilledAmount'], // CRITICAL: Use effective billed amount
      'totalPaidFromBills': billSummary['totalPaidAmount'],
    };
  }

  Map<String, dynamic> _getPaymentSummary(PaymentProvider paymentProvider) {
    final payments = paymentProvider.getPaymentsForTenant(widget.tenant.id);
    final confirmedPayments = payments.where((p) => p.status == 'confirmed').toList();

    return {
      'totalPayments': payments.length,
      'confirmedPayments': confirmedPayments.length,
      'totalPaidAmount': confirmedPayments.fold(0.0, (double sum, p) => sum + p.amount),
      'lastPaymentDate': confirmedPayments.isNotEmpty
          ? _formatDate(confirmedPayments.first.paymentDate)
          : 'No payments',
      'paymentMethods': confirmedPayments.map((p) => p.paymentMethod).toSet().toList(),
    };
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  // Helper method to get bill by ID
  Future<Bill?> _getBillById(BillProvider billProvider, String billId) async {
    try {
      return billProvider.bills.firstWhere((b) => b.id == billId);
    } catch (e) {
      return null;
    }
  }

  // Action methods
  void _addPayment(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddPaymentScreen(tenant: widget.tenant),
      ),
    );
  }

  void _navigateToEditTenant(BuildContext context, Tenant tenant) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => AddTenantScreen(tenant: tenant),
      ),
    );
  }

  void _generateBill(BuildContext context) {
    // Navigate to generate bill screen for this specific tenant
  }

  void _viewBillDetail(Bill bill) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => BillDetailScreen(bill: bill, tenant: widget.tenant),
      ),
    );
  }
}

// Helper Widgets
class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 18),
              SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
          SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Colors.grey[800],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _SummaryTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final double amount;
  final Color color;
  final IconData icon;

  const _SummaryTile({
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 28),
          SizedBox(height: 12),
          Text(
            title,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 10,
              color: Colors.grey[600],
            ),
          ),
          SizedBox(height: 8),
          Text(
            '₹${amount.toStringAsFixed(0)}',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return ClassyCard(
      padding: EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color),
              SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
          SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }
}