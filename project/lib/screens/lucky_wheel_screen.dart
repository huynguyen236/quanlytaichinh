import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/transaction.dart';
import '../providers/app_providers.dart';
import '../widgets/add_transaction_sheet.dart';

/// 🎡 Vòng quay may mắn — chọn ngẫu nhiên món ăn hôm nay.
///
/// Tự vẽ bằng [CustomPainter] nên không cần thêm thư viện ngoài.
/// Danh sách món lấy từ [foodOptionsProvider] (chỉnh được ngay trên màn hình).
class LuckyWheelScreen extends ConsumerStatefulWidget {
  const LuckyWheelScreen({super.key});

  @override
  ConsumerState<LuckyWheelScreen> createState() => _LuckyWheelScreenState();
}

class _LuckyWheelScreenState extends ConsumerState<LuckyWheelScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  Animation<double> _anim = const AlwaysStoppedAnimation(0);

  /// Góc quay hiện tại (radian) sau khi kết thúc lần quay gần nhất.
  double _angle = 0;
  bool _spinning = false;
  int? _resultIndex;

  final _newFood = TextEditingController();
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
    _newFood.dispose();
    super.dispose();
  }

  void _spin() {
    final options = ref.read(foodOptionsProvider);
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

    setState(() {
      _spinning = true;
      _resultIndex = null;
    });

    _ctrl.forward(from: 0).whenComplete(() {
      setState(() {
        _angle = end % (2 * pi);
        _spinning = false;
        _resultIndex = target;
      });
      _showResult(options[target]);
    });
  }

  void _showResult(String food) {
    final hasGroup = ref.read(groupRepositoryProvider).hasGroup;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hôm nay ăn 🍜'),
        content: Text(
          food,
          textAlign: TextAlign.center,
          style: Theme.of(dialogContext).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        actionsAlignment: MainAxisAlignment.spaceBetween,
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Quay lại'),
          ),
          if (hasGroup)
            FilledButton.icon(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                // Mở sẵn form Chi — danh mục đầu tiên là "Ăn uống".
                showAddTransactionSheet(context, initialType: TxType.expense);
              },
              icon: const Icon(Icons.savings),
              label: const Text('Ghi vào quỹ'),
            ),
        ],
      ),
    );
  }

  void _addFood() {
    final text = _newFood.text.trim();
    if (text.isEmpty) return;
    final current = ref.read(foodOptionsProvider);
    if (current.contains(text)) {
      _newFood.clear();
      return;
    }
    ref.read(foodOptionsProvider.notifier).state = [...current, text];
    _newFood.clear();
  }

  void _removeFood(String food) {
    if (_spinning) return;
    final current = ref.read(foodOptionsProvider);
    ref.read(foodOptionsProvider.notifier).state =
        current.where((f) => f != food).toList();
    setState(() => _resultIndex = null);
  }

  @override
  Widget build(BuildContext context) {
    final options = ref.watch(foodOptionsProvider);
    final canSpin = !_spinning && options.length >= 2;

    return Scaffold(
      appBar: AppBar(title: const Text('Hôm nay ăn gì? 🎡')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: SizedBox(
              width: 320,
              height: 320,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Vòng quay
                  AnimatedBuilder(
                    animation: _anim,
                    builder: (_, _) => CustomPaint(
                      size: const Size.square(320),
                      painter: _WheelPainter(
                        options: options,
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
            ),
          ),
          const SizedBox(height: 16),
          if (options.length < 2)
            Center(
              child: Text(
                'Thêm ít nhất 2 món để quay',
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            )
          else if (_resultIndex != null)
            Center(
              child: Text(
                'Kết quả: ${options[_resultIndex!]}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          const Divider(height: 32),
          Text('Danh sách món (${options.length})',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final food in options)
                Chip(
                  label: Text(food),
                  onDeleted: () => _removeFood(food),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _newFood,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _addFood(),
                  decoration: const InputDecoration(
                    labelText: 'Thêm món mới',
                    hintText: 'VD: Lẩu Thái',
                    prefixIcon: Icon(Icons.restaurant),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                onPressed: _addFood,
                icon: const Icon(Icons.add),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Vẽ vòng quay gồm N ô màu + nhãn món, xoay theo [rotation] (radian).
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

      // Nhãn món: xoay tới giữa ô rồi vẽ dọc theo bán kính.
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
