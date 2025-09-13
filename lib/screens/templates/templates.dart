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
                    BoxShadow(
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
      margin: EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: color,
        border:
            Border.all(width: borderWidth, color: borderColor.withOpacity(0.6)),
        borderRadius: BorderRadius.circular(borderRadius),
        // boxShadow: boxShadow != null
        //     ? [boxShadow!]
        //     : [
        //         const BoxShadow(
        //           color: Colors.black12,
        //           blurRadius: 1,
        //           offset: Offset(0, 0),
        //         ),
        //       ],
      ),
      child: child,
    );
  }
}
