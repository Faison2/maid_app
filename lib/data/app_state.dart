import 'package:flutter/widgets.dart';

import '../models/application.dart';
import '../models/chat.dart';
import '../models/job.dart';
import '../models/user.dart';

/// Thrown by [AppState.logIn] / [AppState.signUp] so screens can show a message.
class AuthException implements Exception {
  AuthException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// In-memory source of truth for the whole app.
///
/// Starts completely empty: accounts, jobs, applications and messages only
/// exist once a user creates them. Every screen reads from here through
/// [AppScope], so wiring a real backend means swapping these method bodies —
/// the widget tree stays as is.
class AppState extends ChangeNotifier {
  final List<AppUser> _users = [];
  final List<Job> _jobs = [];
  final List<JobApplication> _applications = [];
  final List<Conversation> _conversations = [];
  final Set<String> _savedJobIds = {};

  AppUser? _currentUser;
  int _idSeed = 0;

  String _nextId(String prefix) =>
      '${prefix}_${DateTime.now().millisecondsSinceEpoch}_${_idSeed++}';

  // ---------------------------------------------------------------- auth

  AppUser? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;

  /// Signed-in user, for screens that are only reachable after login.
  AppUser get me {
    final user = _currentUser;
    if (user == null) throw StateError('No signed-in user');
    return user;
  }

  Future<AppUser> logIn({
    required String email,
    required String password,
    required UserRole role,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 700));
    final key = email.trim().toLowerCase();
    final match = _users.where(
      (u) => u.email.toLowerCase() == key || u.phone.replaceAll(' ', '') == key,
    );
    if (match.isEmpty) {
      throw AuthException('No account found for "$email". Try signing up.');
    }
    final user = match.first;
    if (user.password != password) {
      throw AuthException('Incorrect password. Please try again.');
    }
    if (user.role != role) {
      throw AuthException(
        'That account is registered as a ${user.role.label.toLowerCase()}. '
        'Switch the role above to continue.',
      );
    }
    _currentUser = user;
    notifyListeners();
    return user;
  }

  Future<AppUser> signUp(AppUser draft) async {
    await Future<void>.delayed(const Duration(milliseconds: 900));
    final key = draft.email.trim().toLowerCase();
    if (_users.any((u) => u.email.toLowerCase() == key)) {
      throw AuthException('An account with that email already exists.');
    }
    final user = draft.copy(id: _nextId(draft.isMaid ? 'maid' : 'emp'))
      ..email = draft.email.trim()
      ..memberSince = DateTime.now();
    _users.add(user);
    _currentUser = user;
    notifyListeners();
    return user;
  }

  void logOut() {
    _currentUser = null;
    notifyListeners();
  }

  void updateProfile(void Function(AppUser user) edit) {
    edit(me);
    notifyListeners();
  }

  // --------------------------------------------------------------- users

  AppUser? userById(String id) {
    for (final u in _users) {
      if (u.id == id) return u;
    }
    return null;
  }

  List<AppUser> get maids =>
      _users.where((u) => u.role == UserRole.maid).toList();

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
    _jobs..sort((a, b) => b.postedAt.compareTo(a.postedAt)),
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
    final job = Job(
      id: _nextId('job'),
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
    notifyListeners();
    return job;
  }

  void updateJob(Job job, void Function(Job job) edit) {
    edit(job);
    notifyListeners();
  }

  void setJobStatus(Job job, JobStatus status) {
    job.status = status;
    notifyListeners();
  }

  void deleteJob(Job job) {
    _jobs.removeWhere((j) => j.id == job.id);
    _applications.removeWhere((a) => a.jobId == job.id);
    notifyListeners();
  }

  // -------------------------------------------------------------- saving

  bool isSaved(String jobId) => _savedJobIds.contains(jobId);

  List<Job> get savedJobs =>
      allJobs.where((j) => _savedJobIds.contains(j.id)).toList();

