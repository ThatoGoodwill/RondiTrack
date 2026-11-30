import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ronditrack_mobile/features/invites/data/invite_repository.dart';

void main() {
  test('invite preview uses the exact signed-in code in the API route', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid'));
    dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      expect(options.path, '/api/v1/invites/ABC123');
      handler.resolve(Response<dynamic>(requestOptions: options,
        statusCode: 200, data: {
          'stokvelId':'11111111-1111-4111-8111-111111111111',
          'name':'Test Circle', 'rules':'Test rules',
          'memberCount':2, 'maxMembers':10,
        }));
    }));
    final invite = await InviteRepository(dio).preview('ABC123');
    expect(invite.name, 'Test Circle');
  });
}
