import 'package:isar/isar.dart';
part 'secure_payload.g.dart';

/// Contains ciphertext only, including all IDs, labels, values and draft data.
@collection
class SecurePayload {
  Id id = 1;
  late String envelope;
}
