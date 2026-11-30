import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/client.dart';
import '../../../core/network/failure_mapper.dart';

class InvitePreview {
  const InvitePreview({required this.stokvelId,
    required this.name, required this.rules,
    required this.memberCount, required this.maxMembers});
  final String stokvelId;
  final String name;
  final String rules;
  final int memberCount;
  final int maxMembers;
}

class InviteRepository {
  const InviteRepository(this.dio);
  final Dio dio;

  Future<InvitePreview> preview(String code) async {
    try {
      final response = await dio.get<dynamic>(
        '/api/v1/invites/${Uri.encodeComponent(code)}');
      final body = Map<String, dynamic>.from(response.data as Map);
      return InvitePreview(
        stokvelId: body['stokvelId'] as String,
        name: body['name'] as String,
        rules: body['rules'] as String,
        memberCount: body['memberCount'] as int,
        maxMembers: body['maxMembers'] as int);
    } on Object catch (error) {
      throw mapFailure(error);
    }
  }

  Future<String> join(String code) async {
    try {
      final response = await dio.post<dynamic>(
        '/api/v1/invites/${Uri.encodeComponent(code)}/join');
      final body = Map<String, dynamic>.from(response.data as Map);
      return body['stokvelId'] as String;
    } on Object catch (error) {
      throw mapFailure(error);
    }
  }
}

final inviteRepositoryProvider = Provider<InviteRepository>(
  (ref) => InviteRepository(ref.watch(dioProvider)));
