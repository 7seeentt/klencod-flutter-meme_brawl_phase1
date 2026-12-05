import 'dart:math';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'save_manager.dart';

const int _rate = 22050;
final Random _rnd = Random(7);

/// Generates every sound effect and music loop in code (no asset files)
/// and plays them. All calls are safe: if audio fails, the game goes on.
class SoundEngine with WidgetsBindingObserver {
  SoundEngine._();
  static final SoundEngine instance = SoundEngine._();

  bool _started = false;
  bool _ok = false;
  bool _paused = false;
  SaveManager? _save;
  final Map<String, Uint8List> _bank = <String, Uint8List>{};
  final Map<String, int> _last = <String, int>{};
  final List<AudioPlayer> _pool = <AudioPlayer>[];
  int _poolIdx = 0;
  AudioPlayer? _music;
  String _track = '';
  int _token = 0;
  double _lastMusicVol = -1;

  Future<void> init(SaveManager save) async {
    if (_started) return;
    _started = true;
    _save = save;
    try {
      _buildBank();
    } catch (e) {
      debugPrint('Sound synthesis failed: $e');
      return;
    }
    try {
      await AudioPlayer.global.setAudioContext(AudioContext(
        android: AudioContextAndroid(audioFocus: AndroidAudioFocus.none),
      ));
    } catch (e) {
      debugPrint('Audio context failed: $e');
    }
    try {
      for (int i = 0; i < 8; i++) {
        final p = AudioPlayer();
        await p.setReleaseMode(ReleaseMode.stop);
        _pool.add(p);
      }
      final m = AudioPlayer();
      await m.setReleaseMode(ReleaseMode.loop);
      _music = m;
      save.addListener(_onSave);
      WidgetsBinding.instance.addObserver(this);
      _ok = true;
    } catch (e) {
      debugPrint('Audio players failed: $e');
    }
  }

