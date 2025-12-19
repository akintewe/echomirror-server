/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:serverpod_client/serverpod_client.dart' as _i1;
import 'greeting.dart' as _i2;
import 'log_entry.dart' as _i3;
import 'mood_pin.dart' as _i4;
import 'video_post.dart' as _i5;
import 'package:echomirror_server_client/src/protocol/mood_pin.dart' as _i6;
import 'package:echomirror_server_client/src/protocol/video_post.dart' as _i7;
import 'package:echomirror_server_client/src/protocol/log_entry.dart' as _i8;
import 'package:serverpod_auth_idp_client/serverpod_auth_idp_client.dart'
    as _i9;
import 'package:serverpod_auth_core_client/serverpod_auth_core_client.dart'
    as _i10;
export 'greeting.dart';
export 'log_entry.dart';
export 'mood_pin.dart';
export 'video_post.dart';
export 'client.dart';

class Protocol extends _i1.SerializationManager {
  Protocol._();

  factory Protocol() => _instance;

  static final Protocol _instance = Protocol._();

  static String? getClassNameFromObjectJson(dynamic data) {
    if (data is! Map) return null;
    final className = data['__className__'] as String?;
    return className;
  }

  @override
  T deserialize<T>(
    dynamic data, [
    Type? t,
  ]) {
    t ??= T;

    final dataClassName = getClassNameFromObjectJson(data);
    if (dataClassName != null && dataClassName != getClassNameForType(t)) {
      try {
        return deserializeByClassName({
          'className': dataClassName,
          'data': data,
        });
      } on FormatException catch (_) {
        // If the className is not recognized (e.g., older client receiving
        // data with a new subtype), fall back to deserializing without the
        // className, using the expected type T.
      }
    }

    if (t == _i2.Greeting) {
      return _i2.Greeting.fromJson(data) as T;
    }
    if (t == _i3.LogEntry) {
      return _i3.LogEntry.fromJson(data) as T;
    }
    if (t == _i4.MoodPin) {
      return _i4.MoodPin.fromJson(data) as T;
    }
    if (t == _i5.VideoPost) {
      return _i5.VideoPost.fromJson(data) as T;
    }
    if (t == _i1.getType<_i2.Greeting?>()) {
      return (data != null ? _i2.Greeting.fromJson(data) : null) as T;
    }
    if (t == _i1.getType<_i3.LogEntry?>()) {
      return (data != null ? _i3.LogEntry.fromJson(data) : null) as T;
    }
    if (t == _i1.getType<_i4.MoodPin?>()) {
      return (data != null ? _i4.MoodPin.fromJson(data) : null) as T;
    }
    if (t == _i1.getType<_i5.VideoPost?>()) {
      return (data != null ? _i5.VideoPost.fromJson(data) : null) as T;
    }
    if (t == List<String>) {
      return (data as List).map((e) => deserialize<String>(e)).toList() as T;
    }
    if (t == List<_i6.MoodPin>) {
      return (data as List).map((e) => deserialize<_i6.MoodPin>(e)).toList()
          as T;
    }
    if (t == List<_i7.VideoPost>) {
      return (data as List).map((e) => deserialize<_i7.VideoPost>(e)).toList()
          as T;
    }
    if (t == Map<String, int>) {
      return (data as Map).map(
            (k, v) => MapEntry(deserialize<String>(k), deserialize<int>(v)),
          )
          as T;
    }
    if (t == List<String>) {
      return (data as List).map((e) => deserialize<String>(e)).toList() as T;
    }
    if (t == List<_i8.LogEntry>) {
      return (data as List).map((e) => deserialize<_i8.LogEntry>(e)).toList()
          as T;
    }
    try {
      return _i9.Protocol().deserialize<T>(data, t);
    } on _i1.DeserializationTypeNotFoundException catch (_) {}
    try {
      return _i10.Protocol().deserialize<T>(data, t);
    } on _i1.DeserializationTypeNotFoundException catch (_) {}
    return super.deserialize<T>(data, t);
  }

  static String? getClassNameForType(Type type) {
    return switch (type) {
      _i2.Greeting => 'Greeting',
      _i3.LogEntry => 'LogEntry',
      _i4.MoodPin => 'MoodPin',
      _i5.VideoPost => 'VideoPost',
      _ => null,
    };
  }

  @override
  String? getClassNameForObject(Object? data) {
    String? className = super.getClassNameForObject(data);
    if (className != null) return className;

    if (data is Map<String, dynamic> && data['__className__'] is String) {
      return (data['__className__'] as String).replaceFirst(
        'echomirror_server.',
        '',
      );
    }

    switch (data) {
      case _i2.Greeting():
        return 'Greeting';
      case _i3.LogEntry():
        return 'LogEntry';
      case _i4.MoodPin():
        return 'MoodPin';
      case _i5.VideoPost():
        return 'VideoPost';
    }
    className = _i9.Protocol().getClassNameForObject(data);
    if (className != null) {
      return 'serverpod_auth_idp.$className';
    }
    className = _i10.Protocol().getClassNameForObject(data);
    if (className != null) {
      return 'serverpod_auth_core.$className';
    }
    if (data is List<_i6.MoodPin>) {
      return 'List<MoodPin>';
    }
    return null;
  }

  @override
  dynamic deserializeByClassName(Map<String, dynamic> data) {
    var dataClassName = data['className'];
    if (dataClassName is! String) {
      return super.deserializeByClassName(data);
    }
    if (dataClassName == 'Greeting') {
      return deserialize<_i2.Greeting>(data['data']);
    }
    if (dataClassName == 'LogEntry') {
      return deserialize<_i3.LogEntry>(data['data']);
    }
    if (dataClassName == 'MoodPin') {
      return deserialize<_i4.MoodPin>(data['data']);
    }
    if (dataClassName == 'VideoPost') {
      return deserialize<_i5.VideoPost>(data['data']);
    }
    if (dataClassName.startsWith('serverpod_auth_idp.')) {
      data['className'] = dataClassName.substring(19);
      return _i9.Protocol().deserializeByClassName(data);
    }
    if (dataClassName.startsWith('serverpod_auth_core.')) {
      data['className'] = dataClassName.substring(20);
      return _i10.Protocol().deserializeByClassName(data);
    }
    if (dataClassName == 'List<MoodPin>') {
      return deserialize<List<_i6.MoodPin>>(data['data']);
    }
    return super.deserializeByClassName(data);
  }
}
