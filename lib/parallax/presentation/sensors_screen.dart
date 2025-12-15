import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:sensors_plus/sensors_plus.dart';

import 'widgets/accelerometer_widget.dart';
import 'widgets/gyroscope_widget.dart';

class SensorsScreen extends StatefulWidget {
  const SensorsScreen({super.key});
  @override
  State<SensorsScreen> createState() => _SensorsScreen();
}

class _SensorsScreen extends State<SensorsScreen>
    with SingleTickerProviderStateMixin {
  static const double ballSize = 56.0;
  static const double accelSensitivity = 40.0;
  static const double accelFriction = 0.90;
  static const double accelDeadZone = 0.12;
  static const double accelMoveScale = 4.0;

  static const double gyroSensitivity = 1.0;
  static const double gyroDeadZone = 0.01;
  static const double gyroDamping = 0.98;

  bool isGyroMode = false;

  // --- Accelerometer (ball) state ---
  double ballX = 0.0;
  double ballY = 0.0;
  double ballVx = 0.0;
  double ballVy = 0.0;

  // --- Gyroscope (image) state ---
  double gyroAngX = 0.0; // pitch-like
  double gyroAngY = 0.0; // roll-like
  double gyroAngZ = 0.0; // yaw-like

  // sensor subscriptions
  StreamSubscription<AccelerometerEvent>? _accSub;
  StreamSubscription<GyroscopeEvent>? _gyroSub;

  // timing & ticker for physics
  double _prevTime = DateTime.now().millisecondsSinceEpoch.toDouble();
  late Ticker _ticker;

  // container key for sizes
  final GlobalKey _containerKey = GlobalKey();

  // live sensor values (optional debug)
  double _lastAccX = 0.0, _lastAccY = 0.0, _lastAccZ = 0.0;
  double _lastGyroX = 0.0, _lastGyroY = 0.0, _lastGyroZ = 0.0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(isGyroMode ? 'Gyroscope' : 'Accelerometer'),
        centerTitle: false,
        actions: [
          Row(
            children: [
              const Padding(
                padding: EdgeInsets.only(right: 6.0),
                child: Text('Accel'),
              ),
              Switch(
                value: isGyroMode,
                onChanged: (value) {
                  setState(() {
                    isGyroMode = value;
                    if (!isGyroMode) {
                      // Center the ball immediately after switching to Accel mode
                      WidgetsBinding.instance.addPostFrameCallback(
                        (_) => _centerBall(),
                      );
                    }
                  });
                },
                activeThumbColor: Colors.teal,
              ),
              const Padding(
                padding: EdgeInsets.only(right: 8.0),
                child: Text('Gyro'),
              ),
            ],
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final height = constraints.maxHeight;

          return GestureDetector(
            onDoubleTap: () {
              // Double tap resets both
              _resetGyro();
              _centerBall();
            },
            child: Container(
              key: _containerKey,
              color: Colors.black.withValues(alpha: .7),
              width: width,
              height: height,
              child: Stack(
                children: [
                  if (!isGyroMode)
                    AccelerometerWidget(
                      ballSize: ballSize,
                      ballX: ballX,
                      ballY: ballY,
                      width: width,
                      height: height,
                    )
                  else
                    GyroscopeWidget(
                      width: width,
                      height: height,
                      gyroAngX: gyroAngX,
                      gyroAngY: gyroAngY,
                      gyroAngZ: gyroAngZ,
                    ),
                  // Values of Gyro or Accel
                  Positioned(
                    left: 20,
                    bottom: 30,
                    right: 12,
                    child: Text(
                      isGyroMode
                          ? 'Gyro (rad/s) - x: ${_lastGyroX.toStringAsFixed(3)} , y: ${_lastGyroY.toStringAsFixed(3)} , z: ${_lastGyroZ.toStringAsFixed(3)}'
                          : 'Accel (m/s^2) - x: ${_lastAccX.toStringAsFixed(2)} , y: ${_lastAccY.toStringAsFixed(2)} , z: ${_lastAccZ.toStringAsFixed(2)}',
                      style: const TextStyle(fontSize: 16, color: Colors.white),
                    ),
                  ),

                  if (isGyroMode)
                    Positioned(
                      left: 12,
                      top: 12,
                      child: ElevatedButton(
                        onPressed: _resetGyro,
                        child: const Text('Reset Orientation'),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _accSub?.cancel();
    _gyroSub?.cancel();
    _ticker.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    // Center the ball on initial layout
    WidgetsBinding.instance.addPostFrameCallback((_) => _centerBall());
    _startSensors();
    _ticker = createTicker(_tick)..start();
  }

  // center ball when switching modes or on layout change
  void _centerBall() {
    if (_containerKey.currentContext == null) return;
    final RenderBox box =
        _containerKey.currentContext!.findRenderObject() as RenderBox;
    final Size size = box.size;
    setState(() {
      ballX = (size.width - ballSize) / 2;
      ballY = (size.height - ballSize) / 2;
      ballVx = 0;
      ballVy = 0;
    });
  }

  // === Gyro integration to produce rotation angles ===
  void _integrateGyro(double dt) {
    final gx = (_lastGyroX.abs() < gyroDeadZone) ? 0.0 : _lastGyroX;
    final gy = (_lastGyroY.abs() < gyroDeadZone) ? 0.0 : _lastGyroY;
    final gz = (_lastGyroZ.abs() < gyroDeadZone) ? 0.0 : _lastGyroZ;

    // Integrate angular velocity to get angular position
    gyroAngX += gx * gyroSensitivity * dt;
    gyroAngY += gy * gyroSensitivity * dt;
    gyroAngZ += gz * gyroSensitivity * dt;

    // --- FIX: Skip damping for Z (Yaw) axis ---
    // Apply damping only to Pitch (X) and Roll (Y) to prevent drift but preserve Yaw (Z)
    gyroAngX *= gyroDamping;
    gyroAngY *= gyroDamping;
  }

  // Reset gyro-integrated angles
  void _resetGyro() {
    setState(() {
      gyroAngX = 0.0;
      gyroAngY = 0.0;
      gyroAngZ = 0.0;
    });
  }

  void _startSensors() {
    // SensorInterval.gameInterval is typically 20ms (50Hz)
    _accSub =
        accelerometerEventStream(
          samplingPeriod: SensorInterval.gameInterval,
        ).listen((e) {
          _lastAccX = e.x;
          _lastAccY = e.y;
          _lastAccZ = e.z;
        });

    _gyroSub = gyroscopeEventStream(samplingPeriod: SensorInterval.gameInterval)
        .listen((g) {
          _lastGyroX = g.x;
          _lastGyroY = g.y;
          _lastGyroZ = g.z;
        });
  }

  void _tick(Duration elapsed) {
    // Calculate delta time (dt) for physics stability
    final now = DateTime.now().millisecondsSinceEpoch.toDouble();
    final dt = ((now - _prevTime) / 1000.0).clamp(0.001, 0.05);
    _prevTime = now;

    if (!isGyroMode) {
      _updateBallFromAccel(dt);
    } else {
      _integrateGyro(dt);
    }

    // Call setState to redraw the ball/image position
    if (mounted) setState(() {});
  }

  void _updateBallFromAccel(double dt) {
    // 1. Read raw accel (tilt)
    double accelX = -_lastAccX; // tilt left/right
    double accelY = -_lastAccY; // tilt forward/back

    // 2. Dead zone: ignore tiny noise
    if (accelX.abs() < accelDeadZone) accelX = 0.0;
    if (accelY.abs() < accelDeadZone) accelY = 0.0;

    // 3. AXIS LOCK: keep only the dominant axis
    // If you tilt more in X, ignore Y. If more in Y, ignore X.
    if (accelX.abs() > accelY.abs()) {
      accelY = 0.0; // move purely left/right
    } else {
      accelX = 0.0; // move purely up/down
    }

    // 4. Velocity from accel
    ballVx += accelX * accelSensitivity * dt;
    ballVy += accelY * accelSensitivity * dt;

    // 5. Friction
    ballVx *= accelFriction;
    ballVy *= accelFriction;

    // 6. Kill tiny velocities so it fully stops
    if (ballVx.abs() < 0.001) ballVx = 0.0;
    if (ballVy.abs() < 0.001) ballVy = 0.0;

    // 7. Move (scaled)
    ballX += ballVx * dt * accelMoveScale;
    ballY += ballVy * dt * accelMoveScale;

    // 8. Clamp & bounce
    if (_containerKey.currentContext != null) {
      final RenderBox box =
          _containerKey.currentContext!.findRenderObject() as RenderBox;
      final Size size = box.size;
      final maxX = size.width - ballSize;
      final maxY = size.height - ballSize;

      if (ballX < 0) {
        ballX = 0;
        ballVx *= -0.4;
      } else if (ballX > maxX) {
        ballX = maxX;
        ballVx *= -0.4;
      }

      if (ballY < 0) {
        ballY = 0;
        ballVy *= -0.4;
      } else if (ballY > maxY) {
        ballY = maxY;
        ballVy *= -0.4;
      }
    }
  }
}