  void toggleSaved(String jobId) {
    if (!_savedJobIds.remove(jobId)) _savedJobIds.add(jobId);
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
    await Future<void>.delayed(const Duration(milliseconds: 600));
    final application = JobApplication(
      id: _nextId('app'),
      jobId: job.id,
      maidId: me.id,
      message: message,
      appliedAt: DateTime.now(),
      proposedRate: proposedRate,
    );
    _applications.add(application);

    // Open a thread with the employer so both sides can talk immediately.
    final conv = _ensureConversation(
      employerId: job.employerId,
      maidId: me.id,
      jobId: job.id,
    );
    conv.messages.add(
      Message(
        id: _nextId('m'),
        senderId: me.id,
        text: '${me.name} applied to "${job.title}"',
        sentAt: DateTime.now(),
        isSystem: true,
      ),
    );
    if (message.trim().isNotEmpty) {
      conv.messages.add(
        Message(
          id: _nextId('m'),
          senderId: me.id,
          text: message.trim(),
          sentAt: DateTime.now(),
        ),
      );
    }
    notifyListeners();
    return application;
  }

  void withdrawApplication(JobApplication application) {
    application.status = ApplicationStatus.withdrawn;
    notifyListeners();
  }

  /// Employer-side decision. Hiring also marks the job as filled and declines
  /// the remaining pending applicants.
  void setApplicationStatus(
    JobApplication application,
    ApplicationStatus status,
  ) {
    application.status = status;
    final job = jobById(application.jobId);
    if (status == ApplicationStatus.hired && job != null) {
      job.status = JobStatus.filled;
      job.hiredMaidId = application.maidId;
      for (final other in applicationsForJob(job.id)) {
        if (other.id != application.id &&
            other.status != ApplicationStatus.withdrawn) {
          other.status = ApplicationStatus.declined;
        }
      }
      final conv = _ensureConversation(
        employerId: job.employerId,
        maidId: application.maidId,
        jobId: job.id,
      );
      conv.messages.add(
        Message(
          id: _nextId('m'),
          senderId: job.employerId,
          text: 'You were hired for "${job.title}" 🎉',
          sentAt: DateTime.now(),
          isSystem: true,
        ),
      );
    }
    notifyListeners();
  }

  // ---------------------------------------------------------------- chat

  List<Conversation> get myConversations {
    final id = me.id;
    return _conversations
        .where((c) => c.employerId == id || c.maidId == id)
        .toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  }

  int get unreadCount => _currentUser == null
      ? 0
      : myConversations.fold(0, (sum, c) => sum + c.unreadFor(me.id));

  Conversation _ensureConversation({
    required String employerId,
    required String maidId,
    String? jobId,
  }) {
    for (final c in _conversations) {
      if (c.employerId == employerId && c.maidId == maidId) return c;
    }
    final conv = Conversation(
      id: _nextId('conv'),
      employerId: employerId,
      maidId: maidId,
      jobId: jobId,
      messages: [],
    );
    _conversations.add(conv);
    return conv;
  }

  /// Opens (or creates) the thread between the signed-in user and [otherId].
  Conversation conversationWith(String otherId, {String? jobId}) {
    final conv = me.isMaid
        ? _ensureConversation(employerId: otherId, maidId: me.id, jobId: jobId)
        : _ensureConversation(employerId: me.id, maidId: otherId, jobId: jobId);
    notifyListeners();
    return conv;
  }

  void sendMessage(Conversation conv, String text) {
    final body = text.trim();
    if (body.isEmpty) return;
    conv.messages.add(
      Message(
        id: _nextId('m'),
        senderId: me.id,
        text: body,
        sentAt: DateTime.now(),
      ),
    );
    notifyListeners();
  }

  void markRead(Conversation conv) {
    conv.markReadFor(me.id);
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

  /// Read without subscribing — for callbacks that only write.
  static AppState read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope is missing above this widget');
    return scope!.notifier!;
  }
}
