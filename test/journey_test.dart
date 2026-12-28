import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maid_app/data/app_state.dart';
import 'package:maid_app/data/auth_gateway.dart';
import 'package:maid_app/main.dart';
import 'package:maid_app/models/application.dart';
import 'package:maid_app/models/job.dart';
import 'package:maid_app/models/user.dart';
import 'package:maid_app/screens/home_gate.dart';

/// In-memory stand-in for Firebase Auth that really checks passwords and
/// duplicate emails, so the account flows are tested end to end.
class FakeAuthGateway implements AuthGateway {
  final Map<String, ({String uid, String password})> _accounts = {};
  int _seq = 0;

  @override
  String? currentUid;

  @override
  Future<String> signUp({
    required String email,
    required String password,
  }) async {
    final key = email.toLowerCase();
    if (_accounts.containsKey(key)) {
      throw AuthException('An account with that email already exists.');
    }
    final uid = 'uid_${_seq++}';
    _accounts[key] = (uid: uid, password: password);
    return currentUid = uid;
  }

  @override
  Future<String> signIn({
    required String email,
    required String password,
  }) async {
    final account = _accounts[email.toLowerCase()];
    if (account == null || account.password != password) {
      throw AuthException('Incorrect email or password.');
    }
    return currentUid = account.uid;
  }

  @override
  Future<void> signOut() async => currentUid = null;

  @override
  Future<void> sendPasswordReset(String email) async {}
}

/// A store wired to fake Firebase services.
AppState newState() =>
    AppState(auth: FakeAuthGateway(), firestore: FakeFirebaseFirestore());

AppUser maidDraft({
  String email = 'maid@example.com',
  String name = 'Test Maid',
}) => AppUser(
  id: 'draft',
  role: UserRole.maid,
  name: name,
  email: email,
  phone: '+1 713 555 0000',
  city: 'Houston, TX',
  password: 'secret1',
  bio: 'Experienced housekeeper available on weekdays.',
  skills: const ['Deep cleaning', 'Laundry'],
  experienceYears: 4,
  hourlyRate: 22,
  availability: const ['Mon', 'Tue'],
);

AppUser employerDraft({String email = 'employer@example.com'}) => AppUser(
  id: 'draft',
  role: UserRole.employer,
  name: 'Test Employer',
  email: email,
  phone: '+1 713 555 0001',
  city: 'Houston, TX',
  password: 'secret1',
  householdType: 'Family',
);

Future<Job> postSampleJob(AppState state) async {
  await state.signUp(employerDraft());
  final job = state.postJob(
    title: 'Evening tidy up',
    category: JobCategory.cleaning,
    description: 'Light cleaning of the kitchen and living room each evening.',
    area: 'Montrose',
    pay: 25,
    payType: PayType.hourly,
    schedule: 'Mon – Fri, 6:00 PM – 8:00 PM',
    requiredSkills: const ['Deep cleaning'],
  );
  state.logOut();
  return job;
}

