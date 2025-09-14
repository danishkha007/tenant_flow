import 'package:flutter/material.dart';

class ClassyCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color backgroundColor;
  final List<BoxShadow>? boxShadow;
  final Border? border;
  final Gradient? gradient;
  final double? elevation;

  const ClassyCard({
    Key? key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.borderRadius = 16,
    this.backgroundColor = Colors.white,
    this.boxShadow,
    this.border,
    this.gradient,
    this.elevation,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: gradient == null ? backgroundColor : null,
        gradient: gradient,
        borderRadius: BorderRadius.circular(borderRadius),
        border: border ?? Border.all(color: Colors.grey.withOpacity(0.3), width: 1),
        boxShadow: boxShadow ?? [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );
  }
}

class GradientCard extends StatelessWidget {
  final Widget child;
  final List<Color> gradientColors;
  final EdgeInsetsGeometry padding;
  final double borderRadius;

  const GradientCard({
    Key? key,
    required this.child,
    required this.gradientColors,
    this.padding = const EdgeInsets.all(20),
    this.borderRadius = 16,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ClassyCard(
      padding: padding,
      borderRadius: borderRadius,
      gradient: LinearGradient(
        colors: gradientColors,
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      child: child,
    );
  }
}

class StatusCard extends StatelessWidget {
  final Widget child;
  final String status;
  final EdgeInsetsGeometry padding;
  final double borderRadius;

  const StatusCard({
    Key? key,
    required this.child,
    required this.status,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius = 12,
  }) : super(key: key);

  Color _getStatusColor() {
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

  @override
  Widget build(BuildContext context) {
    final statusColor = _getStatusColor();
    return ClassyCard(
      padding: padding,
      borderRadius: borderRadius,
      border: Border.all(color: statusColor.withOpacity(0.3), width: 2),
      backgroundColor: statusColor.withOpacity(0.05),
      child: child,
    );
  }
}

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
    return ClassyCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      borderRadius: 16,
      backgroundColor: Colors.white,
      child: Stack(
        children: [
          // Artistic icon background
          Positioned(
            bottom: -12,
            right: -10,
            child: Icon(
              icon,
              size: 80,
              color: accentColor.withOpacity(0.13),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header text
              Text(
                header,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: accentColor.withOpacity(0.85),
                  letterSpacing: 0.7,
                ),
              ),
              // Divider
              Container(
                margin: const EdgeInsets.symmetric(vertical: 7),
                height: 2,
                width: 40,
                decoration: BoxDecoration(
                  color: accentColor.withOpacity(0.38),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 10),
              // Value text
              Text(
                valueText,
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: accentColor,
                  shadows: [
                    Shadow(
                      blurRadius: 2,
                      color: accentColor.withOpacity(0.09),
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class TenantCard extends StatelessWidget {
  final String name;
  final String roomNumber;
  final String phone;
  final double currentRent;
  final int billingDate;
  final double? pendingAmount;
  final VoidCallback? onTap;
  final Widget? trailing;

  const TenantCard({
    Key? key,
    required this.name,
    required this.roomNumber,
    required this.phone,
    required this.currentRent,
    required this.billingDate,
    this.pendingAmount,
    this.onTap,
    this.trailing,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ClassyCard(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Column(
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: Theme.of(context).primaryColor,
                  child: Text(
                    name.isNotEmpty ? name.substring(0, 1).toUpperCase() : 'T',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Room $roomNumber',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
                if (trailing != null) trailing!,
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                _InfoChip(
                  icon: Icons.phone,
                  text: phone,
                  color: Colors.blue,
                ),
                const SizedBox(width: 8),
                _InfoChip(
                  icon: Icons.currency_rupee,
                  text: currentRent.toStringAsFixed(0),
                  color: Colors.green,
                ),
                const SizedBox(width: 8),
                _InfoChip(
                  icon: Icons.calendar_today,
                  text: '${billingDate}${_getOrdinalSuffix(billingDate)}',
                  color: Colors.grey,
                ),
              ],
            ),
            if (pendingAmount != null && pendingAmount! > 0) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orange.withOpacity(0.5)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.warning, size: 16, color: Colors.orange),
                    const SizedBox(width: 4),
                    Text(
                      'Pending: ₹${pendingAmount!.toStringAsFixed(0)}',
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

  String _getOrdinalSuffix(int number) {
    if (number >= 11 && number <= 13) return 'th';
    switch (number % 10) {
      case 1: return 'st';
      case 2: return 'nd';
      case 3: return 'rd';
      default: return 'th';
    }
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;

  const _InfoChip({
    required this.icon,
    required this.text,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        border: Border.all(width: 1, color: color.withOpacity(0.5)),
        borderRadius: BorderRadius.circular(50),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              fontSize: 12,
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}