import 'package:cloud_firestore/cloud_firestore.dart';

import 'exceptions/firestore_exception.dart';

/// Converts Firestore document data into a typed model.
///
/// The document id is provided separately because it is not stored in the
/// document data by default.
typedef FirestoreFromJson<T> =
    T Function(Map<String, dynamic> data, String documentId);

/// Converts a typed model into Firestore document data.
typedef FirestoreToJson<T> = Map<String, dynamic> Function(T data);

/// A Firestore query being refined by a [FirestoreQueryBuilder].
///
/// The wrapper exposes the query modifiers used by feature code while keeping
/// query construction testable without a real Firestore client.
abstract interface class FirestoreQuery {
  FirestoreQuery where(
    Object field, {
    Object? isEqualTo,
    Object? isNotEqualTo,
    Object? isLessThan,
    Object? isLessThanOrEqualTo,
    Object? isGreaterThan,
    Object? isGreaterThanOrEqualTo,
    Object? arrayContains,
    Iterable<Object?>? arrayContainsAny,
    Iterable<Object?>? whereIn,
    Iterable<Object?>? whereNotIn,
    bool? isNull,
  });

  FirestoreQuery orderBy(Object field, {bool descending = false});

  FirestoreQuery startAfter(Iterable<Object?> values);

  FirestoreQuery limit(int limit);
}

class _FirestoreQuery implements FirestoreQuery {
  const _FirestoreQuery(this._query);

  final Query<Map<String, dynamic>> _query;

  @override
  FirestoreQuery where(
    Object field, {
    Object? isEqualTo,
    Object? isNotEqualTo,
    Object? isLessThan,
    Object? isLessThanOrEqualTo,
    Object? isGreaterThan,
    Object? isGreaterThanOrEqualTo,
    Object? arrayContains,
    Iterable<Object?>? arrayContainsAny,
    Iterable<Object?>? whereIn,
    Iterable<Object?>? whereNotIn,
    bool? isNull,
  }) {
    return _FirestoreQuery(
      _query.where(
        field,
        isEqualTo: isEqualTo,
        isNotEqualTo: isNotEqualTo,
        isLessThan: isLessThan,
        isLessThanOrEqualTo: isLessThanOrEqualTo,
        isGreaterThan: isGreaterThan,
        isGreaterThanOrEqualTo: isGreaterThanOrEqualTo,
        arrayContains: arrayContains,
        arrayContainsAny: arrayContainsAny,
        whereIn: whereIn,
        whereNotIn: whereNotIn,
        isNull: isNull,
      ),
    );
  }

  @override
  FirestoreQuery orderBy(Object field, {bool descending = false}) {
    return _FirestoreQuery(_query.orderBy(field, descending: descending));
  }

  @override
  FirestoreQuery startAfter(Iterable<Object?> values) {
    return _FirestoreQuery(_query.startAfter(values));
  }

  @override
  FirestoreQuery limit(int limit) {
    return _FirestoreQuery(_query.limit(limit));
  }
}

/// Refines a collection before a read or real-time listener is started.
///
/// Use this to add filters, ordering, limits, or cursor positions while
/// keeping the service independent of any feature-specific query shape.
typedef FirestoreQueryBuilder = FirestoreQuery Function(FirestoreQuery query);

/// Reusable wrapper around Cloud Firestore.
///
/// The service supports typed document and collection operations as well as
/// real-time listeners. Conversion between Firestore data and domain models is
/// supplied by the caller, so no feature-specific Firestore types leak into the
/// rest of the app.
///
/// Firebase must be initialized by the application bootstrap before any method
/// that talks to the SDK is used. The underlying [FirebaseFirestore] instance is
/// resolved lazily, so merely constructing the service does not require an
/// initialized Firebase app. Tests can inject a prepared [FirebaseFirestore]
/// instance instead.
class FirestoreService {
  FirestoreService({FirebaseFirestore? firestore}) : _firestore = firestore;

  final FirebaseFirestore? _firestore;

  FirebaseFirestore get _database => _firestore ?? FirebaseFirestore.instance;

  /// Creates a document and returns its id.
  ///
  /// When [documentId] is omitted, Firestore generates an id. When an id is
  /// provided and the document already exists, its contents are overwritten.
  ///
  /// Throws a [FirestoreException] when the write cannot be completed.
  Future<String> createDocument<T>({
    required String collection,
    String? documentId,
    required T data,
    required FirestoreToJson<T> toJson,
  }) async {
    final payload = toJson(data);

    try {
      final collectionReference = _database.collection(collection);

      if (documentId == null) {
        final reference = await collectionReference.add(payload);

        return reference.id;
      }

      await collectionReference.doc(documentId).set(payload);

      return documentId;
    } on FirebaseException catch (error) {
      throw FirestoreException.fromCode(error.code);
    }
  }

