import 'ucc.dart';
import 'upc.dart';

class Rel {
  const Rel({this.client = const Ucc()});

  final Ucc client;

  Future<void> send({
    required String wep,
    required String eventName,
    required Map<String, String> snapshot,
    Map<String, String> fields = const <String, String>{},
  }) async {
    if (!Ucf.log) {
      return;
    }

    final endpoint = wep.trim();
    if (endpoint.isEmpty) {
      return;
    }

    await client.send(
      endpoint: endpoint,
      operationKey: Uop.telemetry,
      variables: <String, String>{
        ...uvs(snapshot),
        Upk.logEvent: eventName,
        Upk.logTimeMs: DateTime.now().millisecondsSinceEpoch.toString(),
        ...fields,
      },
    );
  }
}
