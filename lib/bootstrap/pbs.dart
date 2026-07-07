import 'ucc.dart';
import 'upc.dart';

class Pbs {
  const Pbs({this.client = const Ucc()});

  final Ucc client;

  Future<void> send({
    required String wep,
    required String pushLabel,
    String pushBase = '',
  }) async {
    final endpoint = wep.trim();
    if (endpoint.isEmpty) {
      return;
    }

    await client.send(
      endpoint: endpoint,
      operationKey: Uop.engagement,
      variables: <String, String>{
        Upk.pushLabel: pushLabel,
        Upk.pushBase: pushBase,
      },
    );
  }
}
