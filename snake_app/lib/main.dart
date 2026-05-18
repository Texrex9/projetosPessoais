import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/scheduler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'game_engine.dart';
import 'sound_manager.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarDividerColor: Colors.transparent,
  ));
  runApp(const SnakeApp());
}

class SnakeApp extends StatelessWidget {
  const SnakeApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Cobrinha',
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
  Offset? _swipeStart;
  List<ScoreEntry> _scores = [];

  // Ranking state
  bool _showRanking = false;
  bool _showInitialsEntry = false;
  final List<TextEditingController> _initialControllers = [
    TextEditingController(), TextEditingController(), TextEditingController(),
  ];
  final List<FocusNode> _initialFocus = [
    FocusNode(), FocusNode(), FocusNode(),
  ];
  @override
  void initState() {
    super.initState();
    _sound = SoundManager();
    _game = GameState(_sound);
    _ticker = createTicker(_onTick)..start();
    _focusNode.requestFocus();
    _loadScores();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _focusNode.dispose();
    for (final c in _initialControllers) c.dispose();
    for (final f in _initialFocus) f.dispose();
    _sound.dispose();
    super.dispose();
  }

  // ── Ranking persistence ──

  Future<void> _loadScores() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('snakeRanking');
    if (raw != null) {
      final list = jsonDecode(raw) as List;
      _scores = list.map((e) => ScoreEntry.fromJson(e as Map<String, dynamic>)).toList();
      _scores.sort((a, b) => b.score.compareTo(a.score));
      if (mounted) setState(() {});
    }
  }

  Future<void> _saveScores() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = jsonEncode(_scores.map((e) => e.toJson()).toList());
    await prefs.setString('snakeRanking', raw);
  }

  int? get _rankPosition {
    if (_game.score == 0) return null;
    if (_scores.length < 10) return _scores.length;
    if (_game.score > _scores.last.score) return _scores.length;
    for (int i = 0; i < _scores.length; i++) {
      if (_game.score > _scores[i].score) return i;
    }
    return null;
  }

  void _startInitialsEntry() {
    for (final c in _initialControllers) c.clear();
    _showInitialsEntry = true;
    _showRanking = false;
    setState(() {});
    Future.microtask(() => _initialFocus[0].requestFocus());
  }

  void _onInitialCharChanged(int index, String value) {
    if (value.length > 1) value = value.substring(value.length - 1).toUpperCase();
    _initialControllers[index].text = value.toUpperCase();
    _initialControllers[index].selection = TextSelection.collapsed(offset: 1);
    if (value.isNotEmpty && index < 2) {
      _initialFocus[index + 1].requestFocus();
    }
  }

  void _confirmInitials() {
    final name = _initialControllers.map((c) => c.text).join();
    if (name.isEmpty) return;
    final entry = ScoreEntry(name, _game.score, DateTime.now());
    _scores.add(entry);
    _scores.sort((a, b) => b.score.compareTo(a.score));
    if (_scores.length > 10) _scores = _scores.sublist(0, 10);
    _saveScores();
    _showInitialsEntry = false;
    _showRanking = true;
    setState(() {});
  }

  // ── Game lifecycle ──

  void _onTick(Duration elapsed) {
    final dt = elapsed - _lastTime;
    _lastTime = elapsed;
    _game.update(dt.inMicroseconds / 1000);
    if (_game.needsRepaint) setState(() {});
  }

  void _handleDirection(String dir) => _game.setDirection(dir);

  void _togglePause() {
    if (_game.gameOver) return;
    _game.togglePause();
    setState(() {});
    if (_game.paused) _sound.stopMusic();
    else if (_sound.enabled) _sound.startMusic(_game.level);
  }

  void _restart() {
    _sound.stopMusic();
    _showRanking = false;
    _showInitialsEntry = false;
    _game.init();
    if (_sound.enabled) _sound.startMusic(_game.level);
    setState(() {});
  }

  void _toggleSound() {
    _sound.toggle();
    setState(() {});
  }

  void _handleSwipe(DragEndDetails details) {
    if (_showRanking || _showInitialsEntry) return;
    if (_swipeStart == null) return;
    final dx = details.localPosition.dx - _swipeStart!.dx;
    final dy = details.localPosition.dy - _swipeStart!.dy;
    _swipeStart = null;
    if (dx.abs() < 10 && dy.abs() < 10) { _togglePause(); return; }
    if (dx.abs() > dy.abs()) _handleDirection(dx > 0 ? 'right' : 'left');
    else _handleDirection(dy > 0 ? 'down' : 'up');
  }

  // ── Build ──

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top;

    return MediaQuery.removePadding(
      context: context,
      removeTop: true,
      removeBottom: true,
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
          onPanStart: (details) => _swipeStart = details.localPosition,
          onPanEnd: _handleSwipe,
          child: Stack(
            children: [
              // Game canvas fills EVERYTHING
              Positioned.fill(
                child: CustomPaint(painter: GamePainter(_game, offsetY: topPad + 60)),
              ),

              // HUD (inset from notch)
              Positioned(top: topPad + 4, left: 8, right: 8, child: _buildHUD()),
              Positioned(top: topPad + 44, left: 16, right: 16, child: _buildLevelBar()),

              // Overlays
              if (_game.gameOver && !_showRanking && !_showInitialsEntry)
                Positioned.fill(child: _buildGameOverOverlay()),

              if (_game.paused && !_game.gameOver)
                Positioned.fill(child: _buildPauseOverlay()),

              if (_showInitialsEntry)
                Positioned.fill(child: _buildInitialsOverlay()),

              if (_showRanking)
                Positioned.fill(child: _buildRankingOverlay()),
            ],
          ),
        ),
      ),
    );
  }

  // ── HUD widgets ──

  Widget _buildHUD() {
    return Row(children: [
      _StatBadge(label: 'Pontos', value: _game.score.toString()),
      const Spacer(),
      _SoundButton(sound: _sound, onToggle: _toggleSound),
      const SizedBox(width: 12),
      _StatBadge(label: 'Recorde', value: _game.highscore.toString()),
    ]);
  }

  Widget _buildLevelBar() {
    final level = _game.level;
    return Row(children: [
      Text('NÍVEL', style: TextStyle(color: Colors.white.withAlpha(100), fontSize: 10, fontWeight: FontWeight.w600, letterSpacing: 1)),
      const SizedBox(width: 8),
      Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(2),
        child: LinearProgressIndicator(
          value: _clamp(10 + (level - 1) * 10, 10, 100) / 100,
          backgroundColor: Colors.white.withAlpha(10),
          valueColor: const AlwaysStoppedAnimation(Color(0xFF00ff88)),
          minHeight: 3,
        ),
      )),
      const SizedBox(width: 8),
      Text('$level', style: TextStyle(color: Colors.white.withAlpha(150), fontSize: 12, fontFamily: 'monospace')),
    ]);
  }

  // ── Game Over overlay ──

  Widget _buildGameOverOverlay() {
    final isRecord = _game.score > 0 && _game.score >= _game.highscore;
    final rank = _rankPosition;

    return Container(
      color: Colors.black.withAlpha(180),
      child: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(
            isRecord ? '★ NOVO RECORDE ★' : 'Game Over',
            style: TextStyle(
              color: isRecord ? const Color(0xFFffd700) : const Color(0xFFff4757),
              fontSize: isRecord ? 22 : 30, fontWeight: FontWeight.w900, letterSpacing: 3,
              shadows: [Shadow(color: (isRecord ? const Color(0xFFffd700) : const Color(0xFFff4757)).withAlpha(80), blurRadius: 30)],
            ), textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text('Pontuação: ${_game.score}', style: const TextStyle(color: Color(0x99ffffff), fontSize: 14)),
          const SizedBox(height: 20),
          if (rank != null)
            _NeonButton(label: 'Salvar Recorde', onTap: _startInitialsEntry, small: true),
          const SizedBox(height: 10),
          _NeonButton(label: 'Jogar Novamente', onTap: _restart),
        ]),
      ),
    );
  }

  Widget _buildPauseOverlay() {
    return Container(
      color: Colors.black.withAlpha(140),
      child: const Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('PAUSADO', style: TextStyle(color: Color(0xB3ffffff), fontSize: 24, fontWeight: FontWeight.w700, letterSpacing: 6)),
        SizedBox(height: 4),
        Text('Toque para continuar', style: TextStyle(color: Color(0x66ffffff), fontSize: 13)),
      ])),
    );
  }

  // ── Initials entry overlay ──

  Widget _buildInitialsOverlay() {
    return Container(
      color: Colors.black.withAlpha(200),
      child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('NOVO RECORDE!', style: TextStyle(color: Color(0xFFffd700), fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: 2)),
        const SizedBox(height: 6),
        Text('Pontuação: ${_game.score}', style: const TextStyle(color: Color(0x99ffffff), fontSize: 14)),
        const SizedBox(height: 24),
        const Text('Digite suas iniciais:', style: TextStyle(color: Color(0x99ffffff), fontSize: 13)),
        const SizedBox(height: 12),
        Row(mainAxisSize: MainAxisSize.min, children: List.generate(3, (i) {
          return Container(
            width: 52, height: 58, margin: const EdgeInsets.symmetric(horizontal: 5),
            decoration: BoxDecoration(
              color: Colors.white.withAlpha(20),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFF00ff88).withAlpha(100), width: 2),
            ),
            child: TextField(
              controller: _initialControllers[i],
              focusNode: _initialFocus[i],
              textAlign: TextAlign.center,
              maxLength: 1,
              style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold, fontFamily: 'monospace'),
              decoration: const InputDecoration(counterText: '', border: InputBorder.none),
              onChanged: (v) => _onInitialCharChanged(i, v),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9]')),
                UpperCaseTextFormatter(),
              ],
            ),
          );
        })),
        const SizedBox(height: 24),
        _NeonButton(label: 'Confirmar', onTap: _confirmInitials),
      ])),
    );
  }

  // ── Ranking overlay ──

  Widget _buildRankingOverlay() {
    return Container(
      color: Colors.black.withAlpha(200),
      child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('🏆 RANKING', style: TextStyle(color: Color(0xFF00ff88), fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: 3)),
        const SizedBox(height: 16),
        Container(
          constraints: const BoxConstraints(maxHeight: 320),
          child: SingleChildScrollView(
            child: Column(children: List.generate(_scores.length, (i) {
              final e = _scores[i];
              final isCurrent = e.score == _game.score && e.name == _initialControllers.map((c) => c.text).join();
              return Container(
                margin: const EdgeInsets.symmetric(vertical: 2, horizontal: 20),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: isCurrent ? const Color(0xFF00ff88).withAlpha(30) : Colors.white.withAlpha(5),
                  borderRadius: BorderRadius.circular(8),
                  border: isCurrent ? Border.all(color: const Color(0xFF00ff88).withAlpha(80)) : null,
                ),
                child: Row(children: [
                  SizedBox(
                    width: 28,
                    child: Text('${i + 1}.', style: TextStyle(
                      color: i < 3 ? const Color(0xFFffd700) : const Color(0x99ffffff),
                      fontWeight: FontWeight.bold, fontSize: 14, fontFamily: 'monospace',
                    )),
                  ),
                  Text(e.name, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600, fontFamily: 'monospace', letterSpacing: 3)),
                  const Spacer(),
                  Text('${e.score}', style: const TextStyle(color: Color(0xFF00ff88), fontSize: 16, fontWeight: FontWeight.w700, fontFamily: 'monospace')),
                ]),
              );
            }),
          ),
        ),
      ),
        const SizedBox(height: 20),
        _NeonButton(label: 'Jogar Novamente', onTap: _restart),
      ])),
    );
  }
}

