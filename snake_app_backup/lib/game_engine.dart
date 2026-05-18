import 'dart:math';
import 'package:flutter/material.dart';
import 'sound_manager.dart';

// ── Helpers ──

Color _lerpColor(Color a, Color b, double t) =>
    Color.lerp(a, b, t.clamp(0, 1))!;

double _clamp(double v, double lo, double hi) => v < lo ? lo : (v > hi ? hi : v);

// ── Powerup types ──

class PowerupInfo {
  final Color color;
  final Color glowColor;
  final String icon;
  final String label;
  final int dur; // ms, 0 = instant

  const PowerupInfo(this.color, this.glowColor, this.icon, this.label, this.dur);
}

const powerupTypes = {
  'shrink':      PowerupInfo(Color(0xFFa855f7), Color(0x66a855f7), '⬇',  'Encolher',   0),
  'earthquake':  PowerupInfo(Color(0xFFf97316), Color(0x66f97316), '🌊', 'Terremoto',  3000),
  'slow':        PowerupInfo(Color(0xFF06b6d4), Color(0x6606b6d4), '🐢', 'Lentidão',   4000),
  'doubleScore': PowerupInfo(Color(0xFFeab308), Color(0x66eab308), '✖2', 'Dobro',      5000),
};

// ── Data classes ──

class Point {
  final int x, y;
  const Point(this.x, this.y);
  Point operator +(Point o) => Point(x + o.x, y + o.y);
}

class Particle {
  double x, y, vx, vy, life, decay, size;
  Color color;
  Particle(this.x, this.y, this.vx, this.vy, this.life, this.decay, this.size, this.color);
}

class ScorePopup {
  double x, y, life;
  String text;
  Color color;
  ScorePopup(this.x, this.y, this.text, this.life, this.color);
}

class Powerup {
  Point pos;
  String type;
  Powerup(this.pos, this.type);
}

// ── Game State ──

class GameState {
  final SoundManager sound;

  static const int size = 20;
  static const double tile = 400.0 / size;

  List<Point> snake = [];
  Point food = const Point(5, 5);
  String direction = 'right';
  String nextDirection = 'right';
  int score = 0;
  int highscore = 0;
  bool gameOver = false;
  bool paused = false;

  double moveInterval = 150;
  double timeSinceMove = 0;
  final List<Particle> particles = [];
  final List<ScorePopup> popups = [];
  double foodAnim = 0;
  double shakeIntensity = 0;
  Powerup? powerup;
  double powerupSpawnTimer = 2500;
  final Map<String, double> activeEffects = {};
  bool needsRepaint = true;

  GameState(this.sound) {
    highscore = _loadHighscore();
    init();
  }

  int _loadHighscore() => 0;

  int get level => _clamp((score ~/ 5) + 1, 1, 10).toInt();

  void init() {
    final mid = (size / 2).floor();
    snake = [Point(mid, mid), Point(mid - 1, mid), Point(mid - 2, mid)];
    direction = 'right';
    nextDirection = 'right';
    score = 0;
    gameOver = false;
    paused = false;
    moveInterval = 150;
    timeSinceMove = 0;
    particles.clear();
    popups.clear();
    shakeIntensity = 0;
    powerup = null;
    powerupSpawnTimer = 2500;
    activeEffects.clear();
    _spawnFood();
    needsRepaint = true;
  }

  // ── Food ──

  void _spawnFood() {
    final occupied = snake.map((p) => '${p.x},${p.y}').toSet();
    if (powerup != null) occupied.add('${powerup!.pos.x},${powerup!.pos.y}');
    Point pos;
    do {
      pos = Point(_ri(size), _ri(size));
    } while (occupied.contains('${pos.x},${pos.y}'));
    food = pos;
  }

  // ── Powerup ──

  void _spawnPowerup() {
    final occupied = snake.map((p) => '${p.x},${p.y}').toSet();
    occupied.add('${food.x},${food.y}');
    final types = powerupTypes.keys.toList();
    Point pos;
    do {
      pos = Point(_ri(size), _ri(size));
    } while (occupied.contains('${pos.x},${pos.y}'));
    powerup = Powerup(pos, types[_ri(types.length)]);
  }

