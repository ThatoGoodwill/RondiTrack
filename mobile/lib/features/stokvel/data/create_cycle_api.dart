import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/client.dart';
import '../../../core/network/failure_mapper.dart';

class CycleCreator {
  const CycleCreator(this.dio);
  final Dio dio;

  Future<String> create({
    required String stokvelId,
    required String label,
    required int targetCents,
    String? endsOn,
  }) async {
    final whole = targetCents ~/ 100;
    final fraction = (targetCents % 100).toString().padLeft(2, '0');
    final body = '{"label":${jsonEncode(label)},'
      '"targetAmount":$whole.$fraction,'
      '"endsOn":${endsOn == null ? 'null' : jsonEncode(endsOn)}}';
    try {
      final response = await dio.post<dynamic>(
        '/api/v1/stokvels/${Uri.encodeComponent(stokvelId)}/cycles',
        data: body, options: Options(contentType: 'application/json'));
      return (response.data as Map)['id'] as String;
    } on Object catch (error) {
      throw mapFailure(error);
    }
  }
}

final cycleCreatorProvider = Provider<CycleCreator>(
  (ref) => CycleCreator(ref.watch(dioProvider)));
