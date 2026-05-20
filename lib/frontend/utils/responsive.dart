import 'package:flutter/material.dart';

class Responsive {
  static double width(BuildContext context) =>
      MediaQuery.of(context).size.width;

  static double height(BuildContext context) =>
      MediaQuery.of(context).size.height;

  static bool isSmall(BuildContext context) => width(context) < 360;

  static bool isMobile(BuildContext context) => width(context) < 600;

  static bool isTablet(BuildContext context) =>
      width(context) >= 600 && width(context) < 1024;

  static bool isDesktop(BuildContext context) => width(context) >= 1024;

  // Responsive font size
  static double fontSize(BuildContext context, double size) {
    double w = width(context);
    if (w < 360) return size * 0.85;
    if (w < 400) return size;
    if (w < 600) return size * 1.05;
    return size * 1.1;
  }

  // Responsive padding
  static EdgeInsets padding(BuildContext context) {
    double w = width(context);
    if (w < 360) return const EdgeInsets.all(8);
    if (w < 600) return const EdgeInsets.all(16);
    return const EdgeInsets.all(24);
  }

  // Responsive grid columns
  static int gridColumns(BuildContext context) {
    double w = width(context);
    if (w < 600) return 2;
    if (w < 900) return 3;
    return 4;
  }
}
