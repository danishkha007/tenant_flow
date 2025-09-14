import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'dart:async';
import 'dart:ui';
import 'dart:math' as math;

import '../providers/tenant_provider.dart';
import '../providers/bill_provider.dart';

import '../models/bill.dart';
import '../models/tenant.dart';

import '../services/notification_service.dart';
import '../services/storage_service.dart';
import '../services/auth_service.dart';

import 'bill_detail_screen.dart';
import 'tenants_screen.dart';
import 'bills_screen.dart';
import 'settings_screen.dart';
import 'notification_screen.dart';
import 'login_screen.dart';

class DashboardScreen extends StatefulWidget {
  @override
  _DashboardScreenState createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> with TickerProviderStateMixin {
  int _currentIndex = 0;
  late final List<Widget> _screens;

  @override
  void initState() {
    super.initState();
    _screens = [
      AnimatedDashboardTab(),
      TenantsScreen(),
      BillsScreen(),
      SettingsScreen(),
    ];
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

class AnimatedDashboardTab extends StatefulWidget {
  @override
  _AnimatedDashboardTabState createState() => _AnimatedDashboardTabState();
}

class _AnimatedDashboardTabState extends State<AnimatedDashboardTab>
    with TickerProviderStateMixin {
  PageController _pageController = PageController();
  Timer? _timer;
  int _currentSlide = 0;
  Map<String, dynamic> _ownerSettings = {};
  bool _settingsLoaded = false;
  final List<String> filterLabels = ['All', 'Paid', 'Pending', 'Overdue'];
  final List<String> filterValues = ['all', 'paid', 'pending', 'overdue'];
  late String _billFilter;
  late TabController _tabController;

  // Animation controllers for background elements
  late AnimationController _floatingAnimationController;
  late AnimationController _rotationAnimationController;
  late AnimationController _scaleAnimationController;
  late AnimationController _slideAnimationController;
  late AnimationController _pulseAnimationController;
  late AnimationController _waveAnimationController;
  late AnimationController _particleAnimationController;
  late Animation<double> _floatingAnimation;
  late Animation<double> _rotationAnimation;
  late Animation<double> _scaleAnimation;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _pulseAnimation;
  late Animation<double> _waveAnimation;
  late Animation<double> _particleAnimation;

  @override
  void initState() {
    super.initState();
    _billFilter = filterValues[0];
    _tabController = TabController(
        length: filterLabels.length, vsync: this, initialIndex: 0);
    _tabController.addListener(() {
      setState(() {
        _billFilter = filterValues[_tabController.index];
      });
    });
    _loadOwnerSettings();
    _startAutoSlide();
    _initializeAnimations();

    // Schedule periodic notifications check
    _schedulePeriodicNotificationChecks();
  }

  Future<void> _loadOwnerSettings() async {
    try {
      final StorageService storageService = StorageService();
      final settings = await storageService.readSettings();
      setState(() {
        _ownerSettings = settings;
        _settingsLoaded = true;
      });
    } catch (e) {
      print('Error loading owner settings: $e');
      setState(() {
        _ownerSettings = {
          'ownerName': 'Property Owner',
          'ownerPhone': '9999999999',
          'ownerUPI': 'owner@upi'
        };
        _settingsLoaded = true;
      });
    }
  }

  void _schedulePeriodicNotificationChecks() {
    // Check for overdue bills every hour
    Timer.periodic(const Duration(hours: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      _checkAndSendOverdueNotifications();
    });
  }

  void _checkAndSendOverdueNotifications() {
    final billProvider = Provider.of<BillProvider>(context, listen: false);
    final tenantProvider = Provider.of<TenantProvider>(context, listen: false);
    final notificationService =
        Provider.of<NotificationService>(context, listen: false);

    final overdueBills = billProvider.getOverdueBills();

    for (final bill in overdueBills) {
      try {
        final tenant =
            tenantProvider.tenants.firstWhere((t) => t.id == bill.tenantId);
        notificationService.showBillReminderNotification(
          bill: bill,
          tenant: tenant,
        );
      } catch (e) {
        print('Error sending overdue notification: $e');
      }
    }
  }

  void _initializeAnimations() {
    // Initialize all animation controllers
    _floatingAnimationController = AnimationController(
      duration: Duration(seconds: 4),
      vsync: this,
    );
    _floatingAnimation = Tween(begin: -20.0, end: 20.0).animate(
      CurvedAnimation(
          parent: _floatingAnimationController, curve: Curves.easeInOut),
    );

    _rotationAnimationController = AnimationController(
      duration: Duration(seconds: 8),
      vsync: this,
    );
    _rotationAnimation = Tween(begin: 0.0, end: 2 * math.pi)
        .animate(_rotationAnimationController);

    _scaleAnimationController = AnimationController(
      duration: Duration(seconds: 3),
      vsync: this,
    );
    _scaleAnimation = Tween(begin: 0.8, end: 1.4).animate(
      CurvedAnimation(
          parent: _scaleAnimationController, curve: Curves.easeInOut),
    );

    _pulseAnimationController = AnimationController(
      duration: Duration(seconds: 2),
      vsync: this,
    );
    _pulseAnimation = Tween(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
          parent: _pulseAnimationController, curve: Curves.easeInOut),
    );

    _waveAnimationController = AnimationController(
      duration: Duration(seconds: 6),
      vsync: this,
    );
    _waveAnimation =
        Tween(begin: 0.0, end: 2 * math.pi).animate(_waveAnimationController);

    _particleAnimationController = AnimationController(
      duration: Duration(seconds: 5),
      vsync: this,
    );
    _particleAnimation =
        Tween(begin: 0.0, end: 1.0).animate(_particleAnimationController);

    _slideAnimationController = AnimationController(
      duration: Duration(milliseconds: 1200),
      vsync: this,
    );
    _slideAnimation = Tween(begin: Offset(0, 0.5), end: Offset.zero).animate(
      CurvedAnimation(
          parent: _slideAnimationController, curve: Curves.elasticOut),
    );

    // Start all animations
    _floatingAnimationController.repeat(reverse: true);
    _rotationAnimationController.repeat();
    _scaleAnimationController.repeat(reverse: true);
    _pulseAnimationController.repeat(reverse: true);
    _waveAnimationController.repeat();
    _particleAnimationController.repeat();
    _slideAnimationController.forward();
  }

  void _startAutoSlide() {
    _timer = Timer.periodic(Duration(seconds: 4), (timer) {
      if (!mounted) return;
      if (_currentSlide < 4) {
        _currentSlide++;
      } else {
        _currentSlide = 0;
      }

      if (_pageController.hasClients) {
        _pageController.animateToPage(
          _currentSlide,
          duration: Duration(milliseconds: 800),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    _floatingAnimationController.dispose();
    _rotationAnimationController.dispose();
    _scaleAnimationController.dispose();
    _slideAnimationController.dispose();
    _pulseAnimationController.dispose();
    _waveAnimationController.dispose();
    _particleAnimationController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_settingsLoaded) {
      return Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Consumer2<TenantProvider, BillProvider>(
      builder: (context, tenantProvider, billProvider, child) {
        final stats = _calculateStats(tenantProvider, billProvider);
        return Scaffold(
          backgroundColor: Colors.grey[50],
          body: CustomScrollView(
            slivers: [
              // Animated Header Section
              SliverToBoxAdapter(
                child: ClipRect(
                  child: _buildAnimatedHeaderSection(stats),
                ),
              ),
              // Sticky Bills Overview Header
              SliverPersistentHeader(
                pinned: true,
                floating: true,
                delegate: _StickyHeaderDelegate(
                  child: Material(
                    child: Container(
                      margin: EdgeInsets.only(top: 35),
                      padding:
                          EdgeInsets.symmetric(horizontal: 16, vertical: 0),
                      child: Column(
                        children: [
                          Text(
                            'Bills Overview',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey[800],
                            ),
                          ),
                          SizedBox(height: 4),
                          _buildFilterMenu(),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              // Bills List
              SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                sliver:
                    _buildBillsSliverList(billProvider, tenantProvider, stats),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAnimatedHeaderSection(Map<String, dynamic> stats) {
    final ownerName = _ownerSettings['ownerName'] ?? 'Property Owner';
    final firstName = ownerName.split(' ').first;
    final hour = DateTime.now().hour;
    String greeting;
    if (hour < 12) {
      greeting = 'Good morning';
    } else if (hour < 17) {
      greeting = 'Good afternoon';
    } else {
      greeting = 'Good evening';
    }

    return Container(
      height: 480,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(12),
          bottomRight: Radius.circular(12),
        ),
      ),
      child: ClipRect(
        child: Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            // Main gradient background
            Container(
              height: 480,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(8),
                  bottomRight: Radius.circular(8),
                ),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.deepOrange.withOpacity(0.4),
                    Colors.green.withOpacity(0.5),
                    Color(0xFF4facfe),
                  ],
                  stops: [0.0, 0.6, 1.0],
                ),
              ),
            ),
            // Animated floating elements (keeping existing animation code)
            _buildFloatingElement(
              top: -80,
              left: -80,
              size: 300,
              opacity: 0.3,
              animation: _floatingAnimation,
              rotationAnimation: _rotationAnimation,
              scaleAnimation: _scaleAnimation,
              maxTop: 400,
            ),
            _buildFloatingElement(
              top: 350,
              right: 200,
              size: 180,
              opacity: 0.3,
              animation: _floatingAnimation,
              scaleAnimation: _scaleAnimation,
              isReverse: true,
              maxTop: 400,
            ),
            _buildGeometricShape(
              top: 200,
              right: 20,
              size: 100,
              opacity: 0.3,
              borderRadius: 20,
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 480,
              child: _buildFloatingParticles(),
            ),
            // Header with greeting and notification button
            SafeArea(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$greeting,',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.white.withOpacity(0.8),
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        Text(
                          firstName,
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        // Notification button with badge
                        Consumer<NotificationService>(
                          builder: (context, notificationService, child) {
                            return Stack(
                              children: [
                                Container(
                                  padding: EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.2),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: IconButton(
                                    icon: Icon(
                                      Icons.notifications_outlined,
                                      color: Colors.white,
                                      size: 24,
                                    ),
                                    onPressed: () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (context) =>
                                              NotificationScreen(),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                                if (notificationService!.unreadCount > 0)
                                  Positioned(
                                    right: 6,
                                    top: 6,
                                    child: Container(
                                      padding: EdgeInsets.all(2),
                                      decoration: BoxDecoration(
                                        color: Colors.red,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      constraints: BoxConstraints(
                                        minWidth: 20,
                                        minHeight: 20,
                                      ),
                                      child: Text(
                                        notificationService.unreadCount > 99
                                            ? '99+'
                                            : notificationService.unreadCount
                                                .toString(),
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                  ),
                              ],
                            );
                          },
                        ),
                        SizedBox(width: 8),
                        // Profile button
                        Consumer<AuthService>(
                          builder: (context, authService, child) {
                            return Container(
                              padding: EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: PopupMenuButton<String>(
                                onSelected: (value) async {
                                  switch (value) {
                                    case 'profile':
                                      _showProfileDialog(authService);
                                      break;
                                    case 'logout':
                                      await authService.signOut();
                                      Navigator.of(context).pushReplacement(
                                        MaterialPageRoute(
                                          builder: (context) => LoginScreen(),
                                        ),
                                      );
                                      break;
                                  }
                                },
                                itemBuilder: (context) => [
                                  PopupMenuItem(
                                    value: 'profile',
                                    child: Row(
                                      children: [
                                        Icon(Icons.person, size: 18),
                                        SizedBox(width: 8),
                                        Text('Profile'),
                                      ],
                                    ),
                                  ),
                                  PopupMenuItem(
                                    value: 'logout',
                                    child: Row(
                                      children: [
                                        Icon(Icons.logout,
                                            size: 18, color: Colors.red),
                                        SizedBox(width: 8),
                                        Text('Logout',
                                            style:
                                                TextStyle(color: Colors.red)),
                                      ],
                                    ),
                                  ),
                                ],
                                child: CircleAvatar(
                                  radius: 20,
                                  backgroundColor:
                                      Colors.white.withOpacity(0.2),
                                  backgroundImage: authService.userPhotoUrl !=
                                          null
                                      ? NetworkImage(authService.userPhotoUrl!)
                                      : null,
                                  child: authService.userPhotoUrl == null
                                      ? Icon(
                                          Icons.person,
                                          color: Colors.white,
                                          size: 24,
                                        )
                                      : null,
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            // Glassy sliding cards
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              height: 260,
              child: PageView(
                controller: _pageController,
                onPageChanged: (index) {
                  setState(() {
                    _currentSlide = index;
                  });
                },
                children: [
                  _buildGlassySlideCard(
                    "Total Properties",
                    "${stats['totalTenants']}",
                    "Active rental units",
                    Icons.domain_rounded,
                    Colors.blue,
                  ),
                  _buildGlassySlideCard(
                    "Urgent Attention",
                    "${stats['overdueBills']}",
                    "Overdue bills",
                    Icons.priority_high_rounded,
                    Colors.red,
                  ),
                  _buildGlassySlideCard(
                    "Pending Payments",
                    "${stats['pendingBills']}",
                    "Awaiting payments",
                    Icons.pending_actions_rounded,
                    Colors.orange,
                  ),
                  _buildGlassySlideCard(
                    "On-Time Payments",
                    "${stats['paidOnTime']}",
                    "Punctual payments",
                    Icons.verified_rounded,
                    Colors.green,
                  ),
                  _buildGlassySlideCard(
                    "Total Revenue",
                    "₹${stats['totalRevenue'].toStringAsFixed(0)}",
                    "Collected income",
                    Icons.account_balance_wallet_rounded,
                    Colors.purple,
                  ),
                ],
              ),
            ),
            // Page indicators
            Positioned(
              bottom: 5,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (index) {
                  return AnimatedContainer(
                    duration: Duration(milliseconds: 300),
                    margin: EdgeInsets.symmetric(horizontal: 4),
                    width: _currentSlide == index ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: _currentSlide == index
                          ? Colors.white
                          : Colors.white.withOpacity(0.4),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  );
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showProfileDialog(AuthService authService) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 40,
              backgroundImage: authService.userPhotoUrl != null
                  ? NetworkImage(authService.userPhotoUrl!)
                  : null,
              child: authService.userPhotoUrl == null
                  ? Icon(Icons.person, size: 40)
                  : null,
            ),
            SizedBox(height: 16),
            Text(
              authService.userName ?? 'User',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 8),
            Text(
              authService.userEmail ?? '',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('Close'),
          ),
        ],
      ),
    );
  }

  // Keep all existing helper methods unchanged
  // Map<String, dynamic> _calculateStats(TenantProvider tenantProvider, BillProvider billProvider) {
  //   final totalTenants = tenantProvider.tenants.length;
  //   final allBills = billProvider.bills;
  //   final overdueBills = billProvider.getOverdueBills();
  //   final paidBills = allBills.where((bill) => bill.status == 'paid').toList();
  //   final pendingBills = allBills.where((bill) => bill.status == 'pending').toList();
  //   final partialBills = allBills.where((bill) => bill.status == 'partial').toList();
  //   final totalRevenue = paidBills.fold(0.0, (double sum, bill) => sum + (bill.paidAmount ?? bill.totalAmount));
  //   final pendingAmount = pendingBills.fold(0.0, (double sum, bill) => sum + bill.totalAmount)
  //       + partialBills.fold(0.0, (sum, bill) => sum + (bill.remainingAmount ?? 0));
  //   final onTimeBills = allBills.where((bill) =>
  //   bill.status == 'paid' && bill.paymentDate != null
  //       && bill.paymentDate!.isBefore(bill.dueDate.add(Duration(days: 1)))
  //   ).toList();
  //
  //   return {
  //     'totalTenants': totalTenants,
  //     'overdueBills': overdueBills.length,
  //     'pendingBills': pendingBills.length + partialBills.length,
  //     'paidOnTime': onTimeBills.length,
  //     'totalRevenue': totalRevenue,
  //     'pendingAmount': pendingAmount,
  //     'allBills': allBills,
  //     'paidBills': paidBills,
  //     'overdueBillsList': overdueBills,
  //   };
  // }

  Map<String, dynamic> _calculateStats(
      TenantProvider tenantProvider, BillProvider billProvider) {
    final totalTenants = tenantProvider.tenants.length;
    final allBills = billProvider.bills;

    // IMPROVED: Filter overdue bills more accurately
    final overdueBills = allBills.where((bill) {
      final now = DateTime.now();
      final isOverdue = bill.dueDate.isBefore(now) && bill.status != 'paid';

      // Don't count bills where arrear is paid even if bill status is partial
      final isArrearPaidPartial =
          bill.status == 'partial' && bill.hasArrear && bill.isArrearPaid;

      return isOverdue && !isArrearPaidPartial;
    }).toList();

    final paidBills = allBills.where((bill) => bill.status == 'paid').toList();

    // IMPROVED: Pending bills calculation
    final pendingBills = allBills.where((bill) {
      if (bill.status == 'pending') return true;

      // For partial bills, only count if there's truly remaining amount and arrear is not paid
      if (bill.status == 'partial') {
        return bill.remainingAmount != null &&
            bill.remainingAmount! > 0 &&
            !(bill.hasArrear && bill.isArrearPaid);
      }

      return false;
    }).toList();

    // IMPROVED: Revenue calculation
    final totalRevenue = paidBills.fold(
        0.0, (double sum, bill) => sum + (bill.paidAmount ?? bill.totalAmount));

    // IMPROVED: Pending amount calculation
    final pendingAmount = pendingBills.fold(0.0, (double sum, bill) {
      if (bill.status == 'pending') {
        return sum + bill.totalAmount;
      } else if (bill.status == 'partial' && bill.remainingAmount != null) {
        // Only add remaining amount if arrear is not already paid
        if (!(bill.hasArrear && bill.isArrearPaid)) {
          return sum + bill.remainingAmount!;
        }
      }
      return sum;
    });

    // IMPROVED: On-time payments calculation
    final onTimeBills = allBills
        .where((bill) =>
            bill.status == 'paid' &&
            bill.paymentDate != null &&
            bill.paymentDate!.isBefore(bill.dueDate.add(Duration(days: 1))))
        .toList();

    return {
      'totalTenants': totalTenants,
      'overdueBills': overdueBills.length,
      'pendingBills': pendingBills.length,
      'paidOnTime': onTimeBills.length,
      'totalRevenue': totalRevenue,
      'pendingAmount': pendingAmount,
      'allBills': allBills,
      'paidBills': paidBills,
      'overdueBillsList': overdueBills,
    };
  }

  Widget _buildFilterMenu() {
    return Container(
      height: 40,
      alignment: Alignment.center,
      padding: EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(width: 1.2, color: Colors.grey.withOpacity(0.23)),
        borderRadius: BorderRadius.circular(25),
      ),
      child: TabBar(
        controller: _tabController,
        indicator: BoxDecoration(
          color: Color(0xFF667eea).withOpacity(0.4),
          border:
              Border.all(width: 1.2, color: Color(0xFF667eea).withOpacity(0.1)),
          borderRadius: BorderRadius.circular(25),
          boxShadow: [
            BoxShadow(
              color: Color(0xFF667eea).withOpacity(0.10),
              blurRadius: 8,
            ),
          ],
        ),
        labelColor: Colors.white,
        indicatorColor: Colors.blue,
        dividerColor: Colors.transparent,
        unselectedLabelColor: Colors.grey[800],
        labelStyle: TextStyle(fontWeight: FontWeight.w500, fontSize: 15),
        unselectedLabelStyle:
            TextStyle(fontWeight: FontWeight.w500, fontSize: 15),
        tabs: filterLabels.map((label) => Tab(child: Text(label))).toList(),
        indicatorSize: TabBarIndicatorSize.tab,
      ),
    );
  }

  // Keep all existing animation methods unchanged
  Widget _buildFloatingElement({
    required double? top,
    double? left,
    double? right,
    required double size,
    required double opacity,
    required Animation<double> animation,
    Animation<double>? rotationAnimation,
    Animation<double>? scaleAnimation,
    bool isReverse = false,
    double? maxTop,
  }) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        double calculatedTop = top != null
            ? top + (isReverse ? -animation.value : animation.value)
            : 0;
        if (maxTop != null && calculatedTop > maxTop) {
          calculatedTop = maxTop;
        }

        return Positioned(
          top: calculatedTop,
          left: left,
          right: right,
          child: rotationAnimation != null
              ? AnimatedBuilder(
                  animation: rotationAnimation,
                  builder: (context, child) {
                    return Transform.rotate(
                      angle: rotationAnimation.value,
                      child: scaleAnimation != null
                          ? AnimatedBuilder(
                              animation: scaleAnimation,
                              builder: (context, child) {
                                return Transform.scale(
                                  scale: scaleAnimation.value * 0.7,
                                  child: Container(
                                    width: size,
                                    height: size,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Colors.white.withOpacity(opacity),
                                    ),
                                  ),
                                );
                              },
                            )
                          : Container(
                              width: size,
                              height: size,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white.withOpacity(opacity),
                              ),
                            ),
                    );
                  },
                )
              : scaleAnimation != null
                  ? AnimatedBuilder(
                      animation: scaleAnimation,
                      builder: (context, child) {
                        return Transform.scale(
                          scale: scaleAnimation.value * 0.8,
                          child: Container(
                            width: size,
                            height: size,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white.withOpacity(opacity),
                            ),
                          ),
                        );
                      },
                    )
                  : Container(
                      width: size,
                      height: size,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withOpacity(opacity),
                      ),
                    ),
        );
      },
    );
  }

  Widget _buildGeometricShape({
    required double top,
    double? left,
    double? right,
    required double size,
    required double opacity,
    double? borderRadius,
    bool isCircle = false,
  }) {
    return AnimatedBuilder(
      animation: _floatingAnimation,
      builder: (context, child) {
        double constrainedTop =
            (top + _floatingAnimation.value).clamp(0.0, 400.0);
        return Positioned(
          top: constrainedTop,
          left: left,
          right: right,
          child: AnimatedBuilder(
            animation: _rotationAnimation,
            builder: (context, child) {
              return Transform.rotate(
                angle: _rotationAnimation.value * 0.5,
                child: AnimatedBuilder(
                  animation: _pulseAnimation,
                  builder: (context, child) {
                    return Transform.scale(
                      scale: 1.0 + (_pulseAnimation.value * 0.3),
                      child: Container(
                        width: size,
                        height: size,
                        decoration: BoxDecoration(
                          borderRadius: isCircle
                              ? null
                              : BorderRadius.circular(borderRadius ?? 8),
                          shape:
                              isCircle ? BoxShape.circle : BoxShape.rectangle,
                          color: Colors.white.withOpacity(opacity),
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildFloatingParticles() {
    return AnimatedBuilder(
      animation: _particleAnimation,
      builder: (context, child) {
        return CustomPaint(
          painter: ParticlePainter(_particleAnimation.value),
        );
      },
    );
  }

  Widget _buildGlassySlideCard(String title, String value, String description,
      IconData icon, Color tintColor) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      child: ClipRRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
          child: Container(
            decoration: BoxDecoration(
              color: tintColor.withOpacity(0.2),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: tintColor.withOpacity(0.4),
                width: 0,
              ),
            ),
            padding: EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(1),
                        borderRadius: BorderRadius.circular(100),
                      ),
                      child: Icon(icon,
                          color: tintColor.withOpacity(0.6), size: 28),
                    ),
                    Spacer(),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          value,
                          style: TextStyle(
                            fontSize: 40,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                SizedBox(height: 16),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: Colors.white.withOpacity(0.9),
                  ),
                ),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.white.withOpacity(0.8),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Bill> _getFilteredBills(List<Bill> bills) {
    switch (_billFilter) {
      case 'paid':
        return bills.where((bill) => bill.status == 'paid').toList();
      case 'pending':
        return bills.where((bill) {
          if (bill.status == 'pending') return true;

          // For partial bills, only show if there's remaining amount and arrear is not paid
          if (bill.status == 'partial') {
            return bill.remainingAmount != null &&
                bill.remainingAmount! > 0 &&
                !(bill.hasArrear && bill.isArrearPaid);
          }

          return false;
        }).toList();
      case 'overdue':
        final now = DateTime.now();
        return bills.where((bill) {
          final isOverdue = bill.dueDate.isBefore(now) && bill.status != 'paid';

          // Don't show bills where arrear is paid even if bill status is partial
          final isArrearPaidPartial =
              bill.status == 'partial' && bill.hasArrear && bill.isArrearPaid;

          return isOverdue && !isArrearPaidPartial;
        }).toList();
      default:
        return bills;
    }
  }

  Widget _buildBillsSliverList(BillProvider billProvider,
      TenantProvider tenantProvider, Map<String, dynamic> stats) {
    final filteredBills = _getFilteredBills(stats['allBills']);
    filteredBills.sort((a, b) => b.generatedDate.compareTo(a.generatedDate));

    if (filteredBills.isEmpty) {
      return SliverFillRemaining(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.receipt_long_outlined,
                  size: 64, color: Colors.grey[400]),
              SizedBox(height: 16),
              Text(
                'No ${_billFilter == 'all' ? '' : _billFilter} bills found',
                style: TextStyle(color: Colors.grey[600], fontSize: 16),
              ),
            ],
          ),
        ),
      );
    }

    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, index) {
          final bill = filteredBills[index];
          final tenant =
              tenantProvider.tenants.firstWhere((t) => t.id == bill.tenantId);
          return _buildUniformBillCard(bill, tenant);
        },
        childCount: filteredBills.length,
      ),
    );
  }

  // Widget _buildUniformBillCard(Bill bill, Tenant tenant) {
  //   return Container(
  //     color: Colors.grey[50],
  //     margin: EdgeInsets.symmetric(vertical: 12),
  //     child: InkWell(
  //       onTap: () {
  //         Navigator.of(context).push(
  //           MaterialPageRoute(
  //             builder: (context) => BillDetailScreen(bill: bill, tenant: tenant),
  //           ),
  //         );
  //       },
  //       borderRadius: BorderRadius.circular(16),
  //       child: Container(
  //         padding: EdgeInsets.all(16),
  //         decoration: BoxDecoration(
  //           color: Colors.white,
  //           borderRadius: BorderRadius.circular(16),
  //           border: Border.all(color: Color(0xFF667eea).withOpacity(0.3), width: 1),
  //         ),
  //         child: Column(
  //           crossAxisAlignment: CrossAxisAlignment.start,
  //           children: [
  //             Row(
  //               children: [
  //                 Container(
  //                   width: 45,
  //                   height: 45,
  //                   decoration: BoxDecoration(
  //                     color: Color(0xFF667eea),
  //                     borderRadius: BorderRadius.circular(12),
  //                   ),
  //                   child: Center(
  //                     child: Text(
  //                       tenant.roomNumber,
  //                       style: TextStyle(
  //                         color: Colors.white,
  //                         fontWeight: FontWeight.bold,
  //                         fontSize: 14,
  //                       ),
  //                     ),
  //                   ),
  //                 ),
  //                 SizedBox(width: 12),
  //                 Expanded(
  //                   child: Column(
  //                     crossAxisAlignment: CrossAxisAlignment.start,
  //                     children: [
  //                       Text(
  //                         tenant.name,
  //                         style: TextStyle(
  //                           fontSize: 16,
  //                           fontWeight: FontWeight.bold,
  //                           color: Colors.grey[800],
  //                         ),
  //                         overflow: TextOverflow.ellipsis,
  //                       ),
  //                       Text(
  //                         bill.billMonth,
  //                         style: TextStyle(
  //                           color: Colors.grey[600],
  //                           fontSize: 13,
  //                         ),
  //                       ),
  //                     ],
  //                   ),
  //                 ),
  //                 Column(
  //                   crossAxisAlignment: CrossAxisAlignment.end,
  //                   children: [
  //                     Text(
  //                       '₹${bill.totalAmount.toStringAsFixed(0)}',
  //                       style: TextStyle(
  //                         fontSize: 18,
  //                         fontWeight: FontWeight.bold,
  //                         color: Color(0xFF667eea),
  //                       ),
  //                     ),
  //                     Container(
  //                       padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
  //                       decoration: BoxDecoration(
  //                         color: _getStatusColor(bill.status).withOpacity(0.1),
  //                         borderRadius: BorderRadius.circular(8),
  //                       ),
  //                       child: Text(
  //                         bill.status.toUpperCase(),
  //                         style: TextStyle(
  //                           color: _getStatusColor(bill.status),
  //                           fontSize: 10,
  //                           fontWeight: FontWeight.bold,
  //                         ),
  //                       ),
  //                     ),
  //                   ],
  //                 ),
  //               ],
  //             ),
  //             if (bill.status == 'partial' && bill.remainingAmount != null) ...[
  //               SizedBox(height: 12),
  //               Container(
  //                 padding: EdgeInsets.all(10),
  //                 decoration: BoxDecoration(
  //                   color: Colors.blue.withOpacity(0.1),
  //                   borderRadius: BorderRadius.circular(8),
  //                 ),
  //                 child: Row(
  //                   children: [
  //                     Icon(Icons.info_outline, size: 14, color: Colors.blue),
  //                     SizedBox(width: 6),
  //                     Text(
  //                       'Remaining: ₹${bill.remainingAmount!.toStringAsFixed(0)}',
  //                       style: TextStyle(
  //                         color: Colors.blue[700],
  //                         fontSize: 12,
  //                         fontWeight: FontWeight.w500,
  //                       ),
  //                     ),
  //                   ],
  //                 ),
  //               ),
  //             ],
  //           ],
  //         ),
  //       ),
  //     ),
  //   );
  // }

  Widget _buildUniformBillCard(Bill bill, Tenant tenant) {
    // Determine the actual display status
    String displayStatus = bill.status;
    if (bill.status == 'partial' && bill.hasArrear && bill.isArrearPaid) {
      // If arrear is paid but bill is still partial, check if current bill amount is paid
      final currentBillAmount = bill.totalAmount - (bill.arrearAmount ?? 0);
      final paidForCurrentBill =
          (bill.paidAmount ?? 0) - (bill.arrearAmount ?? 0);

      if (paidForCurrentBill >= currentBillAmount) {
        displayStatus = 'paid';
      }
    }

    return Container(
      color: Colors.grey[50],
      margin: EdgeInsets.symmetric(vertical: 12),
      child: InkWell(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) =>
                  BillDetailScreen(bill: bill, tenant: tenant),
            ),
          );
        },
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border:
                Border.all(color: Color(0xFF667eea).withOpacity(0.3), width: 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 45,
                    height: 45,
                    decoration: BoxDecoration(
                      color: Color(0xFF667eea),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: Text(
                        tenant.roomNumber,
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tenant.name,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey[800],
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          bill.billMonth,
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 13,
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
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF667eea),
                        ),
                      ),
                      Container(
                        padding:
                            EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color:
                              _getStatusColor(displayStatus).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          displayStatus.toUpperCase(),
                          style: TextStyle(
                            color: _getStatusColor(displayStatus),
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              // Show remaining amount only if there's truly a remaining amount and arrear is not paid
              if (bill.status == 'partial' &&
                  bill.remainingAmount != null &&
                  bill.remainingAmount! > 0 &&
                  !(bill.hasArrear && bill.isArrearPaid)) ...[
                SizedBox(height: 12),
                Container(
                  padding: EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, size: 14, color: Colors.blue),
                      SizedBox(width: 6),
                      Text(
                        'Remaining: ₹${bill.remainingAmount!.toStringAsFixed(0)}',
                        style: TextStyle(
                          color: Colors.blue[700],
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              // Show arrear status information
              if (bill.hasArrear) ...[
                SizedBox(height: 12),
                Container(
                  padding: EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: bill.isArrearPaid
                        ? Colors.green.withOpacity(0.1)
                        : Colors.orange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        bill.isArrearPaid ? Icons.check_circle : Icons.warning,
                        size: 14,
                        color: bill.isArrearPaid ? Colors.green : Colors.orange,
                      ),
                      SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          bill.isArrearPaid
                              ? 'Previous arrear of ₹${bill.arrearAmount!.toStringAsFixed(0)} was paid'
                              : 'Includes arrear of ₹${bill.arrearAmount!.toStringAsFixed(0)}',
                          style: TextStyle(
                            color: bill.isArrearPaid
                                ? Colors.green[700]
                                : Colors.orange[700],
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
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
}

// Keep existing classes unchanged
class _StickyHeaderDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;
  _StickyHeaderDelegate({required this.child});

  @override
  Widget build(
          BuildContext context, double shrinkOffset, bool overlapsContent) =>
      child;

  @override
  double get maxExtent => 110.0;

  @override
  double get minExtent => 110.0;

  @override
  bool shouldRebuild(covariant SliverPersistentHeaderDelegate oldDelegate) =>
      false;
}

class ParticlePainter extends CustomPainter {
  final double animationValue;
  ParticlePainter(this.animationValue);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.3)
      ..style = PaintingStyle.fill;

    for (int i = 0; i < 15; i++) {
      final x = ((size.width * 0.1 * i) + (30 * math.sin(animationValue + i)))
          .clamp(0.0, size.width);
      final y = ((size.height * 0.1 * (i % 3)) +
              (20 * math.cos(animationValue + i * 0.5)))
          .clamp(0.0, size.height);
      final radius = 2 + (2 * math.sin(animationValue * 2 + i));
      canvas.drawCircle(Offset(x, y), radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

// Keep existing GlassyPillNavBar unchanged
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

class _GlassyPillNavBarState extends State<GlassyPillNavBar>
    with SingleTickerProviderStateMixin {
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
    _animation = Tween(
      begin: _oldIndex.toDouble(),
      end: widget.currentIndex.toDouble(),
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
  }

  @override
  void didUpdateWidget(covariant GlassyPillNavBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex != widget.currentIndex) {
      _oldIndex = oldWidget.currentIndex;
      _animation = Tween(
        begin: _oldIndex.toDouble(),
        end: widget.currentIndex.toDouble(),
      ).animate(
        CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
      );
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
    final Color activeColor = Color(0xFF667eea);
    final Color inactiveColor = Colors.grey.shade600;
    final double navBarHeight = 100;
    final int count = 4;

    return Container(
      height: navBarHeight,
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(top: BorderSide(width: 1, color: Colors.white38)),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(12),
          topRight: Radius.circular(12),
        ),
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
                            gradient: LinearGradient(
                              colors: [
                                activeColor.withOpacity(0.2),
                                activeColor.withOpacity(0.1),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: activeColor.withOpacity(0.15),
                              width: 1.2,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
              Row(
                children: [
                  _buildItem(Icons.dashboard, "Dashboard", 0, activeColor,
                      inactiveColor),
                  _buildItem(
                      Icons.people, "Tenants", 1, activeColor, inactiveColor),
                  _buildItem(Icons.receipt_long, "Bills", 2, activeColor,
                      inactiveColor),
                  _buildItem(Icons.settings, "Settings", 3, activeColor,
                      inactiveColor),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildItem(IconData icon, String label, int index, Color activeColor,
      Color inactiveColor) {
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
