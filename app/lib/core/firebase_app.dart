import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 알림과 이용 통계가 함께 쓰는 Firebase. 처음 읽을 때 한 번만 시작한다.
final firebaseAppProvider = Provider<Future<FirebaseApp>>((_) => Firebase.initializeApp());
