import 'dart:ui';
import 'package:flutter/material.dart';
import '../core/theme/colors.dart';

class StaticMeshBackground extends StatelessWidget {
  const StaticMeshBackground({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    final baseColor = isDark ? kSurface00 : Colors.grey.shade100;
    final blob1 = isDark ? kNeonViolet : Colors.purpleAccent;
    final blob2 = isDark ? kNeonCyan : Colors.lightBlueAccent;
    final blob3 = isDark ? const Color(0xFF1E3A8A) : Colors.pinkAccent.shade100;
    final noiseColor = isDark ? Colors.black.withValues(alpha: 0.2) : Colors.white.withValues(alpha: 0.5);

    return Container(
      color: baseColor,
      child: Stack(
        children: [
          // 1. Base background
          Container(color: baseColor),

          // 2. Large blob top-left
          Positioned(
            left: MediaQuery.of(context).size.width * 0.1,
            top: MediaQuery.of(context).size.height * 0.1,
            child: _GlowingBlob(color: blob1, size: 400),
          ),

          // 3. Blob bottom-right
          Positioned(
            right: MediaQuery.of(context).size.width * 0.05,
            bottom: MediaQuery.of(context).size.height * 0.2,
            child: _GlowingBlob(color: blob2, size: 300),
          ),

          // 4. Subtle blob top-right
          Positioned(
            right: -50,
            top: -50,
            child: _GlowingBlob(color: blob3, size: 350), 
          ),

          // 5. Heavy blur layer to blend the blobs into a mesh gradient
          BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 100, sigmaY: 100),
            child: Container(color: Colors.transparent),
          ),
          
          // 6. Subtle noise texture (simulated with a light overlay)
          Container(color: noiseColor),
        ],
      ),
    );
  }
}

class _GlowingBlob extends StatelessWidget {
  final Color color;
  final double size;

  const _GlowingBlob({required this.color, required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.5),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.6),
            blurRadius: size / 2,
            spreadRadius: size / 4,
          )
        ],
      ),
    );
  }
}
