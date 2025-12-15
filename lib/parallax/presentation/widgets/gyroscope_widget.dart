import 'package:flutter/material.dart';
import 'package:gyroscope/constants/images.dart';
import 'dart:math' as math;

class GyroscopeWidget extends StatelessWidget {
  final double gyroAngX;
  final double gyroAngY;
  final double gyroAngZ;
  final double width;
  final double height;
  const GyroscopeWidget({
    super.key,
    required this.gyroAngX,
    required this.gyroAngY,
    required this.gyroAngZ,
    required this.width,
    required this.height,
  });

  @override
  Widget build(BuildContext context) {
    final backgroundImageUrl =
        'https://static0.srcdn.com/wordpress/wp-content/uploads/2021/10/be076-16346395896405-1920.jpg';

    // The Matrix and Scaling calculations remain the same for the spinning image
    final Matrix4 mat = Matrix4.identity();
    mat.setEntry(3, 2, 0.001);
    mat.rotateX(gyroAngX);
    mat.rotateY(gyroAngY);
    mat.rotateZ(gyroAngZ);

    final scale = (1.0 + (gyroAngX.clamp(-0.6, 0.6) * 0.25)).clamp(0.75, 1.25);
    final imageSize = math.min(width, height) * 0.55;
    return Stack(
      // Changed return to Stack to layer background and foreground
      children: [
        // 1. Full-screen Background Image
        Positioned.fill(
          child: Container(
            decoration: BoxDecoration(
              image: DecorationImage(
                image: NetworkImage(backgroundImageUrl),
                fit: BoxFit.cover,
                // Optional: A slight overlay to help the foreground image stand out
                colorFilter: ColorFilter.mode(
                  Colors.black.withValues(alpha: .3),
                  BlendMode.darken,
                ),
              ),
            ),
          ),
        ),

        // 2. The existing Gyro-controlled spinning image
        Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Transform(
                transform: mat,
                alignment: Alignment.center,
                child: Transform.scale(
                  scale: scale,
                  child: SizedBox(
                    width: imageSize,
                    height: imageSize,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.asset(
                        Images.hutao, // Foreground image
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
