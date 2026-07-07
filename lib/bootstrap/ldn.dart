import 'dart:convert';

import 'ucc.dart';
import 'upc.dart';

enum Lmo { local, web, wait, game }

class Ldn {
  const Ldn._({
    required this.mode,
    this.launchUrl = '',
    this.reason = '',
    this.retryAfterMs = 0,
    this.gameConfig = const <String, dynamic>{},
  });

  const Ldn.local(String reason) : this._(mode: Lmo.local, reason: reason);

  const Ldn.web(String launchUrl) : this._(mode: Lmo.web, launchUrl: launchUrl);

  const Ldn.wait({String reason = 'q1', int retryAfterMs = 0})
    : this._(mode: Lmo.wait, reason: reason, retryAfterMs: retryAfterMs);

  const Ldn.game([
    String reason = 'g0',
    Map<String, dynamic> gameConfig = const <String, dynamic>{},
  ]) : this._(mode: Lmo.game, reason: reason, gameConfig: gameConfig);

  final Lmo mode;
  final String launchUrl;
  final String reason;
  final int retryAfterMs;
  final Map<String, dynamic> gameConfig;

  static Ldn fromConnection(Ucr result) {
    if (!result.ok) {
      return Ldn.local(result.error);
    }

    final decision = fromMap(result.body);
    if (decision.mode == Lmo.web) {
      return Ldn.wait(reason: 'q2');
    }
    return decision;
  }

  static Ldn fromMap(Map<String, dynamic> data) {
    final launchUrl = extractLaunchUrl(data);
    if (launchUrl.isNotEmpty) {
      return Ldn.web(launchUrl);
    }

    final state = _read(data, <String>[Urk.phase]).toLowerCase();
    final needPush = _boolLike(_read(data, <String>[Urk.holdForToken]));
    final waitForFirebase = _boolLike(
      _read(data, <String>[Urk.holdForDelivery]),
    );
    final blocked = _boolLike(_read(data, <String>[Urk.routeLocal]));
    final reason = _read(data, <String>[Urk.detail]);

    if (blocked || _isGameState(state) || _isGameState(reason)) {
      return Ldn.game(reason.isEmpty ? 'g0' : reason, _extractGameConfig(data));
    }

    if (needPush || state == 'q0') {
      return Ldn.wait(reason: 'q0', retryAfterMs: _retryAfterMs(data));
    }

    if (waitForFirebase || state == 'q1' || state == 'q2') {
      return Ldn.wait(reason: 'q1', retryAfterMs: _retryAfterMs(data));
    }

    return Ldn.local(reason.isEmpty ? 'l0' : reason);
  }

  static Map<String, dynamic> _extractGameConfig(Map<String, dynamic> data) {
    final out = <String, dynamic>{};
    final rawConfig = data['gameConfig'];
    if (rawConfig is Map) {
      out.addAll(Map<String, dynamic>.from(rawConfig));
    } else if (rawConfig != null) {
      try {
        final parsed = jsonDecode(rawConfig.toString());
        if (parsed is Map) {
          out.addAll(Map<String, dynamic>.from(parsed));
        }
      } catch (_) {}
    }

    const directKeys = <String>[
      'fishToWin',
      'fish_to_win',
      'targetFish',
      'target_fish',
      'crossingsToWin',
      'crossings_to_win',
      'targetCrossings',
      'target_crossings',
      'goal',
      'maxLives',
      'max_lives',
      'maxWrong',
      'max_wrong',
      'speedMultiplier',
      'speed_multiplier',
      'difficultyMultiplier',
      'difficulty_multiplier',
      'safeWindowStartMs',
      'safe_window_start_ms',
      'safeWindowMinMs',
      'safe_window_min_ms',
      'mode',
      'pinStartLives',
      'pin_start_lives',
      'pinMaxLives',
      'pin_max_lives',
      'pinBallSpeedMultiplier',
      'pin_ball_speed_multiplier',
      'pinGravityMultiplier',
      'pin_gravity_multiplier',
      'serverTimeMs',
      'deviceTimeMs',
      'timeGuardReason',
    ];
    for (final key in directKeys) {
      final value = data[key];
      if (value != null && value.toString().trim().isNotEmpty) {
        out[key] = value;
      }
    }
    return out;
  }

  static String extractLaunchUrl(Map<String, dynamic> data) {
    final raw = _read(data, Urk.launchTargets);
    final uri = Uri.tryParse(raw);
    if (uri == null) {
      return '';
    }

    final scheme = uri.scheme.toLowerCase();
    if ((scheme != 'http' && scheme != 'https') || uri.host.trim().isEmpty) {
      return '';
    }

    return uri.toString();
  }

  static String _read(Map<String, dynamic> data, List<String> keys) {
    for (final key in keys) {
      final value = data[key]?.toString().trim() ?? '';
      if (value.isNotEmpty) {
        return value;
      }
    }
    return '';
  }

  static bool _boolLike(String value) {
    final clean = value.trim().toLowerCase();
    return clean == 'true' || clean == '1' || clean == 'yes';
  }

  static bool _isGameState(String value) {
    final clean = value.trim().toLowerCase();
    return clean == 'g0' || clean == 'g1';
  }

  static int _retryAfterMs(Map<String, dynamic> data) {
    final raw = _read(data, <String>[Urk.retryMs]);
    return (int.tryParse(raw) ?? 0).clamp(0, 15000).toInt();
  }
}