  // ---- lifecycle / volume ----------------------------------------------

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_ok) return;
    if (state == AppLifecycleState.paused) {
      _paused = true;
      _music?.pause().catchError((Object e) => debugPrint('$e'));
    } else if (state == AppLifecycleState.resumed && _paused) {
      _paused = false;
      if (_track.isNotEmpty) {
        _music?.resume().catchError((Object e) => debugPrint('$e'));
      }
    }
  }

  double _musicVol() => ((_save?.musicVolume ?? 0.7) * 0.6).clamp(0.0, 1.0).toDouble();

  void _onSave() {
    final v = _musicVol();
    if ((v - _lastMusicVol).abs() < 0.001) return;
    _lastMusicVol = v;
    _music?.setVolume(v).catchError((Object e) => debugPrint('$e'));
  }

  // ---- music ------------------------------------------------------------

  void playMenuMusic() => _playTrack('music_menu');
  void playBattleMusic() => _playTrack('music_battle');

  Future<void> _playTrack(String name) async {
    final m = _music;
    final bytes = _bank[name];
    if (!_ok || m == null || bytes == null) return;
    if (_track == name) return;
    _track = name;
    final token = ++_token;
    try {
      await m.stop();
      if (token != _token) return;
      _lastMusicVol = _musicVol();
      await m.setVolume(_lastMusicVol);
      if (token != _token) return;
      await m.play(BytesSource(bytes));
    } catch (e) {
      debugPrint('Music failed: $e');
    }
  }

  // ---- sound effects ----------------------------------------------------

  void _play(String name, double volume) {
    if (!_ok || _paused || _pool.isEmpty) return;
    final bytes = _bank[name];
    if (bytes == null) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - (_last[name] ?? 0) < 50) return;
    _last[name] = now;
    final vol =
        (volume * (_save?.sfxVolume ?? 0.8)).clamp(0.0, 1.0).toDouble();
    if (vol <= 0.01) return;
    final p = _pool[_poolIdx];
    _poolIdx = (_poolIdx + 1) % _pool.length;
    try {
      p.play(BytesSource(bytes), volume: vol).catchError((Object e) {
        debugPrint('SFX failed: $e');
      });
    } catch (e) {
      debugPrint('SFX failed: $e');
    }
  }

  void click() => _play('click', 0.8);
  void hit({double volume = 1}) => _play('hit', volume);
  void ko({double volume = 1}) => _play('ko', volume);
  void coin() => _play('coin', 0.7);
  void win() => _play('win', 1);
  void lose() => _play('lose', 1);
  void unlock() => _play('unlock', 1);
  void airhorn() => _play('airhorn', 0.8);
  void shoot(String charId, {double volume = 1}) =>
      _play('shoot_$charId', volume);
  void superCast(String charId, {double volume = 1}) =>
      _play('super_$charId', volume);

  // ---- synthesis --------------------------------------------------------

  void _buildBank() {
    _bank['click'] =
        _wav(_tone(f0: 900, f1: 1300, dur: 0.05, wave: 1, vol: 0.3));
    _bank['hit'] = _wav(_mix([
      _noise(dur: 0.08, vol: 0.6, a: 0.5),
      _tone(f0: 300, f1: 100, dur: 0.08, wave: 1, vol: 0.3),
    ]));
    _bank['ko'] = _wav(_mix([
      _tone(f0: 90, f1: 35, dur: 0.7, vol: 0.9, decay: 1.5),
      _noise(dur: 0.25, vol: 0.6, a: 0.08),
    ]));
    _bank['coin'] = _wav(_cat([
      _tone(f0: 988, dur: 0.06, wave: 1, vol: 0.3, decay: 0.5),
      _tone(f0: 1319, dur: 0.18, wave: 1, vol: 0.3),
    ]));
    _bank['unlock'] = _wav(_cat([
      for (final f in [523.0, 659.0, 784.0, 1047.0])
        _tone(f0: f, dur: 0.07, wave: 1, vol: 0.3, decay: 0.6),
      _tone(f0: 1319, dur: 0.3, wave: 1, vol: 0.3),
    ]));

    // character attacks
    _bank['shoot_chad'] = _wav(_mix([
      _noise(dur: 0.12, vol: 0.8, a: 0.15),
      _tone(f0: 180, f1: 60, dur: 0.15, vol: 0.8),
    ]));
    _bank['shoot_clown'] = _wav(_cat([
      _tone(f0: 400, f1: 900, dur: 0.12, wave: 1, vol: 0.3),
      _tone(f0: 900, f1: 500, dur: 0.08, wave: 1, vol: 0.3),
    ]));
    _bank['shoot_frog'] = _wav(_cat([
      _tone(f0: 500, f1: 250, dur: 0.06, wave: 1, vol: 0.3, decay: 1),
      _tone(f0: 250, f1: 650, dur: 0.08, wave: 1, vol: 0.3),
    ]));
    _bank['shoot_skull'] = _wav(_mix([
      _noise(dur: 0.05, vol: 0.6, a: 0.8),
      _tone(f0: 1200, f1: 200, dur: 0.14, wave: 2, vol: 0.25),
    ]));
    _bank['shoot_cat'] = _wav(_cat([
      _tone(f0: 500, f1: 900, dur: 0.12, vol: 0.5, decay: 0.8, vib: 0.03, vibRate: 18),
      _tone(f0: 900, f1: 450, dur: 0.18, vol: 0.5, vib: 0.03, vibRate: 18),
    ]));

    // supers
    _bank['super_chad'] = _wav(_mix([
      _tone(f0: 220, f1: 440, dur: 0.5, wave: 2, vol: 0.2, decay: 0.8),
      _tone(f0: 330, f1: 660, dur: 0.5, wave: 2, vol: 0.2, decay: 0.8),
      _tone(f0: 440, f1: 880, dur: 0.5, wave: 2, vol: 0.2, decay: 0.8),
    ]));
    final laugh = <List<double>>[];
    for (final f in [620.0, 540.0, 620.0, 540.0, 660.0]) {
      laugh.add(_tone(f0: f, f1: f * 0.8, dur: 0.09, wave: 1, vol: 0.3, decay: 1));
      laugh.add(_silence(0.05));
    }
    _bank['super_clown'] = _wav(_cat(laugh));
    _bank['super_frog'] = _wav(_tone(
        f0: 300, f1: 120, dur: 0.5, vol: 0.6, decay: 1, vib: 0.15, vibRate: 30));
    _bank['super_skull'] = _wav(_mix([
      _noise(dur: 0.7, vol: 0.5, decay: 1, a: 0.05),
      _tone(f0: 100, f1: 400, dur: 0.7, vol: 0.3, attack: 0.2, decay: 1),
    ]));
    _bank['super_cat'] =
        _wav(_tone(f0: 300, f1: 2000, dur: 0.35, wave: 2, vol: 0.3, decay: 1));

    // memes: airhorn, victory fanfare, sad trombone
    final airhorn = _mix([
      for (final f in [440.0, 554.0, 659.0])
        _tone(
            f0: f,
            f1: f * 0.97,
            dur: 0.6,
            wave: 2,
            vol: 0.2,
            decay: 0.7,
            vib: 0.01,
            vibRate: 25),
    ]);
    _bank['airhorn'] = _wav(airhorn);
    _bank['win'] = _wav(_cat([
      _tone(f0: 523.25, dur: 0.1, wave: 1, vol: 0.3, decay: 0.5),
      _tone(f0: 659.25, dur: 0.1, wave: 1, vol: 0.3, decay: 0.5),
      _tone(f0: 783.99, dur: 0.1, wave: 1, vol: 0.3, decay: 0.5),
      _mix([
        _tone(f0: 1046.5, dur: 0.45, wave: 1, vol: 0.25),
        _tone(f0: 783.99, dur: 0.45, wave: 1, vol: 0.25),
        _tone(f0: 659.25, dur: 0.45, wave: 1, vol: 0.25),
      ]),
      airhorn,
    ]));
    _bank['lose'] = _wav(_cat([
      _tone(f0: 349, dur: 0.35, wave: 2, vol: 0.3, decay: 0.5, vib: 0.01, vibRate: 6),
      _tone(f0: 330, dur: 0.35, wave: 2, vol: 0.3, decay: 0.5, vib: 0.01, vibRate: 6),
      _tone(f0: 311, dur: 0.35, wave: 2, vol: 0.3, decay: 0.5, vib: 0.01, vibRate: 6),
      _tone(f0: 294, f1: 262, dur: 0.9, wave: 2, vol: 0.3, decay: 0.8, vib: 0.03, vibRate: 6),
    ]));

    // music loops
    _bank['music_menu'] = _music1(
      bpm: 128,
      lead: const [
        0, 3, 7, 3, 0, 3, 7, 12, //
        10, 7, 3, 7, 5, 3, 0, -2,
        0, 3, 7, 3, 0, 3, 7, 12,
        14, 12, 10, 7, 8, 7, 5, 3,
      ],
      bass: const [-24, -24, -28, -26, -24, -24, -28, -29],
      leadWave: 1,
      leadVol: 0.16,
    );
    _bank['music_battle'] = _music1(
      bpm: 150,
      lead: const [
        0, 0, 12, 0, 0, 0, 10, 0, //
        3, 3, 15, 3, 3, 3, 13, 3,
        5, 5, 17, 5, 5, 5, 15, 5,
        7, 7, 19, 7, 10, 7, 5, 3,
      ],
      bass: const [-24, -21, -19, -17, -24, -21, -19, -14],
      leadWave: 2,
      leadVol: 0.12,
    );
  }

  Uint8List _music1({
    required double bpm,
    required List<int> lead,
    required List<int> bass,
    required int leadWave,
    required double leadVol,
  }) {
    final step = 60.0 / bpm / 2;
    final stepN = (step * _rate).round();
    final buf = List<double>.filled(lead.length * stepN, 0.0);
    for (int i = 0; i < lead.length; i++) {
      _place(
        buf,
        _tone(
            f0: _hz(lead[i]),
            dur: step * 0.92,
            wave: leadWave,
            vol: leadVol,
            decay: 1.2),
        i * stepN,
      );
    }
    for (int i = 0; i < bass.length; i++) {
      _place(
        buf,
        _tone(f0: _hz(bass[i]), dur: step * 3.6, wave: 3, vol: 0.32, decay: 1.0),
        i * 4 * stepN,
      );
    }
    for (int i = 0; i < lead.length; i++) {
      if (i % 4 == 0) {
        _place(buf, _tone(f0: 130, f1: 45, dur: 0.12, vol: 0.5), i * stepN);
      }
      if (i % 2 == 1) {
        _place(buf, _noise(dur: 0.03, vol: 0.1, a: 0.9), i * stepN);
      }
    }
    return _wav(buf);
  }
}

