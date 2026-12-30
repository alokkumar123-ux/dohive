import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/job_model.dart';
import '../models/work_interest.dart';

class WorkFlowException implements Exception {
  const WorkFlowException(this.message);

  final String message;
}

class WorkService {
  WorkService(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _assignments =>
      _firestore.collection('workAssignments');

  CollectionReference<Map<String, dynamic>> get _interests =>
      _firestore.collection('workInterests');

  Stream<Map<String, WorkStatus>> watchStatuses() {
    return _assignments.snapshots().map(
      (snapshot) => {
        for (final doc in snapshot.docs)
          doc.id: WorkStatus.fromValue(doc.data()['status']),
      },
    );
  }

  Stream<List<WorkInterest>> watchInterests(String field, String uid) {
    return _interests.where(field, isEqualTo: uid).snapshots().map((snapshot) {
      // Sort in the client so each participant query uses a single-field index.
      final docs = snapshot.docs.toList()
        ..sort((a, b) {
          final aTime = a.data()['createdAt'] as Timestamp?;
          final bTime = b.data()['createdAt'] as Timestamp?;
          return (bTime?.millisecondsSinceEpoch ?? 0).compareTo(
            aTime?.millisecondsSinceEpoch ?? 0,
          );
        });
      return docs.map((doc) => WorkInterest.fromMap(doc.data())).toList();
    });
  }

  DocumentReference<Map<String, dynamic>> _interest(String jobId, String uid) =>
      _interests.doc('${jobId}__$uid');

  Future<JobModel> _readWork(Transaction transaction, String jobId) async {
    final snapshot = await transaction.get(
      _firestore.collection('jobs').doc(jobId),
    );
    final data = snapshot.data();
    if (data == null) {
      throw const WorkFlowException(
        'This work listing is no longer available.',
      );
    }
    final job = JobModel.fromMap(data, jobId);
    if (!job.isWorkPost) {
      throw const WorkFlowException(
        'This listing does not accept work requests.',
      );
    }
    return job;
  }

  Future<void> expressInterest(String jobId, String uid, String name) {
    return _firestore.runTransaction((transaction) async {
      final job = await _readWork(transaction, jobId);
      if (job.postedByUserId == uid) {
        throw const WorkFlowException('You posted this work.');
      }
      final reference = _interest(jobId, uid);
      final existing = await transaction.get(reference);
      if (existing.exists) return;
      if (!job.isListingOpen) {
        throw const WorkFlowException('This work listing is closed.');
      }
      final assignment = await transaction.get(_assignments.doc(jobId));
      if (assignment.exists) {
        throw const WorkFlowException('A worker has already been selected.');
      }
      transaction.set(reference, {
        'jobId': jobId,
        'jobTitle': job.title,
        'posterId': job.postedByUserId,
        'workerId': uid,
        'workerName': name,
        'selected': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> selectWorker(String jobId, String posterId, String workerId) {
    return _firestore.runTransaction((transaction) async {
      final job = await _readWork(transaction, jobId);
      if (job.postedByUserId != posterId) {
        throw const WorkFlowException('Only the poster can select a worker.');
      }
      final assignmentRef = _assignments.doc(jobId);
      final assignment = await transaction.get(assignmentRef);
      final interestRef = _interest(jobId, workerId);
      final interest = await transaction.get(interestRef);
      if (!interest.exists) {
        throw const WorkFlowException(
          'This worker has not expressed interest.',
        );
      }
      if (assignment.exists) {
        if (interest.data()?['selected'] == true) return;
        throw const WorkFlowException('A worker has already been selected.');
      }
      if (!job.isListingOpen) {
        throw const WorkFlowException('Reopen this listing before selecting a worker.');
      }
      transaction.set(assignmentRef, {'status': WorkStatus.assigned.name});
      transaction.set(assignmentRef.collection('selection').doc('worker'), {
        'interestId': interestRef.id,
      });
      transaction.update(interestRef, {'selected': true});
    });
  }

  Future<void> completeWork(String jobId, String posterId) {
    return _firestore.runTransaction((transaction) async {
      final job = await _readWork(transaction, jobId);
      if (job.postedByUserId != posterId) {
        throw const WorkFlowException(
          'Only the poster can mark work completed.',
        );
      }
      final reference = _assignments.doc(jobId);
      final assignment = await transaction.get(reference);
      if (!assignment.exists) {
        throw const WorkFlowException(
          'Select a worker before marking work completed.',
        );
      }
      if (assignment.data()?['status'] == WorkStatus.completed.name) return;
      transaction.update(reference, {'status': WorkStatus.completed.name});
    });
  }

  Future<void> deleteOpenWork(String jobId) {
    return _firestore.runTransaction((transaction) async {
      final assignment = await transaction.get(_assignments.doc(jobId));
      if (assignment.exists) {
        throw const WorkFlowException(
          'Keep this listing so both people can track the work.',
        );
      }
      transaction.delete(_firestore.collection('jobs').doc(jobId));
    });
  }
}
