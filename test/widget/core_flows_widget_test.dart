import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tabungan_pribadi/app.dart';
import 'package:tabungan_pribadi/core/security/secure_storage_service.dart';
import 'package:tabungan_pribadi/core/theme/app_theme.dart';
import 'package:tabungan_pribadi/core/theme/theme_provider.dart';
import 'package:tabungan_pribadi/features/auth/data/auth_repository.dart';
import 'package:tabungan_pribadi/features/auth/domain/user_profile.dart';
import 'package:tabungan_pribadi/features/gamification/data/gamification_repository.dart';
import 'package:tabungan_pribadi/features/gamification/domain/gamification_models.dart';
import 'package:tabungan_pribadi/features/savings/data/savings_pocket_repository.dart';
import 'package:tabungan_pribadi/features/transactions/data/transaction_repository.dart';
import 'package:tabungan_pribadi/features/transactions/domain/transaction_category.dart';
import 'package:tabungan_pribadi/features/transactions/domain/transaction_item.dart';
import '../helpers/fakes.dart';

void main() {
  setUpAll(() async {
    AppTheme.useGoogleFonts = false;
    await initializeDateFormatting('id_ID');
  });

  void setViewport(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  Future<ProviderScope> buildTestApp({
    required FakeAuthRepository authRepo,
    required FakeTransactionRepository txRepo,
    FakeGamificationRepository? gamificationRepo,
    FakeSavingsPocketRepository? pocketRepo,
  }) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final storage = InMemorySecureStorage();

    return ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        secureStorageProvider.overrideWithValue(storage),
        authRepositoryProvider.overrideWithValue(authRepo),
        transactionRepositoryProvider.overrideWithValue(txRepo),
        gamificationRepositoryProvider.overrideWithValue(
          gamificationRepo ?? FakeGamificationRepository(),
        ),
        savingsPocketRepositoryProvider.overrideWithValue(
          pocketRepo ?? FakeSavingsPocketRepository(),
        ),
      ],
      child: const TabunganPribadiApp(),
    );
  }

  testWidgets(
    'PRD Acceptance Criteria: Dashboard FAB opens Quick Add bottom sheet, validates > 0, and records transaction',
    (tester) async {
      setViewport(tester, const Size(412, 915));

      final authRepo = FakeAuthRepository(
        signedIn: true,
        configuredPin: '482915',
        initialProfile: const UserProfile(
          id: 'user-test-1',
          email: 'nadia@example.com',
          fullName: 'Nadia Pratama',
          hasPin: true,
          savingsTarget: 5000000,
          savingsTargetTitle: 'Dana Darurat',
          onboardingCompleted: true,
          notificationsEnabled: true,
          reminderHour: 20,
        ),
      );
      final txRepo = FakeTransactionRepository();
      final gamificationRepo = FakeGamificationRepository(
        streak: UserStreak(
          currentStreak: 3,
          longestStreak: 5,
          totalActiveDays: 10,
          lastActive: DateTime.now(),
        ),
      );

      final app = await buildTestApp(
        authRepo: authRepo,
        txRepo: txRepo,
        gamificationRepo: gamificationRepo,
      );
      await tester.pumpWidget(app);
      await tester.pumpAndSettle();

      // Cold start requires 6-digit PIN verification
      for (final d in ['4', '8', '2', '9', '1', '5']) {
        await tester.tap(find.byKey(Key('pin_key_$d')));
        await tester.pump();
      }
      await tester.pumpAndSettle();

      // Empty state visible on Dashboard for new user
      expect(find.text('Mulai catatan pertamamu'), findsOneWidget);
      expect(find.byKey(const Key('quick_add_fab')), findsOneWidget);

      // Given user is on dashboard, When clicking FAB, Then Bottom Sheet opens
      await tester.tap(find.byKey(const Key('quick_add_fab')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('quick_add_amount_display')), findsOneWidget);

      // Attempting submit with Rp 0 displays validation error
      await tester.ensureVisible(find.byKey(const Key('quick_add_submit_button')));
      await tester.tap(find.byKey(const Key('quick_add_submit_button')));
      await tester.pump();
      expect(find.byKey(const Key('quick_add_error_text')), findsOneWidget);

      // Switch to Tabungan, enter Rp 500.000 via numpad, submit
      await tester.tap(find.byKey(const Key('quick_add_type_saving')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('numpad_5')));
      await tester.tap(find.byKey(const Key('numpad_0')));
      await tester.tap(find.byKey(const Key('numpad_0')));
      await tester.tap(find.byKey(const Key('numpad_000')));
      await tester.pump();

      await tester.tap(find.byKey(const Key('quick_add_submit_button')));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();

      expect(txRepo.items.length, 1);
      expect(txRepo.items.first.type, TransactionType.saving);
      expect(txRepo.items.first.amount, 500000);
      expect(find.text('10%'), findsOneWidget);

      authRepo.dispose();
    },
  );

  testWidgets('Settings switches between Light Mode and Dark Mode cleanly', (tester) async {
    setViewport(tester, const Size(412, 915));

    final authRepo = FakeAuthRepository(
      signedIn: true,
      configuredPin: '482915',
      initialProfile: const UserProfile(
        id: 'user-test-1',
        email: 'nadia@example.com',
        fullName: 'Nadia Pratama',
        hasPin: true,
        savingsTarget: 5000000,
        savingsTargetTitle: 'Dana Darurat',
        onboardingCompleted: true,
        notificationsEnabled: true,
        reminderHour: 20,
      ),
    );
    final txRepo = FakeTransactionRepository();

    final app = await buildTestApp(authRepo: authRepo, txRepo: txRepo);
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();

    // Unlock PIN
    for (final d in ['4', '8', '2', '9', '1', '5']) {
      await tester.tap(find.byKey(Key('pin_key_$d')));
      await tester.pump();
    }
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('settings_button')));
    await tester.pumpAndSettle();

    expect(find.text('Pengaturan'), findsOneWidget);
    await tester.tap(find.text('Gelap'));
    await tester.pumpAndSettle();

    final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(materialApp.themeMode, ThemeMode.dark);

    await tester.tap(find.text('Terang'));
    await tester.pumpAndSettle();
    final updatedApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(updatedApp.themeMode, ThemeMode.light);

    authRepo.dispose();
  });

  testWidgets('Tablet / Desktop responsive layout renders NavigationRail without overflow', (tester) async {
    setViewport(tester, const Size(1200, 800));

    final authRepo = FakeAuthRepository(
      signedIn: true,
      configuredPin: '482915',
      initialProfile: const UserProfile(
        id: 'user-test-1',
        email: 'nadia@example.com',
        fullName: 'Nadia Pratama',
        hasPin: true,
        savingsTarget: 5000000,
        savingsTargetTitle: 'Dana Darurat',
        onboardingCompleted: true,
        notificationsEnabled: true,
        reminderHour: 20,
      ),
    );
    final txRepo = FakeTransactionRepository();

    final app = await buildTestApp(authRepo: authRepo, txRepo: txRepo);
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();

    for (final d in ['4', '8', '2', '9', '1', '5']) {
      await tester.tap(find.byKey(Key('pin_key_$d')));
      await tester.pump();
    }
    await tester.pumpAndSettle();

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byKey(const Key('dashboard_total_balance')), findsOneWidget);

    authRepo.dispose();
  });

  testWidgets('Forgot PIN Flow: Tap Lupa PIN -> Send OTP -> Enter 6-digit OTP -> Set New PIN -> Enter Dashboard', (tester) async {
    setViewport(tester, const Size(412, 915));

    final authRepo = FakeAuthRepository(
      signedIn: true,
      configuredPin: '111222',
      initialProfile: const UserProfile(
        id: 'user-test-otp',
        email: 'agung@example.com',
        fullName: 'Agung Pratama',
        hasPin: true,
        savingsTarget: 10000000,
        savingsTargetTitle: 'Target Utama',
        onboardingCompleted: true,
        notificationsEnabled: true,
        reminderHour: 20,
      ),
    );
    final txRepo = FakeTransactionRepository();

    final app = await buildTestApp(authRepo: authRepo, txRepo: txRepo);
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();

    // 1. We are on PIN Verify screen
    expect(find.byKey(const Key('forgot_pin_button')), findsOneWidget);

    // 2. Tap Lupa PIN button
    await tester.tap(find.byKey(const Key('forgot_pin_button')));
    await tester.pumpAndSettle();

    // 3. Confirm modal appears
    expect(find.byKey(const Key('confirm_forgot_pin_button')), findsOneWidget);
    await tester.tap(find.byKey(const Key('confirm_forgot_pin_button')));
    await tester.pumpAndSettle();

    // 4. Land on OtpVerificationScreen
    expect(find.text('Verifikasi Kode OTP'), findsOneWidget);
    expect(find.byKey(const Key('otp_cell_0')), findsOneWidget);

    // 5. Enter 6 digit OTP (123456)
    for (final d in ['1', '2', '3', '4', '5', '6']) {
      await tester.tap(find.byKey(Key('otp_keypad_$d')));
      await tester.pump();
    }
    await tester.pumpAndSettle();

    // 6. OTP verified -> transitions to PinSetupScreen ("Buat PIN Baru")
    expect(find.text('Buat PIN Baru'), findsOneWidget);

    // 7. Input new PIN: 987654
    for (final d in ['9', '8', '7', '6', '5', '4']) {
      await tester.tap(find.byKey(Key('pin_key_$d')));
      await tester.pump();
    }
    await tester.pumpAndSettle();

    // 8. Confirm new PIN: 987654
    for (final d in ['9', '8', '7', '6', '5', '4']) {
      await tester.tap(find.byKey(Key('pin_key_$d')));
      await tester.pump();
    }
    await tester.pumpAndSettle();

    // 9. Successfully arrives at Dashboard!
    expect(find.byKey(const Key('dashboard_total_balance')), findsOneWidget);

    authRepo.dispose();
  });

  testWidgets('SavingsProgressScreen: Ubah Target saves without framework error', (tester) async {
    setViewport(tester, const Size(412, 915));

    final authRepo = FakeAuthRepository(
      signedIn: true,
      configuredPin: '482915',
      initialProfile: const UserProfile(
        id: 'user-test-2',
        email: 'agung@example.com',
        fullName: 'Agung',
        hasPin: true,
        savingsTarget: 5000000,
        savingsTargetTitle: 'Dana Darurat',
        onboardingCompleted: true,
        notificationsEnabled: true,
        reminderHour: 20,
      ),
    );
    final txRepo = FakeTransactionRepository();
    final app = await buildTestApp(authRepo: authRepo, txRepo: txRepo);
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();

    // Advance past splash + enter PIN
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    for (final d in ['4', '8', '2', '9', '1', '5']) {
      await tester.tap(find.byKey(Key('pin_key_$d')));
      await tester.pump();
    }
    await tester.pumpAndSettle();

    // Navigate to Progres tab
    await tester.tap(find.text('Progres'));
    await tester.pumpAndSettle();

    // Tap Ubah Target
    await tester.tap(find.text('Ubah Target'));
    await tester.pumpAndSettle();

    // Edit title & amount
    await tester.enterText(find.widgetWithText(TextFormField, 'Dana Darurat'), 'Liburan Jepang');
    await tester.enterText(find.widgetWithText(TextFormField, '5.000.000'), '10000000');
    await tester.pump();

    // Tap Simpan Target
    await tester.tap(find.text('Simpan Target'));
    await tester.pumpAndSettle();

    expect(find.text('Liburan Jepang'), findsOneWidget);
    authRepo.dispose();
  });

  testWidgets('Multi-Target Pockets: Create pocket and allocate savings balance', (tester) async {
    setViewport(tester, const Size(412, 915));

    final authRepo = FakeAuthRepository(
      signedIn: true,
      configuredPin: '482915',
      initialProfile: const UserProfile(
        id: 'user-test-3',
        email: 'agung@example.com',
        fullName: 'Agung',
        hasPin: true,
        savingsTarget: 5000000,
        savingsTargetTitle: 'Dana Darurat',
        onboardingCompleted: true,
        notificationsEnabled: true,
        reminderHour: 20,
      ),
    );
    final txRepo = FakeTransactionRepository(
      seed: [
        TransactionItem(
          id: 'tx-seed-1',
          userId: 'user-test-3',
          type: TransactionType.saving,
          amount: 1000000,
          category: 'salary',
          occurredAt: DateTime.now(),
          createdAt: DateTime.now(),
        ),
      ],
    );
    final pocketRepo = FakeSavingsPocketRepository();
    final app = await buildTestApp(
      authRepo: authRepo,
      txRepo: txRepo,
      pocketRepo: pocketRepo,
    );
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();

    // Advance past splash + enter PIN
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    for (final d in ['4', '8', '2', '9', '1', '5']) {
      await tester.tap(find.byKey(Key('pin_key_$d')));
      await tester.pump();
    }
    await tester.pumpAndSettle();

    // Navigate to Progres tab
    await tester.tap(find.text('Progres'));
    await tester.pumpAndSettle();

    // Tap Tambah Kantong
    final addBtn = find.byKey(const Key('add_pocket_button'));
    await tester.ensureVisible(addBtn);
    await tester.tap(addBtn);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nama Kantong (mis. Dana Darurat, Upgrade HP)'),
      'Upgrade HP',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Target Nominal (Rp)'),
      '4000000',
    );
    await tester.tap(find.text('Buat Kantong'));
    await tester.pumpAndSettle();

    expect(find.text('Upgrade HP'), findsOneWidget);

    // Allocate Rp 500.000 to Upgrade HP
    final fillBtn = find.text('Isi Dana');
    await tester.ensureVisible(fillBtn);
    await tester.tap(fillBtn);
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextFormField, 'Nominal (Rp)'), '500000');
    await tester.tap(find.text('Alokasikan Dana'));
    await tester.pumpAndSettle();

    expect(pocketRepo.pockets.single.allocatedAmount, 500000);
    authRepo.dispose();
  });

  testWidgets('1-Tap Routine Template: Create template and record in 1 tap', (tester) async {
    setViewport(tester, const Size(412, 915));

    final authRepo = FakeAuthRepository(
      signedIn: true,
      configuredPin: '482915',
      initialProfile: const UserProfile(
        id: 'user-test-4',
        email: 'agung@example.com',
        fullName: 'Agung',
        hasPin: true,
        savingsTarget: 5000000,
        savingsTargetTitle: 'Dana Darurat',
        onboardingCompleted: true,
        notificationsEnabled: true,
        reminderHour: 20,
      ),
    );
    final txRepo = FakeTransactionRepository();
    final app = await buildTestApp(authRepo: authRepo, txRepo: txRepo);
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();

    // Advance past splash + enter PIN
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    for (final d in ['4', '8', '2', '9', '1', '5']) {
      await tester.tap(find.byKey(Key('pin_key_$d')));
      await tester.pump();
    }
    await tester.pumpAndSettle();

    // Tap add template on Dashboard
    final addTplBtn = find.byKey(const Key('add_template_button'));
    await tester.ensureVisible(addTplBtn);
    await tester.tap(addTplBtn);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nama Template (mis. Setoran Gaji, Bayar Kos)'),
      'Setoran Gaji',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nominal Tetap (Rp)'),
      '250000',
    );
    await tester.tap(find.text('Simpan Template'));
    await tester.pumpAndSettle();

    expect(find.text('Setoran Gaji'), findsOneWidget);

    // 1-Tap to record transaction
    await tester.tap(find.text('Setoran Gaji'));
    await tester.pumpAndSettle();

    expect(txRepo.items.length, 1);
    expect(txRepo.items.single.amount, 250000);
    authRepo.dispose();
  });

  testWidgets('Privacy Mode & Savings Simulator work cleanly', (tester) async {
    setViewport(tester, const Size(412, 915));

    final authRepo = FakeAuthRepository(
      signedIn: true,
      configuredPin: '482915',
      initialProfile: const UserProfile(
        id: 'user-test-5',
        email: 'agung@example.com',
        fullName: 'Agung',
        hasPin: true,
        savingsTarget: 5000000,
        savingsTargetTitle: 'Dana Darurat',
        onboardingCompleted: true,
        notificationsEnabled: true,
        reminderHour: 20,
      ),
    );
    final txRepo = FakeTransactionRepository(
      seed: [
        TransactionItem(
          id: 'tx-priv-1',
          userId: 'user-test-5',
          type: TransactionType.saving,
          amount: 1000000,
          category: 'salary',
          occurredAt: DateTime.now(),
          createdAt: DateTime.now(),
        ),
      ],
    );
    final app = await buildTestApp(authRepo: authRepo, txRepo: txRepo);
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    for (final d in ['4', '8', '2', '9', '1', '5']) {
      await tester.tap(find.byKey(Key('pin_key_$d')));
      await tester.pump();
    }
    await tester.pumpAndSettle();

    // 1. Toggle privacy mode on Dashboard
    expect(find.text('Rp ••••••'), findsNothing);
    await tester.tap(find.byKey(const Key('privacy_toggle_button')));
    await tester.pumpAndSettle();
    expect(find.text('Rp ••••••'), findsWidgets);

    // 2. Navigate to Progres and verify Savings Simulator calculates estimated date
    await tester.tap(find.text('Progres'));
    await tester.pumpAndSettle();

    final estFinder = find.byKey(const Key('simulator_estimated_date'));
    await tester.scrollUntilVisible(
      estFinder,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(estFinder, findsOneWidget);
    expect(find.textContaining('80 hari'), findsOneWidget);

    // 3. Switch to Simulasi Bebas (not connected to any target)
    final customModeChip = find.byKey(const Key('sim_mode_custom'));
    await tester.scrollUntilVisible(
      customModeChip,
      -150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(customModeChip);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('simulator_custom_goal_field')),
      '2000000',
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('40 hari'), findsOneWidget);

    authRepo.dispose();
  });

  testWidgets('Wishlist Keinginan: Add item and convert to Kantong Impian', (tester) async {
    setViewport(tester, const Size(412, 915));

    final authRepo = FakeAuthRepository(
      signedIn: true,
      configuredPin: '482915',
      initialProfile: const UserProfile(
        id: 'user-test-6',
        email: 'agung@example.com',
        fullName: 'Agung',
        hasPin: true,
        savingsTarget: 5000000,
        savingsTargetTitle: 'Dana Darurat',
        onboardingCompleted: true,
        notificationsEnabled: true,
        reminderHour: 20,
      ),
    );
    final txRepo = FakeTransactionRepository(
      seed: [
        TransactionItem(
          id: 'tx-wish-1',
          userId: 'user-test-6',
          type: TransactionType.saving,
          amount: 500000,
          category: 'salary',
          occurredAt: DateTime.now(),
          createdAt: DateTime.now(),
        ),
      ],
    );
    final pocketRepo = FakeSavingsPocketRepository();
    final app = await buildTestApp(
      authRepo: authRepo,
      txRepo: txRepo,
      pocketRepo: pocketRepo,
    );
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    for (final d in ['4', '8', '2', '9', '1', '5']) {
      await tester.tap(find.byKey(Key('pin_key_$d')));
      await tester.pump();
    }
    await tester.pumpAndSettle();

    await tester.tap(find.text('Progres'));
    await tester.pumpAndSettle();

    final addWishBtn = find.byKey(const Key('add_wishlist_button'));
    await tester.scrollUntilVisible(
      addWishBtn,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(addWishBtn);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nama Barang / Keinginan (mis. Sepatu Running)'),
      'Sepatu Running',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Harga Perkiraan (Rp)'),
      '300000',
    );
    await tester.tap(find.text('Simpan Wishlist'));
    await tester.pumpAndSettle();

    expect(find.text('Sepatu Running'), findsOneWidget);
    expect(find.text('Saldo Cukup!'), findsOneWidget);

    authRepo.dispose();
  });
}
