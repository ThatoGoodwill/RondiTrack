import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/client.dart';
import '../../../core/network/failure_mapper.dart';

class PayoutWriteRepository {
  const PayoutWriteRepository(this.dio);
  final Dio dio;

  /// The API chooses the next recipient, amount, and final cycle state.
  Future<void> processNext(String stokvelId, String cycleId) async {
    try {
      await dio.post<dynamic>(
        '/api/v1/stokvels/${Uri.encodeComponent(stokvelId)}'
        '/cycles/${Uri.encodeComponent(cycleId)}/payout',
      );
    } on Object catch (error) {
      throw mapFailure(error);
    }
  }
}

final payoutWriteRepositoryProvider = Provider<PayoutWriteRepository>(
  (ref) => PayoutWriteRepository(ref.watch(dioProvider)));
