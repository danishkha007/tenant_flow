import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/tenant_provider.dart';
import '../providers/bill_provider.dart';
import 'bill_detail_screen.dart';
import 'tenants_screen.dart';
import 'bills_screen.dart';
import 'settings_screen.dart';
import 'dart:ui';

class DashboardScreen extends StatefulWidget {
  @override
  _DashboardScreenState createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _currentIndex = 0;
  late final List<Widget> _screens;

  @override
  void initState() {
    super.initState();
    _screens = [
      DashboardTab(),
      TenantsScreen(),
      BillsScreen(),
      SettingsScreen(),
    ];

    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<TenantProvider>(context, listen: false).loadTenants();
      Provider.of<BillProvider>(context, listen: false).loadBills();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_currentIndex],
      bottomNavigationBar: GlassyPillNavBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
      ),
    );
  }
}

class DashboardTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.blue.withOpacity(0),
        title: Text('Dashboard'),
      ),
      body: Consumer2<TenantProvider, BillProvider>(
        builder: (context, tenantProvider, billProvider, child) {
          final totalTenants = tenantProvider.tenants.length;
          final overdueBills = billProvider.getOverdueBills().length;

          final totalRevenue = billProvider.bills
              .where((bill) => bill.status == 'paid')
              .fold<double>(0.0, (sum, bill) => sum + bill.totalAmount);

          final pendingAmount = billProvider.bills
              .where((bill) => bill.status == 'pending')
              .fold<double>(0.0, (sum, bill) => sum + bill.totalAmount);

          return Container(
            decoration: BoxDecoration(
              color: Colors.white38,
            ),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: DashboardStatCard(
                          header: 'Total Tenants',
                          valueText: totalTenants.toString(),
                          icon: Icons.people,
                          accentColor: Colors.blue,
                        ),
                      ),
                      SizedBox(width: 16),
                      Expanded(
                        child: DashboardStatCard(
                          header: 'Overdue Bills',
                          valueText: overdueBills.toString(),
                          icon: Icons.warning_amber_rounded,
                          accentColor: Colors.red,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: DashboardStatCard(
                          header: 'Total Revenue',
                          valueText: '₹${totalRevenue.toStringAsFixed(0)}',
                          icon: Icons.currency_rupee,
                          accentColor: Colors.green,
                        ),
                      ),
                      SizedBox(width: 16),
                      Expanded(
                        child: DashboardStatCard(
                          header: 'Pending Amount',
                          valueText: '₹${pendingAmount.toStringAsFixed(0)}',
                          icon: Icons.schedule,
                          accentColor: Colors.orange,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 24),
                  Text(
                    'Recent Bills',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  // Container(height: 1, color: Colors.black54,),
                  Expanded(
                    child: _buildRecentBillsList(billProvider, tenantProvider),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildRecentBillsList(
      BillProvider billProvider, TenantProvider tenantProvider) {
    final recentBills = billProvider.bills.take(5).toList()
      ..sort((a, b) => b.generatedDate.compareTo(a.generatedDate));

    if (recentBills.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.receipt_long_outlined, size: 80, color: Colors.grey),
            SizedBox(height: 16),
            Text('No bills generated yet'),
          ],
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: NeverScrollableScrollPhysics(),
      itemCount: recentBills.length,
      itemBuilder: (context, index) {
        final bill = recentBills[index];

        final tenant = tenantProvider.tenants.firstWhere(
          (t) => t.id == bill.tenantId,
        );

        Color accentColor;
        switch (bill.status.toLowerCase()) {
          case 'paid':
            accentColor = Colors.green;
            break;
          case 'overdue':
            accentColor = Colors.red;
            break;
          case 'partial':
            accentColor = Colors.blue;
            break;
          case 'pending':
          default:
            accentColor = Colors.orange;
        }

        return GestureDetector(
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => BillDetailScreen(bill: bill, tenant: tenant),
              ),
            );
          },
          child: Container(
            margin: EdgeInsets.symmetric(vertical: 8, horizontal: 0),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade300, width: 1),
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.1),
                  blurRadius: 6,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Stack(
                children: [
                  Positioned(
                    bottom: -12,
                    right: -10,
                    child: Icon(
                      Icons.receipt_long,
                      size: 80,
                      color: accentColor.withOpacity(0.13),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 15, vertical: 10),
                    child: Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: Colors.grey.shade300,
                          child: Text(
                            tenant.roomNumber.isNotEmpty
                                ? tenant.roomNumber.toUpperCase()
                                : '?',
                            style: TextStyle(
                              color: Colors.white,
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
                                tenant.name.toUpperCase(),
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.grey[900],
                                  fontSize: 16,
                                ),
                              ),
                              Text(
                                'Billed Month: ${bill.billMonth}',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.grey.shade400,
                                  fontSize: 16,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                '₹${bill.totalAmount.toStringAsFixed(0)}',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: accentColor,
                                  fontSize: 18,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding:
                              EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          decoration: BoxDecoration(
                            color: accentColor.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            bill.status.toUpperCase(),
                            style: TextStyle(
                              color: accentColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

// Dashboard Cards Layout Class
class DashboardStatCard extends StatelessWidget {
  final Color accentColor;
  final IconData icon;
  final String header;
  final String valueText;

  const DashboardStatCard({
    super.key,
    required this.accentColor,
    required this.icon,
    required this.header,
    required this.valueText,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.withOpacity(0.4), width: 1),
        // border: Border.all(color: accentColor.withOpacity(0.22), width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.22),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Stack(
          children: [
            // Artistic icon background using opacity + alignment + blur
            Positioned(
              bottom: -12,
              right: -10,
              child: Icon(
                icon,
                size: 80,
                color: accentColor.withOpacity(0.13),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header text as artistic "label" with divider
                  Text(
                    header,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: accentColor.withOpacity(0.85),
                      letterSpacing: 0.7,
                    ),
                  ),
                  Container(
                    margin: EdgeInsets.symmetric(vertical: 7),
                    height: 2,
                    width: 40,
                    decoration: BoxDecoration(
                      color: accentColor.withOpacity(0.38),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  Container(
                    margin: EdgeInsets.symmetric(vertical: 5),
                  ),
                  // Main stat value in bold, easy to scan font
                  Text(
                    valueText,
                    style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.bold,
                        color: accentColor,
                        shadows: [
                          Shadow(
                              blurRadius: 2,
                              color: accentColor.withOpacity(0.09),
                              offset: Offset(0, 1)),
                        ]),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class GlassyPillNavBar extends StatefulWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const GlassyPillNavBar({
    Key? key,
    required this.currentIndex,
    required this.onTap,
  }) : super(key: key);

  @override
  _GlassyPillNavBarState createState() => _GlassyPillNavBarState();
}

class _GlassyPillNavBarState extends State<GlassyPillNavBar> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  int _oldIndex = 0;

  @override
  void initState() {
    super.initState();
    _oldIndex = widget.currentIndex;
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _animation = Tween<double>(
      begin: _oldIndex.toDouble(),
      end: widget.currentIndex.toDouble(),
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
  }

  @override
  void didUpdateWidget(covariant GlassyPillNavBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex != widget.currentIndex) {
      _oldIndex = oldWidget.currentIndex;
      _animation = Tween<double>(
        begin: _oldIndex.toDouble(),
        end: widget.currentIndex.toDouble(),
      ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Color activeColor = Theme.of(context).primaryColor;
    final Color inactiveColor = Colors.grey.shade600;
    final double navBarHeight = 100;

    final int count = 4; // Number of tabs, adjust if needed

    return Container(
      height: navBarHeight,
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(top: BorderSide(width: 1, color: Colors.white38)),
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 8,
            offset: Offset(0, -1),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 2),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final tabWidth = constraints.maxWidth / count;
          final pillWidth = tabWidth - 16;

          return Stack(
            alignment: Alignment.centerLeft,
            children: [
              AnimatedBuilder(
                animation: _animation,
                builder: (context, child) {
                  final pillLeft = (_animation.value * tabWidth) + 8;
                  return Positioned(
                    left: pillLeft,
                    top: 10,
                    width: pillWidth,
                    height: navBarHeight - 40,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                        child: Container(
                          decoration: BoxDecoration(
                            color: activeColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: activeColor.withOpacity(0.15), width: 1.2),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),

              Row(
                children: [
                  _buildItem(Icons.dashboard, "Dashboard", 0, activeColor, inactiveColor),
                  _buildItem(Icons.people, "Tenants", 1, activeColor, inactiveColor),
                  _buildItem(Icons.receipt_long, "Bills", 2, activeColor, inactiveColor),
                  _buildItem(Icons.settings, "Settings", 3, activeColor, inactiveColor),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildItem(IconData icon, String label, int index, Color activeColor, Color inactiveColor) {
    final bool isActive = index == widget.currentIndex;
    return Expanded(
      child: GestureDetector(
        onTap: () => widget.onTap(index),
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            const SizedBox(height: 16),
            Icon(icon, size: 26, color: isActive ? activeColor : inactiveColor),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                fontSize: 13,
                color: isActive ? activeColor : inactiveColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
