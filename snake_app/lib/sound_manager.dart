import 'dart:math';
import 'dart:typed_data';
import 'package:audioplayers/audioplayers.dart';

class SoundManager {
  bool _enabled = true;
  AudioPlayer? _musicPlayer;
  AudioPlayer? _sfxPlayer;
  int _currentLevel = 1;
  bool _musicPlaying = false;
  Uint8List? _currentMusicWav;

  SoundManager() {
    final saved = _loadPref();
    if (saved != null) _enabled = saved;
  }

  bool? _loadPref() => null;
  void _savePref(bool v) {}

  bool get enabled => _enabled;

  void setEnabled(bool v) {
    _enabled = v;
    _savePref(v);
    if (!v) {
      stopMusic();
    } else if (!_musicPlaying) {
      startMusic(_currentLevel);
    }
  }

  void toggle() => setEnabled(!_enabled);

  void _ensurePlayers() {
    _musicPlayer ??= AudioPlayer();
    _sfxPlayer ??= AudioPlayer();
  }

  void playEat() {
    if (!_enabled) return;
    _ensurePlayers();
    final wav = _genWav(_genEatSamples(), 22050);
    _sfxPlayer!.stop();
    _sfxPlayer!.play(BytesSource(wav));
  }

  void playPowerup() {
    if (!_enabled) return;
    _ensurePlayers();
    final wav = _genWav(_genPowerupSamples(), 22050);
    _sfxPlayer!.stop();
    _sfxPlayer!.play(BytesSource(wav));
  }

  void playShrink() {
    if (!_enabled) return;
    _ensurePlayers();
    final wav = _genWav(_genShrinkSamples(), 22050);
    _sfxPlayer!.stop();
    _sfxPlayer!.play(BytesSource(wav));
  }

  void playGameOver() {
    if (!_enabled) return;
    _ensurePlayers();
    final wav = _genWav(_genGameOverSamples(), 22050);
    _sfxPlayer!.stop();
    _sfxPlayer!.play(BytesSource(wav));
  }

  void playRecord() {
    if (!_enabled) return;
    _ensurePlayers();
    final wav = _genWav(_genRecordSamples(), 22050);
    _sfxPlayer!.stop();
    _sfxPlayer!.play(BytesSource(wav));
  }

  void startMusic(int level) {
    _currentLevel = level;
    if (!_enabled) return;
    _ensurePlayers();
    _musicPlaying = true;

    final theme = level >= 5 ? _genSuspenseMusicSamples() : _genNormalMusicSamples();
    _currentMusicWav = _genWav(theme.$1, 22050);

    _musicPlayer!.stop();
    _musicPlayer!.setSource(BytesSource(_currentMusicWav!));
    _musicPlayer!.setReleaseMode(ReleaseMode.loop);
    _musicPlayer!.resume();
    _musicPlayer!.setVolume(0.3);
  }

  void stopMusic() {
    _musicPlaying = false;
    _musicPlayer?.stop();
  }

  void setMusicLevel(int level) {
    if (level != _currentLevel && _musicPlaying) {
      startMusic(level);
    }
    _currentLevel = level;
  }

  void dispose() {
    _musicPlayer?.dispose();
    _sfxPlayer?.dispose();
  }

  // ── WAV generation ──

  Uint8List _genWav(List<double> samples, int sr) {
    final numSamples = samples.length;
    final dataSize = numSamples * 2;
    final buf = ByteData(44 + dataSize);

    buf.setUint8(0, 0x52);
    buf.setUint8(1, 0x49);
    buf.setUint8(2, 0x46);
    buf.setUint8(3, 0x46);
    buf.setUint32(4, 36 + dataSize, Endian.little);
    buf.setUint8(8, 0x57);
    buf.setUint8(9, 0x41);
    buf.setUint8(10, 0x56);
    buf.setUint8(11, 0x45);
    buf.setUint8(12, 0x66);
    buf.setUint8(13, 0x6D);
    buf.setUint8(14, 0x74);
    buf.setUint8(15, 0x20);
    buf.setUint32(16, 16, Endian.little);
    buf.setUint16(20, 1, Endian.little);
    buf.setUint16(22, 1, Endian.little);
    buf.setUint32(24, sr, Endian.little);
    buf.setUint32(28, sr * 2, Endian.little);
    buf.setUint16(32, 2, Endian.little);
    buf.setUint16(34, 16, Endian.little);
    buf.setUint8(36, 0x64);
    buf.setUint8(37, 0x61);
    buf.setUint8(38, 0x74);
    buf.setUint8(39, 0x61);
    buf.setUint32(40, dataSize, Endian.little);

    for (int i = 0; i < numSamples; i++) {
      final s = (samples[i].clamp(-1.0, 1.0) * 32767).round();
      buf.setInt16(44 + i * 2, s, Endian.little);
    }
    return buf.buffer.asUint8List();
  }

  // ── Oscillator helpers ──

