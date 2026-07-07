import 'dart:async';
import 'package:flutter/material.dart';

import '../bootstrap/ats.dart';
import '../bootstrap/fbc.dart';
import '../bootstrap/ins.dart';
import '../bootstrap/ldn.dart';
import '../bootstrap/nss.dart';
import '../bootstrap/pbs.dart';
import '../bootstrap/pib.dart';
import '../bootstrap/rel.dart';
import '../bootstrap/ucc.dart';
import '../bootstrap/upc.dart';
import 'ocg.dart';
import 'wcs.dart';

typedef Leb =
    Widget Function(BuildContext context, Map<String, dynamic> gameConfig);

class Afs extends StatefulWidget {
  const Afs({
    required this.firebase,
    required this.wep,
    required this.localBuilder,
    this.client = const Ucc(),
    this.attributionService,
    this.postbackService = const Pbs(),
    this.eventLogger = const Rel(),
    this.internetService = const Ins(),
    this.loadingBuilder,
    super.key,
  });

  final Fbc firebase;
  final String wep;
  final Leb localBuilder;
  final Ucc client;
  final Ats? attributionService;
  final Pbs postbackService;
  final Rel eventLogger;
  final Ins internetService;
  final WidgetBuilder? loadingBuilder;

  @override
  State<Afs> createState() => _AfsState();
}

class _AfsState extends State<Afs> {
  static const _busyText = 'Loading';

  final GlobalKey _webContainerKey = GlobalKey(debugLabel: 'main_web_view');
  StreamSubscription<String>? _tokenSub;
  StreamSubscription<String>? _uidSub;
  StreamSubscription<Fbm>? _messageSub;
  StreamSubscription<Fpo>? _firebasePushOpenSub;
  StreamSubscription<String>? _nativePushOpenSub;
  Map<String, String> _snapshot = const <String, String>{};
  String _stateText = _busyText;
  String _webUrl = '';
  String _activeWebUrl = '';
  Map<String, dynamic> _gameConfig = const <String, dynamic>{};
  bool _loading = true;
  bool _offline = false;
  bool _showGame = false;
  String _sid = '';
  String _lastHandledSendId = '';
  int _lastHandledAtMs = 0;

  @override
  void initState() {
    super.initState();
    _tokenSub = widget.firebase.tokenUpdates.listen(_onTokenRefresh);
    _uidSub = widget.firebase.uidUpdates.listen(_onUidRefresh);
    _messageSub = widget.firebase.messages.listen(_onFirebaseMessage);
    _firebasePushOpenSub = widget.firebase.pushOpens.listen(
      (event) => unawaited(_handlePushOpen(event.sendId, event.source)),
    );
    unawaited(_ipb());
    final lastMessage = widget.firebase.lastMessage;
    if (lastMessage != null) {
      _onFirebaseMessage(lastMessage);
    }
    _bootstrap();
  }

  @override
  void dispose() {
    _tokenSub?.cancel();
    _uidSub?.cancel();
    _messageSub?.cancel();
    _firebasePushOpenSub?.cancel();
    _nativePushOpenSub?.cancel();
    super.dispose();
  }

  Future<void> _ipb() async {
    final bridge = Pib.instance;
    await bridge.init();
    _nativePushOpenSub = bridge.stm.listen(
      (sendId) => unawaited(_handlePushOpen(sendId, 's2')),
    );
    await bridge.ini();
    final pending = bridge.sid.trim();
    if (pending.isNotEmpty) {
      await _handlePushOpen(pending, 's3');
    }
  }

