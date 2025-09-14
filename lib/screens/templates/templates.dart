// Export all template components
export 'cards.dart';
export 'info_components.dart';
export 'buttons.dart';

// Keep existing components for backward compatibility
import 'dart:ui';
import 'package:flutter/material.dart';

class GlassyContainer extends StatelessWidget {
  final Widget child;
  final double borderRadius;
  final Color color;
  final double blurSigma;
  final EdgeInsetsGeometry padding;
  final BoxShadow? boxShadow;

  const GlassyContainer({
    Key? key,
    required this.child,
    this.borderRadius = 20,
    this.color = const Color(0xFFF4F2FF),
    this.blurSigma = 12,
    this.padding = const EdgeInsets.all(16),
    this.boxShadow,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: color.withOpacity(0.56),
            borderRadius: BorderRadius.circular(borderRadius),
            boxShadow: boxShadow != null
                ? [boxShadow!]
                : [
              const BoxShadow(
                color: Colors.black12,
                blurRadius: 14,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}

class ItemContainer extends StatelessWidget {
  final Widget child;
  final double borderRadius;
  final Color color;
  final double blurSigma;
  final EdgeInsetsGeometry padding;
  final BoxShadow? boxShadow;
  final double borderWidth;
  final Color borderColor;

  const ItemContainer({
    Key? key,
    required this.child,
    this.borderRadius = 16,
    this.color = Colors.white,
    this.blurSigma = 12,
    this.padding = const EdgeInsets.all(16),
    this.boxShadow,
    this.borderWidth = 1,
    this.borderColor = Colors.grey,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: color,
        border: Border.all(
          width: borderWidth,
          color: borderColor.withOpacity(0.6),
        ),
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: boxShadow != null
            ? [boxShadow!]
            : [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );
  }
}

// Utility functions
class TemplateUtils {
  static Color getStatusColor(String status) {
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

  static IconData getStatusIcon(String status) {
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

  static String formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  static String formatCurrency(double amount) {
    return '₹${amount.toStringAsFixed(0)}';
  }
}