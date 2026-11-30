import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/client.dart';
import '../../../core/network/failure_mapper.dart';

class CreateCycleRepository {
  const CreateCycleRepository(this.dio);
  final Dio dio;
  Future<void> create({
    required String stokvelId,
    required String label,
    required int amountCents,
    required String endsOn,
  }) async {
    try {
      await dio.post<dynamic>(
        '/api/v1/stokvels/${Uri.encodeComponent(stokvelId)}/cycles',
        data: {'label': label, 'targetAmount': amountCents / 100,
          'endsOn': endsOn});
    } on Object catch (error) {
      throw mapFailure(error);
    }
  }
}
final createCycleRepositoryProvider = Provider<CreateCycleRepository>(
  (ref) => CreateCycleRepository(ref.watch(dioProvider)));
