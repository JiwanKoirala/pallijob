import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'student_cv.dart';

abstract interface class StudentCvService {
  Future<StudentCv?> load();
  Future<void> save(StudentCv cv);
  Future<void> delete();
}

class FirestoreStudentCvService implements StudentCvService {
  // Pin this editor's service to the account that first opens it.
  late final String? _uid = FirebaseAuth.instance.currentUser?.uid;

  DocumentReference<Map<String, dynamic>> _reference() {
    final uid = _uid;
    if (uid == null || FirebaseAuth.instance.currentUser?.uid != uid) {
      throw StateError('Your session changed. Reopen My CV after signing in.');
    }
    return savedStudentCvReference(FirebaseFirestore.instance, uid);
  }

  @override
  Future<StudentCv?> load() async {
    final snapshot = await _reference().get();
    _reference(); // Check that the account stayed the same during the read.
    final data = snapshot.data();
    return data == null ? null : StudentCv.fromMap(data);
  }

  @override
  Future<void> save(StudentCv cv) async => _reference().set(cv.toMap());

  @override
  Future<void> delete() async => _reference().delete();
}

DocumentReference<Map<String, dynamic>> savedStudentCvReference(
  FirebaseFirestore firestore,
  String uid,
) => firestore
    .collection('users')
    .doc(uid)
    .collection('studentCv')
    .doc('current');