/// Pumps the app tree with a given store, starting at the role gate.
Future<void> pumpApp(WidgetTester tester, AppState state) async {
  // A tall phone-sized screen so lazily built lists render their content.
  tester.view.physicalSize = const Size(1170, 5000);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    AppScope(
      state: state,
      child: MaterialApp(theme: AppTheme.light, home: const HomeGate()),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  test('a new store holds no users, jobs or applications', () {
    final state = newState();
    expect(state.currentUser, isNull);
    expect(state.allJobs, isEmpty);
    expect(state.maids, isEmpty);
  });

  test('sign-up registers the account and signs the user in', () async {
    final state = newState();
    final user = await state.signUp(maidDraft());

    expect(state.currentUser?.id, user.id);
    expect(state.maids.map((m) => m.id), [user.id]);
    expect(user.id, isNot('draft'));
  });

  test('sign-up rejects an email that is already registered', () async {
    final state = newState();
    await state.signUp(maidDraft());
    expect(state.signUp(maidDraft()), throwsA(isA<AuthException>()));
  });

  test('a signed-in account is restored on the next launch', () async {
    final auth = FakeAuthGateway();
    final db = FakeFirebaseFirestore();
    final user = await AppState(auth: auth, firestore: db).signUp(maidDraft());

    final relaunched = AppState(auth: auth, firestore: db);
    expect(await relaunched.restoreSession(), isTrue);
    expect(relaunched.me.id, user.id);
    expect(relaunched.me.name, 'Test Maid');
  });

  test('chat messages and unread counts sync between both sides', () async {
    final auth = FakeAuthGateway();
    final db = FakeFirebaseFirestore();
    final employer = AppState(auth: auth, firestore: db);
    final job = await postSampleJob(employer);

    final maid = AppState(auth: auth, firestore: db);
    await maid.signUp(maidDraft());
    await maid.applyToJob(job: job, message: 'Hello!');
    maid.logOut();
    await pumpEventQueue(); // let the maid's background writes land

    await employer.logIn(
      email: 'employer@example.com',
      password: 'secret1',
      role: UserRole.employer,
    );
    expect(employer.unreadCount, 1);
    final thread = employer.myConversations.single;
    expect(thread.messages.map((m) => m.text), contains('Hello!'));

    employer.markRead(thread);
    expect(employer.unreadCount, 0);
  });

  test('login rejects a wrong password and a mismatched role', () async {
    final state = newState();
    await state.signUp(maidDraft());
    state.logOut();

    expect(
      state.logIn(
        email: 'maid@example.com',
        password: 'wrong',
        role: UserRole.maid,
      ),
      throwsA(isA<AuthException>()),
    );
    expect(
      state.logIn(
        email: 'maid@example.com',
        password: 'secret1',
        role: UserRole.employer,
      ),
      throwsA(isA<AuthException>()),
    );
  });

  test('a posted job becomes searchable for maids', () async {
    final state = newState();
    final job = await postSampleJob(state);

    await state.signUp(maidDraft());
    expect(state.searchJobs(query: 'Evening tidy').map((j) => j.id), [job.id]);
    expect(state.searchJobs(category: JobCategory.childcare), isEmpty);
  });

  test('applying records the application and opens a chat thread', () async {
    final state = newState();
    final job = await postSampleJob(state);
    await state.signUp(maidDraft());

    await state.applyToJob(job: job, message: 'I can start on Monday.');

    expect(state.hasApplied(job.id), isTrue);
    expect(state.applicationsForMaid(state.me.id), hasLength(1));

    final thread = state.myConversations.firstWhere(
      (c) => c.employerId == job.employerId,
    );
    expect(thread.messages.last.text, 'I can start on Monday.');
  });

  test('hiring one applicant fills the job and declines the rest', () async {
    final state = newState();
    final job = await postSampleJob(state);

    await state.signUp(maidDraft(email: 'one@example.com', name: 'Maid One'));
    await state.applyToJob(job: job, message: 'Available every evening.');
    state.logOut();

    await state.signUp(maidDraft(email: 'two@example.com', name: 'Maid Two'));
    await state.applyToJob(job: job, message: 'I live nearby.');
    state.logOut();

    await state.logIn(
      email: 'employer@example.com',
      password: 'secret1',
      role: UserRole.employer,
    );
    final applications = state.applicationsForJob(job.id);
    expect(applications, hasLength(2));

    state.setApplicationStatus(applications.first, ApplicationStatus.hired);

    final filled = state.jobById(job.id)!;
    expect(filled.status, JobStatus.filled);
    expect(filled.hiredMaidId, applications.first.maidId);
    expect(applications.last.status, ApplicationStatus.declined);
    expect(state.searchJobs(), isEmpty);
  });

  testWidgets('a maid with no jobs available sees an empty feed', (
    tester,
  ) async {
    final state = newState();
    await state.signUp(maidDraft());
    await pumpApp(tester, state);

    expect(find.text('BROWSE BY CATEGORY'), findsOneWidget);
    expect(
      find.text('Nothing posted yet. New jobs will appear here.'),
      findsOneWidget,
    );
  });

  testWidgets('a posted job shows up on the maid home feed', (tester) async {
    final state = newState();
    await postSampleJob(state);
    await state.signUp(maidDraft());
    await pumpApp(tester, state);

    expect(find.text('Evening tidy up'), findsWidgets);
  });

  testWidgets('an employer with no posts is prompted to post one', (
    tester,
  ) async {
    final state = newState();
    await state.signUp(employerDraft());
    await pumpApp(tester, state);

    expect(
      find.text('Post your first job — it takes about a minute.'),
      findsOneWidget,
    );
  });

  testWidgets('a signed-out user picks a role first, then logs in', (
    tester,
  ) async {
    await pumpApp(tester, newState());

    expect(find.text("I'm a Maid"), findsOneWidget);
    expect(find.text("I'm an Employer"), findsOneWidget);

    await tester.tap(find.text("I'm an Employer"));
    await tester.pumpAndSettle();
    expect(find.text('LOG IN AS EMPLOYER'), findsOneWidget);

    await tester.tap(find.text('Change'));
    await tester.pumpAndSettle();
    await tester.tap(find.text("I'm a Maid"));
    await tester.pumpAndSettle();
    expect(find.text('LOG IN AS MAID'), findsOneWidget);
  });
}