  /// Reads a single document and maps it to a typed model.
  ///
  /// Returns `null` when the document does not exist. Throws a
  /// [FirestoreException] when the read cannot be completed.
  Future<T?> getDocument<T>({
    required String collection,
    required String documentId,
    required FirestoreFromJson<T> fromJson,
  }) async {
    try {
      final snapshot = await _database
          .collection(collection)
          .doc(documentId)
          .get();
      final data = snapshot.data();

      if (data == null) {
        return null;
      }

      return fromJson(data, snapshot.id);
    } on FirebaseException catch (error) {
      throw FirestoreException.fromCode(error.code);
    }
  }

  /// Updates fields on an existing document.
  ///
  /// [data] is merged into the existing document, so only the supplied fields
  /// are changed. The update fails if the document does not exist.
  ///
  /// Throws a [FirestoreException] when the update cannot be completed.
  Future<void> updateDocument({
    required String collection,
    required String documentId,
    required Map<String, Object?> data,
  }) async {
    try {
      await _database.collection(collection).doc(documentId).update(data);
    } on FirebaseException catch (error) {
      throw FirestoreException.fromCode(error.code);
    }
  }

  /// Writes [data] while preserving fields that are not supplied.
  ///
  /// Unlike [updateDocument], this succeeds when the document does not exist.
  /// Callers are responsible for supplying any fields required by security
  /// rules when provisioning a new document.
  ///
  /// Throws a [FirestoreException] when the write cannot be completed.
  Future<void> mergeDocument({
    required String collection,
    required String documentId,
    required Map<String, Object?> data,
  }) async {
    try {
      await _database
          .collection(collection)
          .doc(documentId)
          .set(data, SetOptions(merge: true));
    } on FirebaseException catch (error) {
      throw FirestoreException.fromCode(error.code);
    }
  }

  /// Deletes a document.
  ///
  /// Deleting a document that does not exist is treated as a successful
  /// no-op by Firestore. Throws a [FirestoreException] when the delete cannot
  /// be completed.
  Future<void> deleteDocument({
    required String collection,
    required String documentId,
  }) async {
    try {
      await _database.collection(collection).doc(documentId).delete();
    } on FirebaseException catch (error) {
      throw FirestoreException.fromCode(error.code);
    }
  }

  /// Reads every document matching [queryBuilder] and maps each one.
  ///
  /// Pass [queryBuilder] to filter, order, or limit the collection. The
  /// returned list is unmodifiable and ordered by Firestore's query result.
  ///
  /// Throws a [FirestoreException] when the read cannot be completed.
  Future<List<T>> fetchCollection<T>({
    required String collection,
    required FirestoreFromJson<T> fromJson,
    FirestoreQueryBuilder? queryBuilder,
  }) async {
    try {
      final query = _buildQuery(collection, queryBuilder);
      final snapshot = await query.get();

      return snapshot.docs
          .map((document) => fromJson(document.data(), document.id))
          .toList(growable: false);
    } on FirebaseException catch (error) {
      throw FirestoreException.fromCode(error.code);
    }
  }

  /// Watches a single document in real time.
  ///
  /// Emits a value when the listener starts, then emits on every change. A
  /// `null` value means the document does not exist or has been deleted.
  ///
  /// Stream errors caused by Firestore are surfaced as [FirestoreException].
  Stream<T?> watchDocument<T>({
    required String collection,
    required String documentId,
    required FirestoreFromJson<T> fromJson,
    bool includeMetadataChanges = false,
  }) async* {
    try {
      final snapshots = _database
          .collection(collection)
          .doc(documentId)
          .snapshots(includeMetadataChanges: includeMetadataChanges);

      await for (final snapshot in snapshots) {
        final data = snapshot.data();

        yield data == null ? null : fromJson(data, snapshot.id);
      }
    } on FirebaseException catch (error) {
      throw FirestoreException.fromCode(error.code);
    }
  }

  /// Watches a collection in real time.
  ///
  /// Emits a result set when the listener starts, then emits a complete result
  /// set on every change. Pass [queryBuilder] to filter, order, or limit the
  /// collection.
  ///
  /// Stream errors caused by Firestore are surfaced as [FirestoreException].
  Stream<List<T>> watchCollection<T>({
    required String collection,
    required FirestoreFromJson<T> fromJson,
    FirestoreQueryBuilder? queryBuilder,
    bool includeMetadataChanges = false,
  }) async* {
    try {
      final query = _buildQuery(collection, queryBuilder);

      await for (final snapshot in query.snapshots(
        includeMetadataChanges: includeMetadataChanges,
      )) {
        yield snapshot.docs
            .map((document) => fromJson(document.data(), document.id))
            .toList(growable: false);
      }
    } on FirebaseException catch (error) {
      throw FirestoreException.fromCode(error.code);
    }
  }

  Query<Map<String, dynamic>> _buildQuery(
    String collection,
    FirestoreQueryBuilder? queryBuilder,
  ) {
    final collectionReference = _database.collection(collection);

    if (queryBuilder == null) {
      return collectionReference;
    }

    final query = queryBuilder(_FirestoreQuery(collectionReference));

    if (query is! _FirestoreQuery) {
      throw StateError(
        'A Firestore query builder must return the query it received.',
      );
    }

    return query._query;
  }
}
