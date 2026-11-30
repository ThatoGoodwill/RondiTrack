import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/auth_api.dart';

Future<void> signInWithApi(WidgetRef ref, String email, String password,
    {required String persona}) =>
    signInThroughApi(ref, email, password, persona: persona);