  Future<void> _bootstrap() async {
    setState(() {
      _loading = _webUrl.isEmpty;
      _offline = false;
      _showGame = false;
      _stateText = _busyText;
    });

    var snapshot = await ncs();
    snapshot = sfu(snapshot, widget.firebase.currentUid);
    snapshot = spt(snapshot, widget.firebase.currentToken);

    if (!mounted) {
      return;
    }

    setState(() {
      _snapshot = snapshot;
      _stateText = _busyText;
    });

    final attribution = await (widget.attributionService ?? Ats()).collect(
      appToken: Ucf.aat,
      installReferrer: snapshot[Upk.referer] ?? '',
    );
    snapshot = mas(snapshot, attribution);

    if (!mounted) {
      return;
    }

    setState(() {
      _snapshot = snapshot;
      _stateText = _busyText;
    });

    if (widget.wep.trim().isEmpty) {
      setState(() {
        _loading = false;
        _showGame = true;
        _stateText = _busyText;
      });
      return;
    }

    setState(() => _stateText = _busyText);
    final hasInternet = await widget.internetService.hasInternet();
    if (!mounted) {
      return;
    }

    if (!hasInternet) {
      setState(() {
        _loading = _webUrl.isEmpty ? false : _loading;
        _offline = true;
        _stateText = _busyText;
      });
      return;
    }

    await _sendBootstrap(snapshot);
  }

  Future<void> _retryAfterOffline() async {
    setState(() {
      _loading = true;
      _offline = false;
      _stateText = _busyText;
    });

    final hasInternet = await widget.internetService.hasInternet();
    if (!mounted) {
      return;
    }

    if (!hasInternet) {
      setState(() {
        _loading = false;
        _offline = true;
        _stateText = _busyText;
      });
      return;
    }

    await _bootstrap();
  }

  Future<void> _sendBootstrap(Map<String, String> snapshot) async {
    setState(() => _stateText = _busyText);

    final result = await widget.client.send(
      endpoint: widget.wep,
      operationKey: Uop.deviceSync,
      variables: uvs(snapshot),
    );

    if (!mounted) {
      return;
    }

    final decision = Ldn.fromConnection(result);
    _applyDecision(decision);
  }

  Future<void> _onTokenRefresh(String token) async {
    final cleanToken = token.trim();
    if (cleanToken.isEmpty || widget.wep.trim().isEmpty) {
      return;
    }

    final updatedSnapshot = sfu(
      spt(_snapshot, cleanToken),
      widget.firebase.currentUid,
    );
    setState(() {
      _snapshot = updatedSnapshot;
      _stateText = _busyText;
    });

    await widget.client.send(
      endpoint: widget.wep,
      operationKey: Uop.tokenRefresh,
      variables: uvs(updatedSnapshot),
    );
  }

  Future<void> _onUidRefresh(String uid) async {
    final cleanUid = uid.trim();
    if (cleanUid.isEmpty || _snapshot.isEmpty) {
      return;
    }

    final updatedSnapshot = sfu(_snapshot, cleanUid);
    setState(() {
      _snapshot = updatedSnapshot;
      _stateText = _busyText;
    });

    if (widget.wep.trim().isEmpty) {
      return;
    }

    await widget.client.send(
      endpoint: widget.wep,
      operationKey: Uop.tokenRefresh,
      variables: uvs(updatedSnapshot),
    );
  }

  void _onFirebaseMessage(Fbm message) {
    final expectedRef = (_snapshot[Upk.sessionRef] ?? '').trim();
    final incomingRef = Urk.readSessionRef(message.data);
    if (expectedRef.isNotEmpty &&
        incomingRef.isNotEmpty &&
        incomingRef != expectedRef) {
      return;
    }

    final decision = Ldn.fromMap(message.data);
    if (decision.mode == Lmo.web && mounted) {
      unawaited(_sendWebEvent('e0', <String, String>{Upk.logSource: 's0'}));
      setState(() {
        _openLaunchUrl(decision.launchUrl);
        _showGame = false;
        _loading = false;
        _stateText = _busyText;
      });
    } else if ((decision.mode == Lmo.game || decision.mode == Lmo.local) &&
        mounted) {
      setState(() {
        _showGame = true;
        _loading = false;
        _gameConfig = decision.gameConfig;
        _stateText = _busyText;
      });
    }
  }

  void _applyDecision(Ldn decision) {
    switch (decision.mode) {
      case Lmo.web:
        unawaited(_sendWebEvent('e0', <String, String>{Upk.logSource: 's1'}));
        setState(() {
          _openLaunchUrl(decision.launchUrl);
          _showGame = false;
          _loading = false;
          _stateText = _busyText;
        });
      case Lmo.wait:
        setState(() {
          _loading = _webUrl.isEmpty;
          _showGame = false;
          _stateText = _busyText;
        });
      case Lmo.game:
        setState(() {
          _loading = false;
          _showGame = true;
          _gameConfig = decision.gameConfig;
          _stateText = _busyText;
        });
      case Lmo.local:
        setState(() {
          _loading = false;
          _showGame = true;
          _gameConfig = decision.gameConfig;
          _stateText = _busyText;
        });
    }
  }