// ---------------------------------------------------------------------------
// Synthesis helpers
// ---------------------------------------------------------------------------

double _hz(int semitonesFromA4) =>
    440.0 * pow(2, semitonesFromA4 / 12.0).toDouble();

double _osc(int wave, double phase) {
  final p = phase - phase.floorToDouble();
  switch (wave) {
    case 1:
      return p < 0.5 ? 1.0 : -1.0;
    case 2:
      return 2 * p - 1;
    case 3:
      return 4 * (p - 0.5).abs() - 1;
    default:
      return sin(2 * pi * phase);
  }
}

/// wave: 0 sine, 1 square, 2 saw, 3 triangle.
List<double> _tone({
  required double f0,
  double? f1,
  required double dur,
  int wave = 0,
  double vol = 0.5,
  double attack = 0.004,
  double decay = 2.0,
  double vib = 0,
  double vibRate = 0,
}) {
  final n = max(1, (dur * _rate).round());
  final out = List<double>.filled(n, 0.0);
  double phase = 0;
  for (int i = 0; i < n; i++) {
    final t = i / _rate;
    final k = i / n;
    double f = f0 + ((f1 ?? f0) - f0) * k;
    if (vib != 0) f *= 1 + vib * sin(2 * pi * vibRate * t);
    phase += f / _rate;
    final att = t < attack ? t / attack : 1.0;
    final env = att * pow(1 - k, decay).toDouble();
    out[i] = _osc(wave, phase) * vol * env;
  }
  return out;
}

