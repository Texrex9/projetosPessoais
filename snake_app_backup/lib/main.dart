import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/scheduler.dart';
import 'game_engine.dart';
import 'sound_manager.dart';

void main() => runApp(const SnakeApp());

class SnakeApp extends StatelessWidget {
  const SnakeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Jogo da Cobrinha',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: false),
      home: const GameScreen(),
    );
  }
}

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with TickerProviderStateMixin {
  late final SoundManager _sound;
  late final GameState _game;
  late final Ticker _ticker;
  Duration _lastTime = Duration.zero;
  final FocusNode _focusNode = FocusNode();
  int _lastLevel = 1;

  @override
  void initState() {
    super.initState();
    _sound = SoundManager();
    _game = GameState(_sound);
    _ticker = createTicker(_onTick)..start();
    _focusNode.requestFocus();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _focusNode.dispose();
    _sound.dispose();
    super.dispose();
  }

  void _onTick(Duration elapsed) {
    final dt = elapsed - _lastTime;
    _lastTime = elapsed;
    _game.update(dt.inMicroseconds / 1000);

    if (_game.level != _lastLevel) {
      _lastLevel = _game.level;
    }

    if (_game.needsRepaint) setState(() {});
  }

  void _handleDirection(String dir) {
    _game.setDirection(dir);
  }

  void _togglePause() {
    if (_game.gameOver) return;
    _game.togglePause();
    setState(() {});
    if (_game.paused) _sound.stopMusic();
    else if (_sound.enabled) _sound.startMusic(_game.level);
  }

  void _restart() {
    _sound.stopMusic();
    _game.init();
    if (_sound.enabled) _sound.startMusic(_game.level);
    setState(() {});
  }

  void _toggleSound() {
    _sound.toggle();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0a0a1a),
      body: SafeArea(
        child: Center(
          child: KeyboardListener(
            focusNode: _focusNode,
            onKeyEvent: (event) {
              if (event is KeyDownEvent) {
                final dir = switch (event.logicalKey) {
                  LogicalKeyboardKey.arrowUp || LogicalKeyboardKey.keyW => 'up',
                  LogicalKeyboardKey.arrowDown || LogicalKeyboardKey.keyS => 'down',
                  LogicalKeyboardKey.arrowLeft || LogicalKeyboardKey.keyA => 'left',
                  LogicalKeyboardKey.arrowRight || LogicalKeyboardKey.keyD => 'right',
                  LogicalKeyboardKey.space || LogicalKeyboardKey.keyP => 'pause',
                  _ => null,
                };
                if (dir == 'pause') _togglePause();
                else if (dir != null) _handleDirection(dir);
              }
            },
            child: GestureDetector(
              onTap: () => _focusNode.requestFocus(),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildHeader(),
                  const SizedBox(height: 10),
                  _buildSpeedBar(),
                  const SizedBox(height: 10),
                  _buildGameCanvas(),
                  const SizedBox(height: 10),
                  _buildControls(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          _buildStat('Pontos', _game.score.toString()),
          const Spacer(),
          _SoundButton(sound: _sound, onToggle: _toggleSound),
          const SizedBox(width: 12),
          _buildStat('Recorde', _game.highscore.toString()),
        ],
      ),
    );
  }

  Widget _buildStat(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Color(0x80ffffff),
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            color: Color(0xFF00ff88),
            fontSize: 18,
            fontWeight: FontWeight.w700,
            fontFamily: 'monospace',
          ),
        ),
      ],
    );
  }

  Widget _buildSpeedBar() {
    final level = _game.level;
    final pct = _clamp(10.0 + (level - 1) * 10, 10, 100);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          Text(
            'Nível'.toUpperCase(),
            style: const TextStyle(
              color: Color(0x66ffffff),
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: LinearProgressIndicator(
                value: pct / 100,
                backgroundColor: const Color(0x14ffffff),
                valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF00ff88)),
                minHeight: 3,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '$level',
            style: const TextStyle(
              color: Color(0x99ffffff),
              fontSize: 13,
              fontFamily: 'monospace',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGameCanvas() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = _clamp(constraints.maxWidth, 200, 500);
        return GestureDetector(
          onTap: () => _focusNode.requestFocus(),
          onPanStart: (details) => _swipeStart = details.localPosition,
          onPanEnd: (details) => _handleSwipe(details),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF00ff88).withAlpha(20),
                      blurRadius: 30,
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: CustomPaint(
                    size: Size(size, size),
                    painter: GamePainter(_game),
                  ),
                ),
              ),
              if (_game.gameOver) _buildOverlay(size),
              if (_game.paused && !_game.gameOver) _buildPauseOverlay(),
            ],
          ),
        );
      },
    );
  }

  Offset? _swipeStart;

  void _handleSwipe(DragEndDetails details) {
    if (_swipeStart == null) return;
    final dx = details.localPosition.dx - _swipeStart!.dx;
    final dy = details.localPosition.dy - _swipeStart!.dy;
    _swipeStart = null;

    if (dx.abs() < 10 && dy.abs() < 10) {
      _togglePause();
      return;
    }
    if (dx.abs() > dy.abs()) {
      _handleDirection(dx > 0 ? 'right' : 'left');
    } else {
      _handleDirection(dy > 0 ? 'down' : 'up');
    }
  }

  Widget _buildOverlay(double size) {
    final isRecord = _game.score > 0 && _game.score >= _game.highscore;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: Colors.black.withAlpha(180),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              isRecord ? '★ NOVO RECORDE ★' : 'Game Over',
              style: TextStyle(
                color: isRecord ? const Color(0xFFffd700) : const Color(0xFFff4757),
                fontSize: isRecord ? 20 : 28,
                fontWeight: FontWeight.w900,
                letterSpacing: 3,
                shadows: [
                  Shadow(
                    color: (isRecord ? const Color(0xFFffd700) : const Color(0xFFff4757)).withAlpha(80),
                    blurRadius: 30,
                  ),
                ],
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Pontuação: ${_game.score}',
              style: const TextStyle(color: Color(0x99ffffff), fontSize: 14),
            ),
            const SizedBox(height: 16),
            _NeonButton(
              label: 'Jogar Novamente',
              onTap: _restart,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPauseOverlay() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: Colors.black.withAlpha(128),
      ),
      child: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'PAUSADO',
              style: TextStyle(
                color: Color(0xB3ffffff),
                fontSize: 22,
                fontWeight: FontWeight.w700,
                letterSpacing: 6,
              ),
            ),
            SizedBox(height: 4),
            Text(
              'Toque para continuar',
              style: TextStyle(color: Color(0x66ffffff), fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildControls() {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth > 600) return const SizedBox.shrink();
        return SizedBox(
          width: _clamp(constraints.maxWidth * 0.65, 160, 260),
          child: AspectRatio(
            aspectRatio: 3 / 2,
            child: GridView.count(
              crossAxisCount: 3,
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 1,
              children: [
                const SizedBox.shrink(),
                _DirButton(dir: 'up', onTap: () => _handleDirection('up')),
                const SizedBox.shrink(),
                _DirButton(dir: 'left', onTap: () => _handleDirection('left')),
                _DirButton(dir: 'down', onTap: () => _handleDirection('down')),
                _DirButton(dir: 'right', onTap: () => _handleDirection('right')),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ── Widgets ──

class _DirButton extends StatelessWidget {
  final String dir;
  final VoidCallback onTap;

  const _DirButton({required this.dir, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final icon = switch (dir) {
      'up' => Icons.keyboard_arrow_up,
      'down' => Icons.keyboard_arrow_down,
      'left' => Icons.keyboard_arrow_left,
      'right' => Icons.keyboard_arrow_right,
      _ => Icons.circle,
    };
    return Material(
      color: const Color(0x990f3460),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Center(
          child: Icon(icon, color: const Color(0x99ffffff), size: 32),
        ),
      ),
    );
  }
}

class _NeonButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _NeonButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF00ff88),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 14),
          child: Text(
            label,
            style: const TextStyle(
              color: Color(0xFF0a0a1a),
              fontWeight: FontWeight.w700,
              fontSize: 15,
            ),
          ),
        ),
      ),
    );
  }
}

class _SoundButton extends StatelessWidget {
  final SoundManager sound;
  final VoidCallback onToggle;

  const _SoundButton({required this.sound, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onToggle,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: sound.enabled
                  ? const Color(0x1Affffff)
                  : const Color(0x33ff4757),
            ),
          ),
          child: Text(
            sound.enabled ? '🔊' : '🔇',
            style: const TextStyle(fontSize: 16),
          ),
        ),
      ),
    );
  }
}

double _clamp(double v, double lo, double hi) => v < lo ? lo : (v > hi ? hi : v);