  Future<void> _handlePushOpen(String sendId, String source) async {
    final cleanSendId = sendId.trim();
    if (_isDuplicatePushOpen(cleanSendId)) {
      return;
    }
    if (cleanSendId.isNotEmpty) {
      _sid = cleanSendId;
    }

    final launchBase = _activeWebUrl.trim();
    if (cleanSendId.isEmpty || launchBase.isEmpty) {
      return;
    }

    final postbackUrl = cleanSendId.isEmpty
        ? launchBase
        : Pib.instance.add(launchBase, cleanSendId);

    await _sendPostback(pushLabel: cleanSendId, pushBase: postbackUrl);
    unawaited(
      _sendWebEvent('e1', <String, String>{
        Upk.logSource: source,
        Upk.logSendId: cleanSendId,
        Upk.logValueA: launchBase,
        Upk.logValueB: postbackUrl,
      }),
    );

    if (!mounted) {
      return;
    }

    setState(() {
      _openWebUrl(postbackUrl.isEmpty ? launchBase : postbackUrl);
      _showGame = false;
      _stateText = _busyText;
      _loading = false;
    });
  }

  bool _isDuplicatePushOpen(String sendId) {
    if (sendId.isEmpty) {
      return false;
    }

    final now = DateTime.now().millisecondsSinceEpoch;
    final duplicate =
        _lastHandledSendId == sendId && (now - _lastHandledAtMs) < 3000;
    _lastHandledSendId = sendId;
    _lastHandledAtMs = now;
    return duplicate;
  }

  void _openWebUrl(String url) {
    final cleanUrl = url.trim();
    _webUrl = cleanUrl;
    if (cleanUrl.isNotEmpty) {
      _activeWebUrl = cleanUrl;
    }
  }

  void _rememberActiveWebUrl(String url) {
    final cleanUrl = url.trim();
    if (cleanUrl.isNotEmpty) {
      _activeWebUrl = cleanUrl;
    }
  }

  String _resolveLaunchUrl(String baseUrl) {
    final cleanBase = baseUrl.trim();
    if (cleanBase.isEmpty) {
      return '';
    }

    final sid = _sid.trim();
    if (sid.isEmpty) {
      return cleanBase;
    }

    _sid = '';
    return Pib.instance.add(cleanBase, sid);
  }

  void _openLaunchUrl(String baseUrl) {
    _openWebUrl(_resolveLaunchUrl(baseUrl));
  }

  Future<void> _sendPostback({
    required String pushLabel,
    String pushBase = '',
  }) {
    return widget.postbackService.send(
      wep: widget.wep,
      pushLabel: pushLabel,
      pushBase: pushBase,
    );
  }

  Future<void> _sendWebEvent(String eventName, Map<String, String> fields) {
    return widget.eventLogger.send(
      wep: widget.wep,
      eventName: eventName,
      snapshot: _snapshot,
      fields: fields,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_webUrl.isNotEmpty) {
      return Wcs(
        key: _webContainerKey,
        url: _webUrl,
        userAgent: (_snapshot[Upk.userAgent] ?? '').trim(),
        onCurrentUrlChanged: _rememberActiveWebUrl,
        onEvent: _sendWebEvent,
      );
    }

    if (_offline) {
      return Ocg(onRetry: () => unawaited(_retryAfterOffline()));
    }

    if (_showGame) {
      return widget.localBuilder(context, _gameConfig);
    }

    if (_loading) {
      return widget.loadingBuilder?.call(context) ??
          LoadingScreen(message: _stateText);
    }

    return widget.localBuilder(context, _gameConfig);
  }
}

class LoadingScreen extends StatelessWidget {
  const LoadingScreen({required this.message, super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 40,
              height: 40,
              child: CircularProgressIndicator(strokeWidth: 3),
            ),
            const SizedBox(height: 20),
            Text(message, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
