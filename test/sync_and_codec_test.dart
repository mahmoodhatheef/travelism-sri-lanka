import 'package:flutter_test/flutter_test.dart';
import 'package:travelmate/data/local/sync_queue_dao.dart';
import 'package:travelmate/data/remote/firestore_codec.dart';
import 'package:travelmate/services/sync_service.dart';

import 'test_helpers.dart';

void main() {
  group('Sync queue merging (no duplicate operations)', () {
    test('first change is queued as-is', () {
      expect(SyncOps.merge(null, SyncOps.create), SyncOps.create);
      expect(SyncOps.merge(null, SyncOps.delete), SyncOps.delete);
    });

    test('edits of an unsynced new record stay a create', () {
      expect(SyncOps.merge(SyncOps.create, SyncOps.update), SyncOps.create);
    });

    test('creating then deleting offline cancels out', () {
      expect(SyncOps.merge(SyncOps.create, SyncOps.delete), isNull);
    });

    test('update followed by delete becomes delete', () {
      expect(SyncOps.merge(SyncOps.update, SyncOps.delete), SyncOps.delete);
    });

    test('re-adding a deleted record becomes an update', () {
      expect(SyncOps.merge(SyncOps.delete, SyncOps.create), SyncOps.update);
    });
  });

  group('Conflict rule (last write wins)', () {
    test('newer server copy wins', () {
      expect(SyncService.serverWins(localUpdatedAt: 100, serverUpdatedAt: 200),
          isTrue);
    });

    test('newer or equal phone copy wins', () {
      expect(SyncService.serverWins(localUpdatedAt: 300, serverUpdatedAt: 200),
          isFalse);
      expect(SyncService.serverWins(localUpdatedAt: 200, serverUpdatedAt: 200),
          isFalse);
    });
  });

  group('Firestore REST codec', () {
    test('encodes typed values', () {
      final fields = FirestoreCodec.encodeFields({
        'title': 'Ella',
        'travellers': 2,
        'budget': 1500.5,
        'paid': true,
        'missing': null,
      });
      expect(fields['title'], {'stringValue': 'Ella'});
      expect(fields['travellers'], {'integerValue': '2'});
      expect(fields['budget'], {'doubleValue': 1500.5});
      expect(fields['paid'], {'booleanValue': true});
      expect(fields['missing'], {'nullValue': null});
    });

    test('a full trip survives encode + decode unchanged', () {
      final json = sampleTrip().toJson();
      final decoded =
          FirestoreCodec.decodeFields(FirestoreCodec.encodeFields(json));
      expect(decoded, json);
    });

    test('empty arrays and maps decode safely', () {
      final decoded = FirestoreCodec.decodeFields({
        'list': {'arrayValue': <String, dynamic>{}},
        'map': {'mapValue': <String, dynamic>{}},
      });
      expect(decoded['list'], isEmpty);
      expect(decoded['map'], isEmpty);
    });
  });
}
