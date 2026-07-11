import 'dart:math';

import 'package:flutter/material.dart';

/// Vòng quay tái sử dụng: nhận danh sách [options], quay ngẫu nhiên và gọi
/// [onResult] với chỉ số ô trúng. Tự vẽ bằng [CustomPainter] nên không cần thư
/// viện ngoài. Dùng cho cả "hôm nay ăn gì" và "ai trả tiền".
class SpinWheel extends StatefulWidget {
  const SpinWheel({
    super.key,
    required this.options,
    required this.onResult,
    this.size = 320,
  });

  final List<String> options;
  final void Function(int index) onResult;
  final double size;

  @override
  State<SpinWheel> createState() => _SpinWheelState();
}

class _SpinWheelState extends State<SpinWheel>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  Animation<double> _anim = const AlwaysStoppedAnimation(0);

  /// Góc quay hiện tại (radian) sau lần quay gần nhất.
  double _angle = 0;
  bool _spinning = false;

  final _random = Random();

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4200),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _spin() {
    final options = widget.options;
    if (_spinning || options.length < 2) return;

    final n = options.length;
    final sweep = 2 * pi / n;
    final target = _random.nextInt(n);

    // Góc để tâm ô [target] dừng đúng dưới kim (kim ở đỉnh = -π/2).
    final desired = (3 * pi / 2) - (target * sweep + sweep / 2);
    // Quay thêm ít nhất 5 vòng cho đẹp, đảm bảo end > góc hiện tại.
    const minTurns = 5 * 2 * pi;
    final k = ((_angle + minTurns - desired) / (2 * pi)).ceil();
    final end = desired + k * 2 * pi;

    _anim = Tween<double>(begin: _angle, end: end).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic),
    );

    setState(() => _spinning = true);

    _ctrl.forward(from: 0).whenComplete(() {
      setState(() {
        _angle = end % (2 * pi);
        _spinning = false;
      });
      widget.onResult(target);
    });
  }

  @override
  Widget build(BuildContext context) {
    final canSpin = !_spinning && widget.options.length >= 2;
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          AnimatedBuilder(
            animation: _anim,
            builder: (_, _) => CustomPaint(
              size: Size.square(widget.size),
              painter: _WheelPainter(
                options: widget.options,
                rotation: _spinning ? _anim.value : _angle,
              ),
            ),
          ),
          // Nút QUAY ở giữa
          GestureDetector(
            onTap: canSpin ? _spin : null,
            child: Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary,
                shape: BoxShape.circle,
                boxShadow: const [
                  BoxShadow(blurRadius: 8, color: Colors.black26),
                ],
              ),
              child: Center(
                child: Text(
                  _spinning ? '...' : 'QUAY',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
          ),
          // Kim chỉ ở đỉnh
          const Align(
            alignment: Alignment.topCenter,
            child: Icon(Icons.arrow_drop_down, size: 56),
          ),
        ],
      ),
    );
  }
}

/// Vẽ vòng quay gồm N ô màu + nhãn, xoay theo [rotation] (radian).
class _WheelPainter extends CustomPainter {
  _WheelPainter({required this.options, required this.rotation});

  final List<String> options;
  final double rotation;

  @override
  void paint(Canvas canvas, Size size) {
    final n = options.length;
    if (n == 0) return;

    final radius = size.width / 2;
    final center = Offset(radius, radius);
    final sweep = 2 * pi / n;

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(rotation);

    final rect = Rect.fromCircle(center: Offset.zero, radius: radius);
    for (var i = 0; i < n; i++) {
      // Mỗi ô một màu khác nhau, trải đều theo bánh xe màu.
      final color = HSLColor.fromAHSL(1, (i * 360 / n) % 360, 0.62, 0.52).toColor();
      canvas.drawArc(
        rect,
        i * sweep,
        sweep,
        true,
        Paint()..color = color,
      );

      // Nhãn: xoay tới giữa ô rồi vẽ dọc theo bán kính.
      canvas.save();
      canvas.rotate(i * sweep + sweep / 2);
      final tp = TextPainter(
        text: TextSpan(
          text: options[i],
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
        ellipsis: '…',
      )..layout(maxWidth: radius - 36);
      tp.paint(canvas, Offset(radius - tp.width - 14, -tp.height / 2));
      canvas.restore();
    }
    canvas.restore();

    // Viền ngoài
    canvas.drawCircle(
      center,
      radius - 1,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(covariant _WheelPainter old) =>
      old.rotation != rotation || old.options != options;
}
