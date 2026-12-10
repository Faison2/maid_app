import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maid_app/data/app_state.dart';
import 'package:maid_app/main.dart';
import 'package:maid_app/models/application.dart';
import 'package:maid_app/models/job.dart';
import 'package:maid_app/models/user.dart';
import 'package:maid_app/screens/home_gate.dart';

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
    final state = AppState();
    expect(state.currentUser, isNull);
    expect(state.allJobs, isEmpty);
    expect(state.maids, isEmpty);
  });

  test('sign-up registers the account and signs the user in', () async {
    final state = AppState();
    final user = await state.signUp(maidDraft());

    expect(state.currentUser, same(user));
    expect(state.maids, [user]);
    expect(user.id, isNot('draft'));
  });

  test('sign-up rejects an email that is already registered', () async {
    final state = AppState();
    await state.signUp(maidDraft());
    expect(state.signUp(maidDraft()), throwsA(isA<AuthException>()));
  });

  test('login rejects a wrong password and a mismatched role', () async {
    final state = AppState();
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
    final state = AppState();
    final job = await postSampleJob(state);

    await state.signUp(maidDraft());
    expect(state.searchJobs(query: 'Evening tidy'), contains(job));
    expect(state.searchJobs(category: JobCategory.childcare), isEmpty);
  });

  test('applying records the application and opens a chat thread', () async {
    final state = AppState();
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
    final state = AppState();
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

    expect(job.status, JobStatus.filled);
    expect(job.hiredMaidId, applications.first.maidId);
    expect(applications.last.status, ApplicationStatus.declined);
    expect(state.searchJobs(), isEmpty);
  });

  testWidgets('a maid with no jobs available sees an empty feed', (
    tester,
  ) async {
    final state = AppState();
    await state.signUp(maidDraft());
    await pumpApp(tester, state);

    expect(find.text('BROWSE BY CATEGORY'), findsOneWidget);
    expect(
      find.text('Nothing posted yet. New jobs will appear here.'),
      findsOneWidget,
    );
  });

  testWidgets('a posted job shows up on the maid home feed', (tester) async {
    final state = AppState();
    await postSampleJob(state);
    await state.signUp(maidDraft());
    await pumpApp(tester, state);

    expect(find.text('Evening tidy up'), findsWidgets);
  });

  testWidgets('an employer with no posts is prompted to post one', (
    tester,
  ) async {
    final state = AppState();
    await state.signUp(employerDraft());
    await pumpApp(tester, state);

    expect(
      find.text('Post your first job — it takes about a minute.'),
      findsOneWidget,
    );
  });
}
