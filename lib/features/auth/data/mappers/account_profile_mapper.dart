import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:nutriai/features/auth/domain/entities/account_profile.dart';

/// Maps a Firestore `users/{uid}` document into the domain profile entity.
AccountProfile accountProfileFromFirestore(
  Map<String, dynamic> data,
  String documentId,
) {
  return AccountProfile(
    uid: documentId,
    email: _stringValue(data['email']),
    displayName: _stringValue(data['displayName']),
    createdAt: _dateValue(data['createdAt']),
  );
}

/// Builds the Firestore payload for a new profile document.
Map<String, Object?> newAccountProfilePayload({
  required String uid,
  required String email,
  required String displayName,
}) {
  return <String, Object?>{
    'uid': uid,
    'email': email,
    'displayName': displayName,
    'createdAt': FieldValue.serverTimestamp(),
  };
}

String _stringValue(Object? value) => value is String ? value.trim() : '';

DateTime? _dateValue(Object? value) {
  if (value is Timestamp) {
    return value.toDate();
  }
  if (value is DateTime) {
    return value;
  }
  return null;
}
