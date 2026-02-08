import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../models/user.dart';
import '../models/penalty.dart';
import 'result_screen.dart';
import '../services/roulette_service.dart';

class RouletteScreen extends StatefulWidget {
  final User user;
  final List<Penalty> penalties;

  const RouletteScreen({
    super.key,
    required this.user,
    required this.penalties,
  });

  @override
  _RouletteScreenState createState() => _RouletteScreenState();
}

class _RouletteScreenState extends State<RouletteScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController controller;
  late Penalty _winner;
  bool _showFinal = false;

  final int columns = 28;
  final int minStreamLength = 8;
  final int maxStreamLength = 22;

  late List<List<int>> matrixStreams;
  late List<double> streamOffsets;
  Random rand = Random();

  @override
  void initState() {
    super.initState();

    _winner = RouletteService().spin(widget.user, widget.penalties);

    generateMatrix();

    controller =
        AnimationController(
            vsync: this,
            duration: const Duration(milliseconds: 60),
          )
          ..addListener(() {
            updateStreams();
          })
          ..repeat();

    Future.delayed(const Duration(seconds: 5), () {
      if (!mounted) return;
      setState(() {
        _showFinal = true;
      });
      Future.delayed(const Duration(milliseconds: 800), () {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => ResultScreen(user: widget.user, penalty: _winner),
          ),
        );
      });
    });
  }

  void generateMatrix() {
    matrixStreams = List.generate(columns, (_) {
      int length =
          rand.nextInt(maxStreamLength - minStreamLength) + minStreamLength;
      return List.generate(length, (_) => rand.nextInt(10));
    });

    streamOffsets = List.generate(columns, (_) => rand.nextDouble() * 200);
  }

  void updateStreams() {
    for (int i = 0; i < columns; i++) {
      streamOffsets[i] += rand.nextDouble() * 4 + 3;
      if (streamOffsets[i] > MediaQuery.of(context).size.height) {
        streamOffsets[i] = -rand.nextDouble() * 400;
      }
    }
    setState(() {});
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          CustomPaint(
            size: Size.infinite,
            painter: MatrixPainter(matrixStreams, streamOffsets),
          ),

          if (!_showFinal)
            const Center(
              child: Text(
                '',
                style: TextStyle(color: Colors.greenAccent, fontSize: 26),
              ),
            ),
        ],
      ),
    );
  }
}

class MatrixPainter extends CustomPainter {
  final List<List<int>> streams;
  final List<double> offsets;

  MatrixPainter(this.streams, this.offsets);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    final columnWidth = size.width / streams.length;

    for (int i = 0; i < streams.length; i++) {
      double x = i * columnWidth + columnWidth / 3;
      double y = offsets[i];

      for (int n = 0; n < streams[i].length; n++) {
        TextPainter(
            text: TextSpan(
              text: streams[i][n].toString(),
              style: TextStyle(
                fontSize: 18,
                color: Colors.greenAccent.withOpacity(max(0, 1 - n * 0.08)),
                fontWeight: FontWeight.w600,
              ),
            ),
            textDirection: TextDirection.ltr,
          )
          ..layout()
          ..paint(canvas, Offset(x, y + n * 21));
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
