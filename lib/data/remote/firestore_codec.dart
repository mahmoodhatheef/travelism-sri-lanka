/// Converts between normal Dart maps and the Firestore REST "typed value"
/// format.
///
/// Firestore's REST API does not accept plain JSON. Every value must say
/// its type, for example:
///   Dart:      {'title': 'Ella trip', 'travellers': 2}
///   Firestore: {'title': {'stringValue': 'Ella trip'},
///               'travellers': {'integerValue': '2'}}
class FirestoreCodec {
  FirestoreCodec._();

  /// Dart map -> Firestore `fields` object.
  static Map<String, dynamic> encodeFields(Map<String, dynamic> data) =>
      data.map((key, value) => MapEntry(key, encodeValue(value)));

  /// Firestore `fields` object -> Dart map.
  static Map<String, dynamic> decodeFields(Map<String, dynamic>? fields) {
    if (fields == null) return {};
    return fields.map(
      (key, value) => MapEntry(key, decodeValue(value as Map<String, dynamic>)),
    );
  }

  static Map<String, dynamic> encodeValue(Object? value) {
    if (value == null) return {'nullValue': null};
    if (value is bool) return {'booleanValue': value};
    // integerValue is sent as text because JSON numbers cannot hold every
    // 64-bit integer exactly.
    if (value is int) return {'integerValue': value.toString()};
    if (value is double) return {'doubleValue': value};
    if (value is String) return {'stringValue': value};
    if (value is DateTime) {
      return {'timestampValue': value.toUtc().toIso8601String()};
    }
    if (value is List) {
      return {
        'arrayValue': {'values': value.map(encodeValue).toList()},
      };
    }
    if (value is Map) {
      return {
        'mapValue': {
          'fields': value.map(
            (key, item) => MapEntry(key.toString(), encodeValue(item)),
          ),
        },
      };
    }
    throw ArgumentError(
        'Unsupported Firestore value type: ${value.runtimeType}');
  }

  static Object? decodeValue(Map<String, dynamic> value) {
    if (value.containsKey('stringValue')) return value['stringValue'] as String;
    if (value.containsKey('integerValue')) {
      return int.parse(value['integerValue'].toString());
    }
    if (value.containsKey('doubleValue')) {
      return (value['doubleValue'] as num).toDouble();
    }
    if (value.containsKey('booleanValue')) return value['booleanValue'] as bool;
    if (value.containsKey('timestampValue')) {
      return value['timestampValue'] as String;
    }
    if (value.containsKey('arrayValue')) {
      final array = value['arrayValue'] as Map<String, dynamic>? ?? const {};
      final values = array['values'] as List<dynamic>? ?? const [];
      return values
          .map((item) => decodeValue(item as Map<String, dynamic>))
          .toList();
    }
    if (value.containsKey('mapValue')) {
      final map = value['mapValue'] as Map<String, dynamic>? ?? const {};
      return decodeFields(map['fields'] as Map<String, dynamic>?);
    }
    return null; // nullValue or a type we do not use
  }
}
