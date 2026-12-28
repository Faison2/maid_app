import 'dart:async';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/widgets.dart';

import '../models/application.dart';
import '../models/chat.dart';
import '../models/job.dart';
import '../models/user.dart';
import 'auth_gateway.dart';

export 'auth_gateway.dart' show AuthException;

/// Source of truth for the whole app, backed by Firebase.
///
/// Accounts live in Firebase Auth; profiles, jobs, applications, saved jobs
/// and chats live in Cloud Firestore:
///
///   users/{uid}                      profile (no password)
///   jobs/{jobId}                     posted jobs
///   applications/{appId}             a maid's application to a job
///   saved/{uid}                      { jobIds: [...] } bookmarks
///   photos/{uid}                     { image: JPEG bytes } profile photo
///   conversations/{employer_maid}    one thread per employer/maid pair
///   conversations/{id}/messages/{id} the messages of that thread
///
/// While someone is signed in, live listeners keep local copies of what they
/// may see, so every getter below stays synchronous and screens rebuild when
/// anything changes on the server. Writes update the local copy straight
/// away and are sent to Firestore in the background; Firestore keeps them
/// queued while the device is offline.
class AppState extends ChangeNotifier {
  AppState({AuthGateway? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuthGateway(),
      _db = firestore ?? FirebaseFirestore.instance;

  final AuthGateway _auth;
  final FirebaseFirestore _db;

  Map<String, AppUser> _users = {};
  List<Job> _jobs = [];
  List<JobApplication> _applications = [];
  List<Conversation> _conversations = [];
  Set<String> _savedJobIds = {};

  /// Message lists by conversation id. Conversations share these lists, so a
  /// thread object stays current when its messages change.
  final Map<String, List<Message>> _messages = {};

  final List<StreamSubscription<Object?>> _subs = [];
  final Map<String, StreamSubscription<Object?>> _messageSubs = {};
  final List<Future<void>> _pendingMessageLoads = [];

  AppUser? _currentUser;

  CollectionReference<Map<String, dynamic>> get _usersCol =>
      _db.collection('users');
  CollectionReference<Map<String, dynamic>> get _jobsCol =>
      _db.collection('jobs');
  CollectionReference<Map<String, dynamic>> get _appsCol =>
      _db.collection('applications');
  CollectionReference<Map<String, dynamic>> get _convsCol =>
      _db.collection('conversations');
  DocumentReference<Map<String, dynamic>> _savedDoc(String uid) =>
      _db.collection('saved').doc(uid);
  DocumentReference<Map<String, dynamic>> _photoDoc(String uid) =>
      _db.collection('photos').doc(uid);

  /// Loaded profile photos by `uid@version`, and loads in flight.
  final Map<String, Uint8List> _photos = {};
  final Set<String> _photoLoads = {};

  // ---------------------------------------------------------------- auth

  AppUser? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;

  /// Signed-in user, for screens that are only reachable after login.
  AppUser get me {
    final user = _currentUser;
    if (user == null) throw StateError('No signed-in user');
    return user;
  }

  /// Picks up an account that is still signed in on this device.
  /// Returns true when the user can skip the login screen.
  Future<bool> restoreSession() async {
    final uid = _auth.currentUid;
    if (uid == null) return false;
    try {
      final doc = await _usersCol.doc(uid).get();
      final data = doc.data();
      if (data == null) {
        await _auth.signOut();
        return false;
      }
      _currentUser = AppUser.fromMap(uid, data);
      await _startSession(uid);
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Could not restore session: $e');
      return false;
    }
  }

  Future<AppUser> logIn({
    required String email,
    required String password,
    required UserRole role,
  }) async {
    final address = email.trim();
    if (!address.contains('@')) {
      throw AuthException('Log in with the email address on your account.');
    }
    final uid = await _auth.signIn(email: address, password: password);

    final Map<String, dynamic>? data;
    try {
      data = (await _usersCol.doc(uid).get()).data();
    } on FirebaseException catch (e) {
      await _auth.signOut();
      throw AuthException(_serverMessage(e));
    }
    if (data == null) {
      await _auth.signOut();
      throw AuthException(
        'This account has no Maid Match profile. Please sign up again.',
      );
    }
    final user = AppUser.fromMap(uid, data);
    if (user.role != role) {
      await _auth.signOut();
      throw AuthException(
        'That account is registered as a ${user.role.label.toLowerCase()}. '
        'Switch the role above to continue.',
      );
    }
    _currentUser = user;
    await _startSession(uid);
    notifyListeners();
    return user;
  }

  Future<AppUser> signUp(AppUser draft) async {
    final email = draft.email.trim();
    final uid = await _auth.signUp(email: email, password: draft.password);
    final user = draft.copy(id: uid)
      ..email = email
      ..password = ''
      ..memberSince = DateTime.now();
    try {
      // Firestore only completes a write once the server confirms it, so
      // give up rather than spin forever when there is no connection.
      await _usersCol
          .doc(uid)
          .set(user.toMap())
          .timeout(const Duration(seconds: 20));
    } catch (e) {
      debugPrint('Saving the new profile failed: $e');
      // Undo the half-made account so the same email can sign up again.
      try {
        await _auth.deleteCurrentUser();
      } catch (_) {
        await _auth.signOut();
      }
      throw AuthException(
        e is FirebaseException
            ? _serverMessage(e)
            : 'Could not reach the server. Check your connection and try again.',
      );
    }
    _currentUser = user;
    await _startSession(uid);
    notifyListeners();
    return user;
  }

  Future<void> sendPasswordReset(String email) =>
      _auth.sendPasswordReset(email.trim());

  void logOut() {
    _stopSession();
    _currentUser = null;
    unawaited(_auth.signOut());
    notifyListeners();
  }

  void updateProfile(void Function(AppUser user) edit) {
    edit(me);
    _send(_usersCol.doc(me.id).set(me.toMap(), SetOptions(merge: true)));
    notifyListeners();
  }

  static String _serverMessage(FirebaseException e) => switch (e.code) {
    'permission-denied' =>
      'The server refused the request. Please try again later.',
    'not-found' || 'failed-precondition' =>
      'The app database is not set up yet. Please try again later.',
    _ => 'Could not reach the server. Check your connection and try again.',
  };

  // ------------------------------------------------------------- session

  /// Starts the live listeners for [uid] and waits for their first results.
  Future<void> _startSession(String uid) async {
    _stopSession();
    final isMaid = _currentUser?.isMaid ?? true;

    await Future.wait([
      _listen(_usersCol.snapshots(), (snap) {
        _users = {
          for (final d in snap.docs) d.id: AppUser.fromMap(d.id, d.data()),
        };
        final mine = _users[uid];
        if (mine != null) _currentUser = mine;
      }),
      _listen(_jobsCol.snapshots(), (snap) {
        _jobs = [for (final d in snap.docs) Job.fromMap(d.id, d.data())];
      }),
      _listen(
        _appsCol
            .where(isMaid ? 'maidId' : 'employerId', isEqualTo: uid)
            .snapshots(),
        (snap) {
          _applications = [
            for (final d in snap.docs) JobApplication.fromMap(d.id, d.data()),
          ];
        },
      ),
      _listen(_savedDoc(uid).snapshots(), (doc) {
        _savedJobIds = Set<String>.from(
          (doc.data()?['jobIds'] as List?)?.cast<String>() ?? const [],
        );
      }),
      _listen(
        _convsCol.where('participants', arrayContains: uid).snapshots(),
        _onConversations,
      ),
    ]);
    // Also wait for the messages of the threads that just arrived.
    await Future.wait(List.of(_pendingMessageLoads));
    _pendingMessageLoads.clear();
  }

  void _onConversations(QuerySnapshot<Map<String, dynamic>> snap) {
    final ids = <String>{};
    _conversations = [
      for (final d in snap.docs)
        Conversation.fromMap(
          d.id,
          d.data(),
          _messages.putIfAbsent(d.id, () => <Message>[]),
        ),
    ];
    for (final c in _conversations) {
      ids.add(c.id);
      if (!_messageSubs.containsKey(c.id)) _listenToMessages(c.id);
    }
    for (final gone in _messageSubs.keys.toSet().difference(ids)) {
      _messageSubs.remove(gone)?.cancel();
    }
  }

  void _listenToMessages(String convId) {
    final first = Completer<void>();
    _messageSubs[convId] = _convsCol
        .doc(convId)
        .collection('messages')
        .orderBy('sentAt')
        .snapshots()
        .listen(
          (snap) {
            _messages.putIfAbsent(convId, () => <Message>[])
              ..clear()
              ..addAll(snap.docs.map((d) => Message.fromMap(d.id, d.data())));
            if (!first.isCompleted) first.complete();
            notifyListeners();
          },
          onError: (Object e) {
            debugPrint('Messages listener ($convId) failed: $e');
            if (!first.isCompleted) first.complete();
          },
        );
    _pendingMessageLoads.add(first.future);
  }

  /// Subscribes to [stream]; the future completes on its first result.
  Future<void> _listen<T>(Stream<T> stream, void Function(T) onData) {
    final first = Completer<void>();
    _subs.add(
      stream.listen(
        (value) {
          onData(value);
          if (!first.isCompleted) first.complete();
          notifyListeners();
        },
        onError: (Object e) {
          debugPrint('Firestore listener failed: $e');
          if (!first.isCompleted) first.complete();
        },
      ),
    );
    return first.future;
  }

  void _stopSession() {
    for (final s in _subs) {
      s.cancel();
    }
    for (final s in _messageSubs.values) {
      s.cancel();
    }
    _subs.clear();
    _messageSubs.clear();
    _pendingMessageLoads.clear();
    _users = {};
    _jobs = [];
    _applications = [];
    _conversations = [];
    _savedJobIds = {};
    _messages.clear();
    _photos.clear();
    _photoLoads.clear();
  }

  /// Sends a write in the background; the local copy is already updated.
  void _send(Future<void> write) {
    unawaited(
      write.catchError((Object e) => debugPrint('Firestore write failed: $e')),
    );
  }

  @override
  void dispose() {
    _stopSession();
    super.dispose();
  }

  // -------------------------------------------------------------- photos

  /// Largest photo accepted, comfortably under Firestore's 1 MiB document cap.
  static const int maxPhotoBytes = 700 * 1024;

  /// The user's profile photo if it is loaded; otherwise starts loading it
  /// and returns null (listeners rebuild once it arrives).
  Uint8List? photoFor(AppUser user) {
    final version = user.photoVersion;
    if (version == null) return null;
    final key = '${user.id}@$version';
    final cached = _photos[key];
    if (cached != null || !_photoLoads.add(key)) return cached;
    unawaited(() async {
      try {
        final data = (await _photoDoc(user.id).get()).data();
        final image = data?['image'];
        if (image is Blob) {
          _photos[key] = image.bytes;
          notifyListeners();
        }
      } catch (e) {
        debugPrint('Loading photo for ${user.id} failed: $e');
        _photoLoads.remove(key); // allow a retry on the next rebuild
      }
    }());
    return null;
  }

  /// Saves [jpeg] as the signed-in user's profile photo.
  Future<void> uploadProfilePhoto(Uint8List jpeg) async {
    if (jpeg.length > maxPhotoBytes) {
      throw AuthException('That photo is too large. Please pick another one.');
    }
    final user = me;
    final version = DateTime.now().millisecondsSinceEpoch;
    try {
      await _photoDoc(user.id)
          .set({'image': Blob(jpeg), 'updatedAt': Timestamp.now()})
          .timeout(const Duration(seconds: 30));
      await _usersCol
          .doc(user.id)
          .update({'photoVersion': version})
          .timeout(const Duration(seconds: 30));
    } on FirebaseException catch (e) {
      throw AuthException(_serverMessage(e));
    } on TimeoutException {
      throw AuthException(
        'Upload timed out. Check your connection and try again.',
      );
    }
    _photos['${user.id}@$version'] = jpeg;
    user.photoVersion = version;
    notifyListeners();
  }

  Future<void> removeProfilePhoto() async {
    final user = me;
    user.photoVersion = null;
    notifyListeners();
    _send(_usersCol.doc(user.id).update({'photoVersion': null}));
    _send(_photoDoc(user.id).delete());
  }

  // --------------------------------------------------------------- users

  AppUser? userById(String id) => _users[id];

  List<AppUser> get maids =>
      _users.values.where((u) => u.role == UserRole.maid).toList();

  /// Maids sorted by rating, optionally filtered by name/skill text.
  List<AppUser> searchMaids({String query = '', JobCategory? category}) {
    final q = query.trim().toLowerCase();
    final list = maids.where((m) {
      final matchesQuery =
          q.isEmpty ||
          m.name.toLowerCase().contains(q) ||
          m.skills.any((s) => s.toLowerCase().contains(q)) ||
          m.city.toLowerCase().contains(q);
      final matchesCategory =
          category == null ||
          m.skills.any(
            (s) => s.toLowerCase().contains(
              category.label.split(' ').first.toLowerCase(),
            ),
          );
      return matchesQuery && matchesCategory;
    }).toList()..sort((a, b) => b.rating.compareTo(a.rating));
    return list;
  }

  // ---------------------------------------------------------------- jobs

  List<Job> get allJobs => List<Job>.unmodifiable(
    List<Job>.of(_jobs)..sort((a, b) => b.postedAt.compareTo(a.postedAt)),
  );

  List<Job> get openJobs =>
      allJobs.where((j) => j.status == JobStatus.open).toList();

  Job? jobById(String id) {
    for (final j in _jobs) {
      if (j.id == id) return j;
    }
    return null;
  }

  List<Job> jobsByEmployer(String employerId) =>
      allJobs.where((j) => j.employerId == employerId).toList();

  List<Job> searchJobs({String query = '', JobCategory? category}) {
    final q = query.trim().toLowerCase();
    return openJobs.where((j) {
      final matchesQuery =
          q.isEmpty ||
          j.title.toLowerCase().contains(q) ||
          j.description.toLowerCase().contains(q) ||
          j.location.toLowerCase().contains(q) ||
          j.category.label.toLowerCase().contains(q);
      final matchesCategory = category == null || j.category == category;
      return matchesQuery && matchesCategory;
    }).toList();
  }

  Job postJob({
    required String title,
    required JobCategory category,
    required String description,
    required String area,
    required double pay,
    required PayType payType,
    required String schedule,
    DateTime? startDate,
    List<String> requiredSkills = const [],
    bool liveIn = false,
  }) {
    final ref = _jobsCol.doc();
    final job = Job(
      id: ref.id,
      employerId: me.id,
      title: title,
      category: category,
      description: description,
      city: me.city,
      area: area,
      pay: pay,
      payType: payType,
      schedule: schedule,
      postedAt: DateTime.now(),
      startDate: startDate,
      requiredSkills: requiredSkills,
      liveIn: liveIn,
    );
    _jobs.add(job);
    _send(ref.set(job.toMap()));
    notifyListeners();
    return job;
  }

  void updateJob(Job job, void Function(Job job) edit) {
    edit(job);
    _send(_jobsCol.doc(job.id).set(job.toMap()));
    notifyListeners();
  }

  void setJobStatus(Job job, JobStatus status) {
    job.status = status;
    _send(_jobsCol.doc(job.id).update({'status': status.name}));
    notifyListeners();
  }

  void deleteJob(Job job) {
    final batch = _db.batch()..delete(_jobsCol.doc(job.id));
    for (final a in _applications.where((a) => a.jobId == job.id)) {
      batch.delete(_appsCol.doc(a.id));
    }
    _jobs.removeWhere((j) => j.id == job.id);
    _applications.removeWhere((a) => a.jobId == job.id);
    _send(batch.commit());
    notifyListeners();
  }

  // -------------------------------------------------------------- saving

  bool isSaved(String jobId) => _savedJobIds.contains(jobId);

  List<Job> get savedJobs =>
      allJobs.where((j) => _savedJobIds.contains(j.id)).toList();

  void toggleSaved(String jobId) {
    if (!_savedJobIds.remove(jobId)) _savedJobIds.add(jobId);
    _send(_savedDoc(me.id).set({'jobIds': _savedJobIds.toList()}));
    notifyListeners();
  }

  // -------------------------------------------------------- applications

  List<JobApplication> applicationsForJob(String jobId) =>
      _applications.where((a) => a.jobId == jobId).toList()
        ..sort((a, b) => b.appliedAt.compareTo(a.appliedAt));

  List<JobApplication> applicationsForMaid(String maidId) =>
      _applications.where((a) => a.maidId == maidId).toList()
        ..sort((a, b) => b.appliedAt.compareTo(a.appliedAt));

  /// Every application across all of an employer's jobs.
  List<JobApplication> applicationsForEmployer(String employerId) {
    final ids = jobsByEmployer(employerId).map((j) => j.id).toSet();
    return _applications.where((a) => ids.contains(a.jobId)).toList()
      ..sort((a, b) => b.appliedAt.compareTo(a.appliedAt));
  }

  JobApplication? applicationFor(String jobId, String maidId) {
    for (final a in _applications) {
      if (a.jobId == jobId &&
          a.maidId == maidId &&
          a.status != ApplicationStatus.withdrawn) {
        return a;
      }
    }
    return null;
  }

  bool hasApplied(String jobId) =>
      _currentUser != null && applicationFor(jobId, me.id) != null;

  Future<JobApplication> applyToJob({
    required Job job,
    required String message,
    double? proposedRate,
  }) async {
    final ref = _appsCol.doc();
    final application = JobApplication(
      id: ref.id,
      jobId: job.id,
      maidId: me.id,
      employerId: job.employerId,
      message: message,
      appliedAt: DateTime.now(),
      proposedRate: proposedRate,
    );
    _applications.add(application);
    final batch = _db.batch()..set(ref, application.toMap());

    // Open a thread with the employer so both sides can talk immediately.
    final conv = _ensureConversation(
      batch,
      employerId: job.employerId,
      maidId: me.id,
      jobId: job.id,
    );
    _addMessage(
      batch,
      conv,
      '${me.name} applied to "${job.title}"',
      isSystem: true,
    );
    if (message.trim().isNotEmpty) _addMessage(batch, conv, message.trim());

    _send(batch.commit());
    notifyListeners();
    return application;
  }

  void withdrawApplication(JobApplication application) {
    application.status = ApplicationStatus.withdrawn;
    _send(
      _appsCol.doc(application.id).update({
        'status': ApplicationStatus.withdrawn.name,
      }),
    );
    notifyListeners();
  }

  /// Employer-side decision. Hiring also marks the job as filled and declines
  /// the remaining pending applicants.
  void setApplicationStatus(
    JobApplication application,
    ApplicationStatus status,
  ) {
    final batch = _db.batch();
    application.status = status;
    batch.update(_appsCol.doc(application.id), {'status': status.name});

    final job = jobById(application.jobId);
    if (status == ApplicationStatus.hired && job != null) {
      job.status = JobStatus.filled;
      job.hiredMaidId = application.maidId;
      batch.update(_jobsCol.doc(job.id), {
        'status': JobStatus.filled.name,
        'hiredMaidId': application.maidId,
      });
      for (final other in applicationsForJob(job.id)) {
        if (other.id != application.id &&
            other.status != ApplicationStatus.withdrawn &&
            other.status != ApplicationStatus.declined) {
          other.status = ApplicationStatus.declined;
          batch.update(_appsCol.doc(other.id), {
            'status': ApplicationStatus.declined.name,
          });
        }
      }
      final conv = _ensureConversation(
        batch,
        employerId: job.employerId,
        maidId: application.maidId,
        jobId: job.id,
      );
      _addMessage(
        batch,
        conv,
        'You were hired for "${job.title}" 🎉',
        isSystem: true,
      );
    }
    _send(batch.commit());
    notifyListeners();
  }

  // ---------------------------------------------------------------- chat

  List<Conversation> get myConversations {
    if (_currentUser == null) return const [];
    final id = me.id;
    return _conversations
        .where((c) => c.employerId == id || c.maidId == id)
        .toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  }

  int get unreadCount => _currentUser == null
      ? 0
      : myConversations.fold(0, (total, c) => total + c.unreadFor(me.id));

  /// Finds the thread for this pair, creating it locally and in [batch] if
  /// it does not exist yet.
  Conversation _ensureConversation(
    WriteBatch batch, {
    required String employerId,
    required String maidId,
    String? jobId,
  }) {
    final id = Conversation.idFor(employerId, maidId);
    for (final c in _conversations) {
      if (c.id == id) return c;
    }
    final conv = Conversation(
      id: id,
      employerId: employerId,
      maidId: maidId,
      jobId: jobId,
      messages: _messages.putIfAbsent(id, () => <Message>[]),
    );
    _conversations.add(conv);
    batch.set(_convsCol.doc(id), {
      'employerId': employerId,
      'maidId': maidId,
      'participants': [employerId, maidId],
      if (jobId != null) 'jobId': jobId,
    }, SetOptions(merge: true));
    return conv;
  }

  void _addMessage(
    WriteBatch batch,
    Conversation conv,
    String text, {
    bool isSystem = false,
  }) {
    final ref = _convsCol.doc(conv.id).collection('messages').doc();
    final now = DateTime.now();
    final message = Message(
      id: ref.id,
      senderId: me.id,
      text: text,
      sentAt: now,
      isSystem: isSystem,
    );
    conv.messages.add(message);
    conv.lastMessageAt = now;
    batch.set(ref, message.toMap());
    batch.set(_convsCol.doc(conv.id), {
      'lastMessageAt': Timestamp.fromDate(now),
    }, SetOptions(merge: true));
  }

  /// Opens (or creates) the thread between the signed-in user and [otherId].
  Conversation conversationWith(String otherId, {String? jobId}) {
    final batch = _db.batch();
    final conv = me.isMaid
        ? _ensureConversation(
            batch,
            employerId: otherId,
            maidId: me.id,
            jobId: jobId,
          )
        : _ensureConversation(
            batch,
            employerId: me.id,
            maidId: otherId,
            jobId: jobId,
          );
    _send(batch.commit());
    notifyListeners();
    return conv;
  }

  void sendMessage(Conversation conv, String text) {
    final body = text.trim();
    if (body.isEmpty) return;
    final batch = _db.batch();
    _addMessage(batch, conv, body);
    _send(batch.commit());
    notifyListeners();
  }

  void markRead(Conversation conv) {
    if (conv.unreadFor(me.id) == 0) return;
    final now = DateTime.now();
    conv.lastRead[me.id] = now;
    _send(
      _convsCol.doc(conv.id).set({
        'lastRead': {me.id: Timestamp.fromDate(now)},
      }, SetOptions(merge: true)),
    );
    notifyListeners();
  }
}

/// Makes [AppState] available to the whole tree and rebuilds listeners on change.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
    : super(notifier: state);

  static AppState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope is missing above this widget');
    return scope!.notifier!;
  }

  /// Like [of], but null when there is no store above (e.g. in previews).
  static AppState? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()?.notifier;

  /// Read without subscribing — for callbacks that only write.
  static AppState read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope is missing above this widget');
    return scope!.notifier!;
  }
}