  void _applyPowerup() {
    final info = powerupTypes[powerup!.type]!;
    final px = powerup!.pos.x * GameState.tile + GameState.tile / 2;
    final py = powerup!.pos.y * GameState.tile + GameState.tile / 2;

    _spawnParticles(px, py, info.color, 22);
    _spawnScorePopup(px, py, info.label, info.color);
    sound.playPowerup();

    switch (powerup!.type) {
      case 'shrink':
        final remove = _clamp(3, 0, snake.length - 2).toInt();
        if (remove > 0) snake = snake.sublist(0, snake.length - remove);
        sound.playShrink();
        break;
      case 'earthquake':
        activeEffects['earthquake'] = info.dur.toDouble();
        shakeIntensity = max(shakeIntensity, 6);
        break;
      case 'slow':
        activeEffects['slow'] = info.dur.toDouble();
        break;
      case 'doubleScore':
        activeEffects['doubleScore'] = info.dur.toDouble();
        break;
    }

    powerup = null;
    powerupSpawnTimer = 0;
  }

  // ── Update ──

  void update(double dt) {
    if (gameOver || paused) {
      needsRepaint = false;
      return;
    }

    needsRepaint = true;

    final effectiveInterval = activeEffects.containsKey('slow') ? moveInterval * 1.55 : moveInterval;
    timeSinceMove += dt;
    if (timeSinceMove >= effectiveInterval) {
      _tick();
      timeSinceMove = 0;
    }

    foodAnim += dt * 0.003;

    // Particles
    for (int i = particles.length - 1; i >= 0; i--) {
      final p = particles[i];
      p.x += p.vx;
      p.y += p.vy;
      p.vy += 0.04;
      p.life -= p.decay;
      if (p.life <= 0) particles.removeAt(i);
    }

    // Popups
    for (int i = popups.length - 1; i >= 0; i--) {
      final p = popups[i];
      p.y += -1.5;
      p.life -= 0.025;
      if (p.life <= 0) popups.removeAt(i);
    }

    // Powerup spawn
    powerupSpawnTimer += dt;
    if (powerupSpawnTimer >= 5000 + _rd(4000) && powerup == null) {
      _spawnPowerup();
      powerupSpawnTimer = 0;
    }

    // Active effects
    for (final key in activeEffects.keys.toList()) {
      activeEffects[key] = activeEffects[key]! - dt;
      if (activeEffects[key]! <= 0) activeEffects.remove(key);
    }

    // Shake
    if (activeEffects.containsKey('earthquake')) {
      shakeIntensity = 4 + sin(foodAnim * 30) * 1.5;
    } else {
      shakeIntensity *= 0.9;
      if (shakeIntensity < 0.3) shakeIntensity = 0;
    }

    sound.setMusicLevel(level);
  }

  void _tick() {
    direction = nextDirection;

    final dirOffset = switch (direction) {
      'up' => const Point(0, -1),
      'down' => const Point(0, 1),
      'left' => const Point(-1, 0),
      'right' => const Point(1, 0),
      _ => const Point(0, 0),
    };

    final head = snake.first + dirOffset;

    if (head.x < 0 || head.x >= size || head.y < 0 || head.y >= size) {
      _endGame();
      return;
    }

    if (snake.any((p) => p.x == head.x && p.y == head.y)) {
      _endGame();
      return;
    }

    snake.insert(0, head);

    if (powerup != null && head.x == powerup!.pos.x && head.y == powerup!.pos.y) {
      _applyPowerup();
    }

    if (head.x == food.x && head.y == food.y) {
      final points = activeEffects.containsKey('doubleScore') ? 2 : 1;
      score += points;
      final sx = food.x * GameState.tile + GameState.tile / 2;
      final sy = food.y * GameState.tile;
      _spawnParticles(sx, sy, const Color(0xFFff4757), 14);
      _spawnScorePopup(sx, sy, activeEffects.containsKey('doubleScore') ? '+2' : '+1', const Color(0xFF00ff88));
      sound.playEat();
      if (score > highscore) highscore = score;
      _spawnFood();
    } else {
      snake.removeLast();
    }
  }

  void _endGame() {
    gameOver = true;
    shakeIntensity = 10;
    activeEffects.clear();
    powerup = null;
    sound.stopMusic();

    final isRecord = score > 0 && score >= highscore;
    if (score > highscore) {
      highscore = score;
    }
    if (isRecord) sound.playRecord();
    else sound.playGameOver();
  }

  // ── Input ──

  void setDirection(String dir) {
    const opp = {'up': 'down', 'down': 'up', 'left': 'right', 'right': 'left'};
    if (!gameOver && !paused && dir != opp[direction]) nextDirection = dir;
  }

