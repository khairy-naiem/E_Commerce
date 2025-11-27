
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, TargetPlatform;



class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {

    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;

      case TargetPlatform.windows:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for windows - '
              'you can reconfigure this by running the FlutterFire CLI again.',
        );
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for linux - '
              'you can reconfigure this by running the FlutterFire CLI again.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }



  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDsRXeRjs_KGeBGx5JP_0lZPgAIUn-DptA',
    appId: '1:883608523448:android:90da743c435794d09f5a4d',
    messagingSenderId: '883608523448',
    projectId: 'socialapp-2172a',
    storageBucket: 'socialapp-2172a.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyDk0R7p_4KAul3e-GYAfax-MaSu5nHRH5M',
    appId: '1:883608523448:ios:3fa9b1d9f4c0ab7b9f5a4d',
    messagingSenderId: '883608523448',
    projectId: 'socialapp-2172a',
    storageBucket: 'socialapp-2172a.firebasestorage.app',
    iosBundleId: 'com.example.day4',
  );


}