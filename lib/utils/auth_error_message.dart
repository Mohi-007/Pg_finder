import 'package:firebase_auth/firebase_auth.dart';

String authErrorMessage(Object error) {
  if (error is FirebaseAuthException) {
    final message = error.message ?? '';
    if (message.contains('CONFIGURATION_NOT_FOUND') ||
        error.code == 'operation-not-allowed') {
      return 'Firebase Authentication is not enabled for this project. In Firebase Console, open Authentication, select Get started, then enable Email/Password under Sign-in method. Retry after saving; you do not need to reinstall the app.';
    }

    return message.isNotEmpty ? message : error.code;
  }

  return error.toString().replaceAll('Exception: ', '');
}