List<double> _noise({
  required double dur,
  double vol = 0.5,
  double decay = 2.0,
  double a = 0.5,
}) {
  final n = max(1, (dur * _rate).round());
  final out = List<double>.filled(n, 0.0);
  double y = 0;
  for (int i = 0; i < n; i++) {
    final x = _rnd.nextDouble() * 2 - 1;
    y += a * (x - y);
    out[i] = y * vol * pow(1 - i / n, decay).toDouble();
  }
  return out;
}

List<double> _silence(double dur) =>
    List<double>.filled(max(1, (dur * _rate).round()), 0.0);

List<double> _cat(List<List<double>> parts) {
  final out = <double>[];
  for (final p in parts) {
    out.addAll(p);
  }
  return out;
}

List<double> _mix(List<List<double>> parts) {
  int n = 0;
  for (final p in parts) {
    n = max(n, p.length);
  }
  final out = List<double>.filled(n, 0.0);
  for (final p in parts) {
    for (int i = 0; i < p.length; i++) {
      out[i] += p[i];
    }
  }
  return out;
}

void _place(List<double> buf, List<double> part, int at) {
  for (int j = 0; j < part.length; j++) {
    final i = at + j;
    if (i >= buf.length) break;
    buf[i] += part[j];
  }
}

Uint8List _wav(List<double> s) {
  final n = s.length;
  final bd = ByteData(44 + n * 2);
  void str(int off, String t) {
    for (int i = 0; i < t.length; i++) {
      bd.setUint8(off + i, t.codeUnitAt(i));
    }
  }

  str(0, 'RIFF');
  bd.setUint32(4, 36 + n * 2, Endian.little);
  str(8, 'WAVE');
  str(12, 'fmt ');
  bd.setUint32(16, 16, Endian.little);
  bd.setUint16(20, 1, Endian.little);
  bd.setUint16(22, 1, Endian.little);
  bd.setUint32(24, _rate, Endian.little);
  bd.setUint32(28, _rate * 2, Endian.little);
  bd.setUint16(32, 2, Endian.little);
  bd.setUint16(34, 16, Endian.little);
  str(36, 'data');
  bd.setUint32(40, n * 2, Endian.little);
  for (int i = 0; i < n; i++) {
    final v = (s[i].clamp(-1.0, 1.0) * 32767).round();
    bd.setInt16(44 + i * 2, v, Endian.little);
  }
  return bd.buffer.asUint8List();
}