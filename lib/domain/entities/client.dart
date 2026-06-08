import 'package:freezed_annotation/freezed_annotation.dart';

part 'client.freezed.dart';
part 'client.g.dart';

@freezed
abstract class Client with _$Client {
  const Client._();

  const factory Client({
    required String id,
    required String name,
    String? phone,
    String? address,
    String? notes,
    required String createdBy,
    required DateTime createdAt,
    required DateTime updatedAt,
    @Default(false) bool isSynced,
    DateTime? deletedAt,
  }) = _Client;

  factory Client.fromJson(Map<String, dynamic> json) => _$ClientFromJson(json);

  bool get isDeleted => deletedAt != null;
}
