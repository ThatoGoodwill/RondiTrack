import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/client.dart';
import '../../../core/network/failure_mapper.dart';

class StokvelCreator {
  const StokvelCreator(this.dio);
  final Dio dio;

  Future<String> create({
    required String name,
    required int contributionCents,
    required String frequency,
    required int maxMembers,
  }) async {
    final whole = contributionCents ~/ 100;
    final fractional = (contributionCents % 100).toString().padLeft(2, '0');
    // Decimal number written as JSON digits, never a double in money code.
    final body = '{"name":${jsonEncode(name)},'
      '"contributionAmount":$whole.$fractional,'
      '"frequency":${jsonEncode(frequency)},'
      '"maxMembers":$maxMembers}';
    try {
      final response = await dio.post<dynamic>('/api/v1/stokvels',
        data: body, options: Options(contentType: 'application/json'));
      return (response.data as Map)['id'] as String;
    } on Object catch (error) {
      throw mapFailure(error);
    }
  }
}

final stokvelCreatorProvider = Provider<StokvelCreator>(
  (ref) => StokvelCreator(ref.watch(dioProvider)));
