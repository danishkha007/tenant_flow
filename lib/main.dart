import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:tenant_flow/providers/payment_provider.dart';
import 'package:tenant_flow/services/notification_service.dart';
import 'providers/tenant_provider.dart';
import 'providers/bill_provider.dart';
import 'screens/dashboard_screen.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'services/auth_service.dart';
import 'services/drive_service.dart';
import 'screens/login_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  await NotificationService().initialize();
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // FIXED: Removed duplicate provider definitions
        // Core providers (only define once)
        ChangeNotifierProvider(create: (context) => TenantProvider()),
        ChangeNotifierProvider(create: (context) => BillProvider()),
        ChangeNotifierProvider(create: (context) => PaymentProvider()),

        // Authentication
        ChangeNotifierProvider(create: (context) => AuthService()),

        // Drive service (depends on AuthService)
        ChangeNotifierProxyProvider<AuthService, DriveService>(
          create: (context) => DriveService(
            Provider.of<AuthService>(context, listen: false),
          ),
          update: (context, authService, driveService) =>
          driveService ?? DriveService(authService),
        ),

        // Notification service (singleton)
        ChangeNotifierProvider.value(value: NotificationService()),
      ],
      child: Consumer<AuthService>(
        builder: (context, authService, child) {
          return MaterialApp(
            title: 'TenantFlow',
            theme: _buildTheme(),
            home: AuthWrapper(),
            debugShowCheckedModeBanner: false,
          );
        },
      ),
    );
  }

  ThemeData _buildTheme() {
    const primaryColor = Color(0xFF25EBBD); // Blue-600
    const secondaryColor = Color(0xFF10B981); // Green-500
    const surfaceColor = Color(0xFFF8FAFC); // Slate-50
    const errorColor = Color(0xFFEF4444); // Red-500
    const warningColor = Color(0xFFF59E0B); // Yellow-500

    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryColor,
        brightness: Brightness.light,
        surface: surfaceColor,
        error: errorColor,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        elevation: 2,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          elevation: 2,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        filled: true,
        fillColor: Colors.white,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surfaceColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    );
  }
}

class AuthWrapper extends StatefulWidget {
  @override
  _AuthWrapperState createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  @override
  void initState() {
    super.initState();
    _initializeServices();
  }

  Future<void> _initializeServices() async {
    final authService = Provider.of<AuthService>(context, listen: false);
    // If user is authenticated, initialize other services
    if (authService.isAuthenticated) {
      await _loadDataAndServices();
    }
  }

  Future<void> _loadDataAndServices() async {
    final tenantProvider = Provider.of<TenantProvider>(context, listen: false);
    final billProvider = Provider.of<BillProvider>(context, listen: false);
    final paymentProvider = Provider.of<PaymentProvider>(context, listen: false);
    final driveService = Provider.of<DriveService>(context, listen: false);
    final notificationService = Provider.of<NotificationService>(context, listen: false);

    try {
      // FIXED: Load all data (removed duplicate loading)
      await Future.wait([
        tenantProvider.loadTenants(),
        billProvider.loadBills(),
        paymentProvider.loadPayments(),
      ]);

      // Set up provider relationships
      billProvider.setPaymentProvider(paymentProvider);

      // Update consolidated amounts for all tenants
      await tenantProvider.updateAllTenantsConsolidatedAmounts(
        billProvider.bills,
        paymentProvider.payments,
      );

      // Try to sync with Google Drive if available
      // await driveService.autoSync();

      // Schedule notifications for overdue bills
      final overdueBills = billProvider.getOverdueBills();
      if (overdueBills.isNotEmpty) {
        await notificationService.scheduleOverdueBillReminders(
          overdueBills,
          tenantProvider.tenants,
        );
      }

      // Show revenue notification if significant revenue collected recently
      _checkAndShowRevenueNotification(billProvider, notificationService);
    } catch (e) {
      print('Error loading data and services: $e');
    }
  }

  void _checkAndShowRevenueNotification(
      BillProvider billProvider,
      NotificationService notificationService,
      ) {
    final recentPaidBills = billProvider.bills
        .where((bill) =>
    bill.status == 'paid' &&
        bill.paymentDate != null &&
        DateTime.now().difference(bill.paymentDate!).inDays <= 7)
        .toList();

    if (recentPaidBills.isNotEmpty) {
      final weeklyRevenue = recentPaidBills.fold(
        0.0,
            (double sum, bill) => sum + (bill.paidAmount ?? bill.totalAmount),
      );

      if (weeklyRevenue > 0) {
        notificationService.showRevenueUpdateNotification(
          totalRevenue: weeklyRevenue,
          period: 'this week',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthService>(
      builder: (context, authService, child) {
        // Show loading screen while checking authentication
        if (authService.isLoading) {
          return Scaffold(
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text(
                    'Loading...',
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

        // Show appropriate screen based on authentication state
        if (authService.isAuthenticated) {
          return DashboardScreenWithLoader();
        } else {
          return LoginScreen();
        }
      },
    );
  }
}

class DashboardScreenWithLoader extends StatefulWidget {
  @override
  _DashboardScreenWithLoaderState createState() => _DashboardScreenWithLoaderState();
}

class _DashboardScreenWithLoaderState extends State<DashboardScreenWithLoader> {
  bool _dataLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    await Future.delayed(Duration(milliseconds: 500)); // Small delay for UX

    final tenantProvider = Provider.of<TenantProvider>(context, listen: false);
    final billProvider = Provider.of<BillProvider>(context, listen: false);
    final paymentProvider = Provider.of<PaymentProvider>(context, listen: false);
    final driveService = Provider.of<DriveService>(context, listen: false);

    try {
      // FIXED: Load data from all providers (removed duplicate loading)
      await Future.wait([
        tenantProvider.loadTenants(),
        billProvider.loadBills(),
        paymentProvider.loadPayments(),
      ]);

      // Set up provider relationships
      billProvider.setPaymentProvider(paymentProvider);

      // Update consolidated amounts
      await tenantProvider.updateAllTenantsConsolidatedAmounts(
        billProvider.bills,
        paymentProvider.payments,
      );

      // Auto sync with Drive
      await driveService.autoSync();

      setState(() {
        _dataLoaded = true;
      });
    } catch (e) {
      print('Error loading data: $e');
      setState(() {
        _dataLoaded = true; // Still show dashboard even if loading fails
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_dataLoaded) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.home_work_rounded,
                size: 80,
                color: Theme.of(context).primaryColor.withOpacity(0.5),
              ),
              SizedBox(height: 24),
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text(
                'Loading your property data...',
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

    return DashboardScreen();
  }
}