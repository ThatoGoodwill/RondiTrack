import 'package:dio/dio.dart';
import '../../../core/network/failure_mapper.dart';

class MemberProfile {
  const MemberProfile({required this.id, required this.name,
    required this.email});
  final String id;
  final String name;
  final String email;
}

class ProfileRepository {
  const ProfileRepository(this.dio);
  final Dio dio;

  Future<MemberProfile> load() async {
    try {
      final response = await dio.get<dynamic>('/api/v1/me');
      final data = Map<String, dynamic>.from(response.data as Map);
      return MemberProfile(
        id: data['id'] as String,
        name: '${data['firstName']} ${data['lastName']}',
        email: data['email'] as String);
    } on Object catch (error) {
      throw mapFailure(error);
    }
  }
}
