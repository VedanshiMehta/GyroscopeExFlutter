import 'package:flutter/material.dart';

class AccelerometerWidget extends StatelessWidget {
  final double ballSize;
  final double ballX;
  final double ballY;
  final double width;
  final double height;
  const AccelerometerWidget({
    super.key,
    required this.ballSize,
    required this.ballX,
    required this.ballY,
    required this.width,
    required this.height,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(child: CustomPaint(painter: _AreaPainter())),
        Positioned(
          left: ballX.clamp(0.0, (width - ballSize)),
          top: ballY.clamp(0.0, (height - ballSize)),
          child: Container(
            width: ballSize,
            height: ballSize,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [Colors.orangeAccent, Colors.deepOrange.shade700],
              ),
              boxShadow: const [
                BoxShadow(
                  blurRadius: 6,
                  offset: Offset(0, 4),
                  color: Colors.black54,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _AreaPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final border = Paint()
      ..color = Colors.white12
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawRect(Offset.zero & size, border);

    final center = Offset(size.width / 2, size.height / 2);
    final cross = Paint()
      ..color = Colors.white12
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(center.dx - 20, center.dy),
      Offset(center.dx + 20, center.dy),
      cross,
    );
    canvas.drawLine(
      Offset(center.dx, center.dy - 20),
      Offset(center.dx, center.dy + 20),
      cross,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