// ── Widgets ──

class _StatBadge extends StatelessWidget {
  final String label, value;
  const _StatBadge({required this.label, required this.value});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: Colors.black.withAlpha(120), borderRadius: BorderRadius.circular(8)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(color: Color(0x80ffffff), fontSize: 9, fontWeight: FontWeight.w600, letterSpacing: 1)),
        Text(value, style: const TextStyle(color: Color(0xFF00ff88), fontSize: 16, fontWeight: FontWeight.w700, fontFamily: 'monospace')),
      ]),
    );
  }
}

class _NeonButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final bool small;
  const _NeonButton({required this.label, required this.onTap, this.small = false});
  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF00ff88),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: small ? 28 : 40, vertical: small ? 10 : 14),
          child: Text(label, style: const TextStyle(color: Color(0xFF0a0a1a), fontWeight: FontWeight.w700, fontSize: 15)),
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
      color: Colors.black.withAlpha(120), borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8), onTap: onToggle,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Text(sound.enabled ? '🔊' : '🔇', style: const TextStyle(fontSize: 16)),
        ),
      ),
    );
  }
}

class UpperCaseTextFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue old, TextEditingValue news) {
    return TextEditingValue(text: news.text.toUpperCase(), selection: news.selection);
  }
}

double _clamp(double v, double lo, double hi) => v < lo ? lo : (v > hi ? hi : v);