  void togglePause() {
    if (gameOver) return;
    paused = !paused;
  }

  // ── Particles ──

  void _spawnParticles(double x, double y, Color color, int count) {
    for (int i = 0; i < count; i++) {
      final angle = _rd(2 * pi);
      final speed = 0.8 + _rd(2.5);
      particles.add(Particle(
        x, y,
        cos(angle) * speed, sin(angle) * speed,
        1.0, 0.012 + _rd(0.015),
        1.5 + _rd(2.5), color,
      ));
    }
  }

  void _spawnScorePopup(double x, double y, String text, Color color) {
    popups.add(ScorePopup(x, y, text, 1.0, color));
  }

  // ── Random helpers ──

  static final _rng = Random();
  static int _ri(int max) => _rng.nextInt(max);
  static double _rd(double max) => _rng.nextDouble() * max;
}

// ─── Game Painter ───

class GamePainter extends CustomPainter {
  final GameState g;

  GamePainter(this.g);

  static const Color grid1 = Color(0xFF0d0d24);
  static const Color grid2 = Color(0xFF111133);
  static const Color headColor = Color(0xFF00ff88);
  static const Color tailColor = Color(0xFF006633);
  static const Color foodColor = Color(0xFFff4757);

  static const headRgb = Color(0xFF00ff88);
  static const tailRgb = Color(0xFF006633);

  @override
  void paint(Canvas canvas, Size size) {
    final W = size.width, H = size.height;
    final tile = W / GameState.size;

    canvas.save();

    // Shake
    if (g.shakeIntensity > 0) {
      canvas.translate(
        (_rd(1) - 0.5) * g.shakeIntensity,
        (_rd(1) - 0.5) * g.shakeIntensity,
      );
    }

    // Grid
    for (int y = 0; y < GameState.size; y++) {
      for (int x = 0; x < GameState.size; x++) {
        final paint = Paint()..color = (x + y) % 2 == 0 ? grid1 : grid2;
        canvas.drawRect(Rect.fromLTWH(x * tile, y * tile, tile, tile), paint);
      }
    }

    // Food glow
    final pulse = 1 + sin(g.foodAnim * 3) * 0.12;
    final fx = g.food.x * tile + tile / 2;
    final fy = g.food.y * tile + tile / 2;
    final foodR = (tile / 2 - 2) * pulse;

    final fGrad = RadialGradient(
      colors: [foodColor.withAlpha(100), foodColor.withAlpha(0)],
    );
    final fPaint = Paint()..shader = fGrad.createShader(Rect.fromCircle(center: Offset(fx, fy), radius: foodR + 8));
    canvas.drawCircle(Offset(fx, fy), foodR + 8, fPaint);

    canvas.drawCircle(Offset(fx, fy), foodR, Paint()..color = foodColor..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9));
    canvas.drawCircle(Offset(fx, fy), foodR, Paint()..color = foodColor);

    // Food shine
    canvas.drawCircle(
      Offset(fx - foodR * .3, fy - foodR * .3),
      foodR * .35,
      Paint()..color = Colors.white.withAlpha(64),
    );

    // Powerup
    if (g.powerup != null) {
      final info = powerupTypes[g.powerup!.type]!;
      final px = g.powerup!.pos.x * tile + tile / 2;
      final py = g.powerup!.pos.y * tile + tile / 2;
      final pp = 1 + sin(g.foodAnim * 4 + 2) * 0.1;
      final pr = (tile / 2 - 1) * pp;

      final pGrad = RadialGradient(
        colors: [info.glowColor, Colors.transparent],
      );
      final pPaint = Paint()..shader = pGrad.createShader(Rect.fromCircle(center: Offset(px, py), radius: pr + 10));
      canvas.drawCircle(Offset(px, py), pr + 10, pPaint);

      final path = Path()
        ..moveTo(px, py - pr)
        ..lineTo(px + pr, py)
        ..lineTo(px, py + pr)
        ..lineTo(px - pr, py)
        ..close();
      canvas.drawPath(path, Paint()
        ..color = info.color
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10));
      canvas.drawPath(path, Paint()..color = info.color);

      final tp = TextPainter(
        text: TextSpan(text: info.icon, style: TextStyle(fontSize: tile * 0.4, color: Colors.white)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(px - tp.width / 2, py - tp.height / 2));
    }

