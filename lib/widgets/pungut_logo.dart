import 'package:flutter/material.dart';

/// Logo resmi PUNGUT (sama dengan logo navbar pada situs web).
class PungutLogo extends StatelessWidget {
  const PungutLogo({super.key, this.size = 32});

  final double size;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.25),
      child: Image.asset(
        'assets/images/pungut_logo.png',
        width: size,
        height: size,
        fit: BoxFit.cover,
      ),
    );
  }
}
