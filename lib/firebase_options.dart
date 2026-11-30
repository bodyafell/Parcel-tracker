import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for ios - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      case TargetPlatform.macOS:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for macos - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      case TargetPlatform.windows:
        return windows;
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

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyClhmqMCYIzG_JZYL1cP6ckyWESZPhXG6E',
    appId: '1:592082258528:web:9637b1ee614c9aff2dd105',
    messagingSenderId: '592082258528',
    projectId: 'deposylka',
    authDomain: 'deposylka.firebaseapp.com',
    storageBucket: 'deposylka.firebasestorage.app',
    measurementId: 'G-1W5HPV4D1J',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDP3fY2bZY2MxqQuJupHQdJqgxA0yoiCTM',
    appId: '1:592082258528:android:719b3d29abc32ef22dd105',
    messagingSenderId: '592082258528',
    projectId: 'deposylka',
    storageBucket: 'deposylka.firebasestorage.app',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyClhmqMCYIzG_JZYL1cP6ckyWESZPhXG6E',
    appId: '1:592082258528:web:625b7499d59450992dd105',
    messagingSenderId: '592082258528',
    projectId: 'deposylka',
    authDomain: 'deposylka.firebaseapp.com',
    storageBucket: 'deposylka.firebasestorage.app',
    measurementId: 'G-75HSWTZPDX',
  );
}