  List<double> _osc(int type, double freq, double dur, double vol, int sr) {
    final n = (dur * sr).round();
    final out = List<double>.filled(n, 0);
    for (int i = 0; i < n; i++) {
      final t = i / sr;
      final phase = (t * freq) % 1.0;
      double v;
      switch (type) {
        case 0: // sine
          v = sin(2 * pi * t * freq);
          break;
        case 1: // square
          v = phase < 0.5 ? 1.0 : -1.0;
          break;
        case 2: // sawtooth
          v = 2.0 * phase - 1.0;
          break;
        case 3: // triangle
          v = 4.0 * (phase < 0.5 ? phase : 1.0 - phase) - 1.0;
          break;
        default:
          v = 0;
      }
      out[i] = v * vol;
    }
    return out;
  }

  List<double> _silence(double dur, int sr) =>
      List.filled((dur * sr).round(), 0.0);

  List<double> _envelope(List<double> samples, double attack, double release, int sr) {
    final n = samples.length;
    final a = (attack * sr).round();
    final r = (release * sr).round();
    final out = [...samples];
    for (int i = 0; i < n; i++) {
      double env = 1.0;
      if (i < a) env = i / a;
      if (i >= n - r) env = (n - 1 - i) / r;
      out[i] *= env;
    }
    return out;
  }

  // ── Sound effects ──

  List<double> _genEatSamples() {
    const sr = 22050;
    final a = _osc(1, 500, 0.06, 0.5, sr);
    final b = _osc(1, 700, 0.05, 0.35, sr);
    final out = List<double>.filled(a.length, 0);
    for (int i = 0; i < out.length; i++) {
      out[i] = a[i] + (i < b.length ? b[i] : 0);
    }
    return _envelope(out, 0.002, 0.005, sr);
  }

  List<double> _genPowerupSamples() {
    const sr = 22050;
    final a = _osc(0, 400, 0.25, 0.5, sr);
    final b = _osc(0, 600, 0.22, 0.4, sr);
    final c = _osc(0, 800, 0.2, 0.3, sr);
    final silence = _silence(0.02, sr);
    return _envelope([...a, ...silence, ...b, ...silence, ...c], 0.003, 0.01, sr);
  }

  List<double> _genShrinkSamples() {
    const sr = 22050;
    final a = _osc(0, 600, 0.15, 0.4, sr);
    final b = _osc(0, 400, 0.15, 0.3, sr);
    final c = _osc(0, 200, 0.2, 0.25, sr);
    return _envelope([...a, ...b, ...c], 0.003, 0.01, sr);
  }

  List<double> _genGameOverSamples() {
    const sr = 22050;
    final a = _osc(2, 300, 0.4, 0.4, sr);
    final b = _osc(2, 200, 0.4, 0.3, sr);
    final c = _osc(2, 100, 0.5, 0.25, sr);
    return _envelope([...a, ...b, ...c], 0.005, 0.02, sr);
  }

  List<double> _genRecordSamples() {
    const sr = 22050;
    final notes = [523.0, 659.0, 784.0, 1047.0];
    final out = <double>[];
    for (final f in notes) {
      out.addAll(_osc(0, f, 0.18, 0.4, sr));
      out.addAll(_silence(0.04, sr));
    }
    return _envelope(out, 0.003, 0.01, sr);
  }

  // ── Music ──

  (List<double>, int) _genNormalMusicSamples() {
    const sr = 22050;
    const tempo = 140;
    const beat = 60.0 / tempo;
    const noteLen = beat * 0.7;
    const gap = beat - noteLen;

    const melody = [
      262, 294, 330, 349, 392, 349, 330, 294,
      262, 330, 392, 523, 392, 330, 294, 262,
      392, 440, 494, 523, 494, 440, 392, 349,
      262, 294, 330, 349, 392, 349, 330, 294,
    ];

    final out = <double>[];
    for (final f in melody) {
      out.addAll(_envelope(_osc(3, f.toDouble(), noteLen, 0.18, sr), 0.005, 0.01, sr));
      out.addAll(_silence(gap, sr));
    }
    return (out, sr);
  }

  (List<double>, int) _genSuspenseMusicSamples() {
    const sr = 22050;
    const tempo = 175;
    const beat = 60.0 / tempo;
    const noteLen = beat * 0.7;
    const gap = beat - noteLen;

    const melody = [
      175, 175, 196, 196, 175, 175, 131, 131,
      147, 147, 175, 175, 196, 175, 165, 147,
      175, 175, 196, 196, 220, 220, 196, 175,
      165, 147, 131, 147, 165, 175, 196, 220,
    ];

    final out = <double>[];
    for (final f in melody) {
      out.addAll(_envelope(_osc(2, f.toDouble(), noteLen, 0.15, sr), 0.005, 0.01, sr));
      out.addAll(_silence(gap, sr));
    }
    return (out, sr);
  }
}