    // Snake
    final len = g.snake.length;
    for (int i = 0; i < len; i++) {
      final p = g.snake[i];
      final t = len > 1 ? i / (len - 1) : 0.0;
      final c = _lerpColor(headRgb, tailRgb, t);
      final pad = i == 0 ? 0.5 : 1.2;
      final rr = i == 0 ? 5.0 : 3.5;

      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(p.x * tile + pad, p.y * tile + pad, tile - pad * 2, tile - pad * 2),
        Radius.circular(rr),
      );
      canvas.drawRRect(rect, Paint()
        ..color = c
        ..maskFilter = i == 0 ? const MaskFilter.blur(BlurStyle.normal, 7) : null);
      canvas.drawRRect(rect, Paint()..color = c);

      // Eyes
      if (i == 0) {
        final cx = p.x * tile + tile / 2;
        final cy = p.y * tile + tile / 2;
        const eo = 3.2, er = 2.8, pr2 = 1.4;

        double ex1, ey1, ex2, ey2;
        switch (g.direction) {
          case 'right':
            ex1 = cx + eo; ey1 = cy - 3.5; ex2 = cx + eo; ey2 = cy + 3.5; break;
          case 'left':
            ex1 = cx - eo; ey1 = cy - 3.5; ex2 = cx - eo; ey2 = cy + 3.5; break;
          case 'up':
            ex1 = cx - 3.5; ey1 = cy - eo; ex2 = cx + 3.5; ey2 = cy - eo; break;
          default: // down
            ex1 = cx - 3.5; ey1 = cy + eo; ex2 = cx + 3.5; ey2 = cy + eo; break;
        }

        canvas.drawCircle(Offset(ex1, ey1), er, Paint()..color = Colors.white);
        canvas.drawCircle(Offset(ex2, ey2), er, Paint()..color = Colors.white);

        final pdx = (ex1 - cx) * 0.4, pdy = (ey1 - cy) * 0.4;
        canvas.drawCircle(Offset(ex1 + pdx, ey1 + pdy), pr2, Paint()..color = const Color(0xFF0a0a1a));
        canvas.drawCircle(Offset(ex2 + pdx, ey2 + pdy), pr2, Paint()..color = const Color(0xFF0a0a1a));
      }
    }

    // Particles
    for (final p in g.particles) {
      canvas.drawCircle(
        Offset(p.x, p.y), p.size * p.life,
        Paint()..color = p.color.withAlpha((p.life * 255).round()),
      );
    }

    // Popups
    for (final p in g.popups) {
      final tp = TextPainter(
        text: TextSpan(
          text: p.text,
          style: TextStyle(
            color: p.color.withAlpha((p.life * 255).round()),
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(p.x - tp.width / 2, p.y - tp.height));
    }

    // Active Effects UI
    final effectKeys = g.activeEffects.keys.toList();
    if (effectKeys.isNotEmpty) {
      const chipH = 20.0;
      const gap = 5.0;
      final totalH = effectKeys.length * chipH + (effectKeys.length - 1) * gap;
      double ey = H - totalH - 8;

      for (final type in effectKeys) {
        final remaining = g.activeEffects[type]!;
        final info = powerupTypes[type]!;
        final pct = max(0.0, remaining / info.dur);
        const chipW = 70.0;
        final ex = W - chipW - 8;

        final bgRect = RRect.fromRectAndRadius(
          Rect.fromLTWH(ex, ey, chipW, chipH),
          const Radius.circular(5),
        );
        canvas.drawRRect(bgRect, Paint()..color = Colors.black.withAlpha(140));

        final tp = TextPainter(
          text: TextSpan(text: info.icon, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white)),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(ex + 5, ey + (chipH - tp.height) / 2));

        const bx = 24.0;
        const bw = chipW - 30.0;
        final barRect = RRect.fromRectAndRadius(
          Rect.fromLTWH(ex + bx, ey + 6, bw, 8),
          const Radius.circular(3),
        );
        canvas.drawRRect(barRect, Paint()..color = Colors.white.withAlpha(30));
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(ex + bx, ey + 6, bw * pct, 8),
            const Radius.circular(3),
          ),
          Paint()..color = info.color,
        );

        ey += chipH + gap;
      }
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant GamePainter oldDelegate) => g.needsRepaint;

  static double _rd(double max) => Random().nextDouble() * max;
}
