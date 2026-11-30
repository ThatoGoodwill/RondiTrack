import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/client.dart';
import '../../../core/network/failure_mapper.dart';

class CreateStokvelRepository {
  const CreateStokvelRepository(this.dio);
  final Dio dio;

  Future<String> create({
    required String name,
    required int amountCents,
    required String frequency,
    required int maxMembers,
  }) async {
    try {
      final response = await dio.post<dynamic>('/api/v1/stokvels',
        data: {
          'name': name,
          'contributionAmount': amountCents / 100,
          'frequency': frequency,
          'maxMembers': maxMembers,
        });
      final body = Map<String, dynamic>.from(response.data as Map);
      return body['id'] as String;
    } on Object catch (error) {
      throw mapFailure(error);
    }
  }
}

final createStokvelRepositoryProvider = Provider<CreateStokvelRepository>(
  (ref) => CreateStokvelRepository(ref.watch(dioProvider)));
