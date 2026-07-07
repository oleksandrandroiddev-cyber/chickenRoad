import 'dart:async';
import 'dart:convert';

import 'package:adjust_sdk/adjust.dart' as a0;
import 'package:adjust_sdk/adjust_attribution.dart' as a1;
import 'package:adjust_sdk/adjust_config.dart' as a2;
import 'package:adjust_sdk/adjust_deeplink.dart' as a3;

import 'upc.dart';

class Asn {
  const Asn({this.xid = '', this.oln = '', this.nam = '', this.sts = 'e0'});

  final String xid;
  final String oln;
  final String nam;
  final String sts;

  static const empty = Asn();

  bool get hasData =>
      xid.trim().isNotEmpty || oln.trim().isNotEmpty || nam.trim().isNotEmpty;
}

class Ats {
  Ats();

  bool _initialized = false;

  Future<Asn> collect({
    required String appToken,
    required String installReferrer,
    a2.AdjustEnvironment environment = a2.AdjustEnvironment.production,
  }) async {
    final cleanToken = appToken.trim();
    if (cleanToken.isEmpty) {
      return const Asn(sts: 'a0');
    }

    if (skp(installReferrer)) {
      return const Asn(sts: 'a1');
    }

    final firstCompleter = Completer<Asn>();
    var firstReceived = false;
    var adid = '';

    void fin({required String oln, required String nam, required String sts}) {
      if (firstReceived) {
        return;
      }
      firstReceived = true;
      if (!firstCompleter.isCompleted) {
        firstCompleter.complete(
          Asn(xid: adid, oln: oln.trim(), nam: nam.trim(), sts: sts),
        );
      }
    }

    void hdl(String? deeplink) {
      final value = (deeplink ?? '').trim();
      if (value.isEmpty) {
        return;
      }
      a0.Adjust.processDeeplink(a3.AdjustDeeplink(value));
      fin(oln: value, nam: '', sts: 'a2');
    }

    void hat(a1.AdjustAttribution attribution) {
      final nam = _map(attribution, adid: adid);
      if (nam.isEmpty) {
        return;
      }
      fin(oln: '', nam: nam, sts: 'a3');
    }

    try {
      final config = a2.AdjustConfig(cleanToken, environment)
        ..logLevel = a2.AdjustLogLevel.suppress
        ..isDeferredDeeplinkOpeningEnabled = true
        ..deferredDeeplinkCallback = hdl
        ..attributionCallback = hat;

      a0.Adjust.initSdk(config);
      _initialized = true;

      adid = (await a0.Adjust.getAdid())?.trim() ?? '';

      try {
        hdl(await a0.Adjust.getLastDeeplink());
      } catch (_) {}

      try {
        hat(await a0.Adjust.getAttribution());
      } catch (_) {}

      if (!firstCompleter.isCompleted) {
        return Asn(xid: adid, sts: adid.isEmpty ? 'a4' : 'a5');
      }

      final snapshot = await firstCompleter.future;

      if (snapshot.xid.isEmpty && adid.isNotEmpty) {
        return Asn(
          xid: adid,
          oln: snapshot.oln,
          nam: snapshot.nam,
          sts: snapshot.sts,
        );
      }
      return snapshot;
    } catch (e) {
      return Asn(sts: 'a6:$e');
    }
  }

  Future<void> stop() async {
    if (!_initialized) {
      return;
    }
    try {
      a0.Adjust.disable();
    } catch (_) {}
  }

  static bool skp(String installReferrer) {
    final variants = _referrerVariants(installReferrer);
    const markers = <String>[
      'gclid=',
      'apps.facebook.com',
      'apps.instagram.com',
      'facebook.com',
      'instagram.com',
    ];

    return variants.any(
      (variant) => markers.any((marker) => variant.contains(marker)),
    );
  }

  static List<String> _referrerVariants(String input) {
    final variants = <String>{input.trim().toLowerCase()};
    var current = input.trim();
    for (var i = 0; i < 2; i++) {
      try {
        current = Uri.decodeComponent(current).trim();
        if (current.isNotEmpty) {
          variants.add(current.toLowerCase());
        }
      } catch (_) {
        break;
      }
    }
    return variants.where((value) => value.isNotEmpty).toList();
  }

  static String _map(a1.AdjustAttribution attribution, {required String adid}) {
    final jsonResponse = (attribution.jsonResponse ?? '').trim();
    if (jsonResponse.isNotEmpty) {
      return jsonResponse;
    }

    final values = <Object?>[
      attribution.trackerToken,
      attribution.trackerName,
      attribution.network,
      attribution.campaign,
      attribution.adgroup,
      attribution.creative,
      attribution.clickLabel,
      attribution.costType,
      attribution.costAmount,
      attribution.costCurrency,
      attribution.fbInstallReferrer,
    ];
    final hasAttribution = values.any((value) {
      if (value == null) {
        return false;
      }
      return value.toString().trim().isNotEmpty;
    });

    if (!hasAttribution) {
      return '';
    }

    final map = <String, dynamic>{
      'trackerToken': attribution.trackerToken,
      'trackerName': attribution.trackerName,
      'network': attribution.network,
      'campaign': attribution.campaign,
      'adgroup': attribution.adgroup,
      'creative': attribution.creative,
      'clickLabel': attribution.clickLabel,
      'adid': adid.trim().isEmpty ? null : adid.trim(),
      'costType': attribution.costType,
      'costAmount': attribution.costAmount,
      'costCurrency': attribution.costCurrency,
      'fbInstallReferrer': attribution.fbInstallReferrer,
    };

    return jsonEncode(map);
  }
}

Map<String, String> mas(Map<String, String> snapshot, Asn attribution) {
  final merged = Map<String, String>.from(snapshot);
  final xid = attribution.xid.trim();
  if (xid.isNotEmpty) {
    merged[Upk.deviceId] = xid;
  }
  final oln = attribution.oln.trim();
  if (oln.isNotEmpty) {
    merged[Upk.oneLink] = oln;
  }
  final nam = attribution.nam.trim();
  if (nam.isNotEmpty) {
    merged[Upk.naming] = nam;
  }
  merged[Upk.attrStatus] = attribution.sts;
  return merged;
}
