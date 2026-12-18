import 'package:local_auth/local_auth.dart';

class FingerprintService {
  final auth = LocalAuthentication();

  Future<bool> authenticate() async {
    return await auth.authenticate(
      localizedReason: 'Verify identity',
      options: const AuthenticationOptions(biometricOnly: true),
    );
  }
}
