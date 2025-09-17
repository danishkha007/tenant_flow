import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/tenant.dart';
import '../models/bill.dart';
import '../models/payment.dart';
import '../providers/payment_provider.dart';
import '../providers/tenant_provider.dart';
import '../providers/bill_provider.dart';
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
          PopupMenuButton<String>(
            onSelected: (value) {
              switch (value) {
                case 'edit':
                  _editTenant(context);
                  break;
                case 'generate_bill':
                  _generateBill(context);
                  break;
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'edit',
                child: Row(
                  children: [
                    Icon(Icons.edit, size: 18),
                    SizedBox(width: 8),
                    Text('Edit Tenant'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'generate_bill',
                child: Row(
                  children: [
                    Icon(Icons.receipt, size: 18),
                    SizedBox(width: 8),
                    Text('Generate Bill'),
                  ],
                ),
              ),
            ],
          ),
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
    final billSummary = _getBillSummary(billProvider);
    final paymentSummary = _getPaymentSummary(paymentProvider);
    final consolidatedSummary = _getConsolidatedSummary(billSummary, paymentSummary);

    return SingleChildScrollView(
      padding: EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTenantInfoCard(),
          SizedBox(height: 16),
          _buildConsolidatedSummaryCard(consolidatedSummary),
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
          ),
          SizedBox(height: 20),

          // Total Billed vs Total Paid
          Row(
            children: [
              Expanded(
                child: _SummaryTile(
                  title: 'Total Billed',
                  amount: totalBilled,
                  color: Colors.blue,
                  icon: Icons.receipt_long,
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: _SummaryTile(
                  title: 'Total Paid',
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

  Widget _buildQuickStatsCards(Map<String, dynamic> billSummary, Map<String, dynamic> paymentSummary) {
    return Row(
      children: [
        Expanded(
          child: _StatCard(
            title: 'Total Bills',
            value: '${billSummary['totalBills']}',
            subtitle: '${billSummary['paidBills']} paid',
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

        return _buildBillCard(bill, billPayments);
      },
    );
  }

  Widget _buildBillCard(Bill bill, List<Payment> payments) {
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

  // Helper methods for calculations
  Map<String, dynamic> _getBillSummary(BillProvider billProvider) {
    final bills = billProvider.getBillsForTenant(widget.tenant.id);

    return {
      'totalBills': bills.length,
      'paidBills': bills.where((b) => b.status == 'paid').length,
      'pendingBills': bills.where((b) => b.status == 'pending').length,
      'partialBills': bills.where((b) => b.status == 'partial').length,
      'overdueBills': bills.where((b) => b.isOverdue).length,
      'totalBilledAmount': bills.fold(0.0, (double sum, b) => sum + b.totalAmount),
      'totalPaidFromBills': bills.fold(0.0, (double sum, b) => sum + (b.paidAmount ?? 0.0)),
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

  Map<String, dynamic> _getConsolidatedSummary(Map<String, dynamic> billSummary, Map<String, dynamic> paymentSummary) {
    final totalBilled = billSummary['totalBilledAmount'] as double;
    final totalPaid = paymentSummary['totalPaidAmount'] as double;
    final outstanding = totalBilled - totalPaid;

    return {
      'totalBilled': totalBilled,
      'totalPaid': totalPaid,
      'outstanding': outstanding,
      'isAdvancePaid': totalPaid > totalBilled,
      'paymentPercentage': totalBilled > 0 ? (totalPaid / totalBilled) * 100 : 0,
    };
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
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

  void _editTenant(BuildContext context) {
    // Navigate to edit tenant screen
    // This would be implemented similar to AddTenantScreen but with existing data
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
  final double amount;
  final Color color;
  final IconData icon;

  const _SummaryTile({
    required this.title,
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