import 'dart:math' as math;
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:crypto/crypto.dart';
import 'package:local_auth/local_auth.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: 'https://xawbmipvblawexpcuuoc.supabase.co',
    publishableKey: 'sb_publishable_e3_mKHidQ9_usWiZanygqw_JLmRKbPz',
  );
  await FinanceRepository.instance.init();
  await AppSettingsController.instance.init();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AppSettingsController.instance;

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final lightScheme = ColorScheme.fromSeed(
          seedColor: const Color(0xFF1E8E3E),
          brightness: Brightness.light,
        );

        final darkScheme = ColorScheme.fromSeed(
          seedColor: const Color(0xFF1E8E3E),
          brightness: Brightness.dark,
        );

        return MaterialApp(
          title: 'My budget',
          debugShowCheckedModeBanner: false,
          themeMode: controller.themeMode,
          theme: ThemeData(
            useMaterial3: true,
            colorScheme: lightScheme,
            scaffoldBackgroundColor: const Color(0xFFF6FAF7),
            cardTheme: CardThemeData(
              elevation: 0,
              color: Colors.white,
              margin: EdgeInsets.zero,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
            inputDecorationTheme: InputDecorationTheme(
              filled: true,
              fillColor: const Color(0xFFF2F7F2),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: lightScheme.primary, width: 1.4),
              ),
            ),
          ),
          darkTheme: ThemeData(
            useMaterial3: true,
            colorScheme: darkScheme,
            scaffoldBackgroundColor: const Color(0xFF111614),
            cardTheme: CardThemeData(
              elevation: 0,
              color: const Color(0xFF1A221E),
              margin: EdgeInsets.zero,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
            inputDecorationTheme: InputDecorationTheme(
              filled: true,
              fillColor: const Color(0xFF222D27),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: darkScheme.primary, width: 1.4),
              ),
            ),
          ),
          home: AuthGate(
            child: AppLockGate(
              controller: controller,
              child: const BudgetAppShell(),
            ),
          ),
        );
      },
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final auth = Supabase.instance.client.auth;

    return StreamBuilder<Session?>(
      stream: auth.onAuthStateChange.map((event) => event.session),
      initialData: auth.currentSession,
      builder: (context, snapshot) {
        final session = snapshot.data;
        if (session == null) {
          return const LoginPage();
        }
        return child;
      },
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      _showSnack('Enter email and password.');
      return;
    }

    setState(() => _isLoading = true);
    try {
      await Supabase.instance.client.auth.signInWithPassword(
        email: email,
        password: password,
      );
    } on AuthException catch (e) {
      _showSnack(e.message);
    } catch (e) {
      _showSnack('Login failed: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _signUp() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      _showSnack('Enter email and password.');
      return;
    }

    setState(() => _isLoading = true);
    try {
      await Supabase.instance.client.auth.signUp(
        email: email,
        password: password,
      );
      _showSnack('Account created. You can now login.');
    } on AuthException catch (e) {
      _showSnack(e.message);
    } catch (e) {
      _showSnack('Sign up failed: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Login')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Welcome',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(labelText: 'Email'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _passwordController,
                      obscureText: true,
                      decoration: const InputDecoration(labelText: 'Password'),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton(
                            onPressed: _isLoading ? null : _login,
                            child: Text(
                              _isLoading ? 'Please wait...' : 'Login',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _isLoading ? null : _signUp,
                            child: const Text('Create account'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AppSettingsController extends ChangeNotifier {
  AppSettingsController._();

  static final AppSettingsController instance = AppSettingsController._();

  static const _themeModeKey = 'theme_mode_dark';
  static const _lockEnabledKey = 'lock_enabled';
  static const _biometricsEnabledKey = 'biometrics_enabled';
  static const _passcodeHashKey = 'passcode_hash';

  ThemeMode _themeMode = ThemeMode.light;
  bool _lockEnabled = false;
  bool _biometricsEnabled = false;
  String _passcodeHash = '';

  ThemeMode get themeMode => _themeMode;
  bool get isLockEnabled => _lockEnabled;
  bool get biometricsEnabled => _biometricsEnabled;
  bool get hasPasscode => _passcodeHash.isNotEmpty;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _themeMode = (prefs.getBool(_themeModeKey) ?? false)
        ? ThemeMode.dark
        : ThemeMode.light;
    _lockEnabled = prefs.getBool(_lockEnabledKey) ?? false;
    _biometricsEnabled = prefs.getBool(_biometricsEnabledKey) ?? false;
    _passcodeHash = prefs.getString(_passcodeHashKey) ?? '';
    notifyListeners();
  }

  Future<void> setDarkMode(bool isDark) async {
    _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_themeModeKey, isDark);
    notifyListeners();
  }

  Future<void> setLockEnabled(bool enabled) async {
    _lockEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_lockEnabledKey, enabled);
    notifyListeners();
  }

  Future<void> setBiometricsEnabled(bool enabled) async {
    _biometricsEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_biometricsEnabledKey, enabled);
    notifyListeners();
  }

  Future<void> setPasscode(String passcode) async {
    _passcodeHash = _hashPasscode(passcode);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_passcodeHashKey, _passcodeHash);
    notifyListeners();
  }

  Future<void> clearPasscode() async {
    _passcodeHash = '';
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_passcodeHashKey);
    notifyListeners();
  }

  bool verifyPasscode(String passcode) {
    return _passcodeHash.isNotEmpty && _hashPasscode(passcode) == _passcodeHash;
  }

  String _hashPasscode(String passcode) {
    return sha256.convert(utf8.encode(passcode)).toString();
  }
}

class SyncService {
  SyncService._();

  static final SyncService instance = SyncService._();
  static const _lastSyncAtKey = 'last_sync_at';

  static const _partialClearTables = <String>[
    'transactions',
    'investments',
    'savings_entries',
    'savings_goals',
    'quick_add_templates',
  ];

  Future<DateTime?> getLastSyncAt() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getInt(_lastSyncAtKey);
    if (raw == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(raw);
  }

  Future<void> syncAllLocalDataToSupabase({
    void Function(String message)? onLog,
  }) async {
    void emit(String message) {
      final line = '[${_formatTimeOnly(DateTime.now())}] $message';
      debugPrint(line);
      onLog?.call(line);
    }

    final client = Supabase.instance.client;
    emit('Starting local database export...');
    final dump = await FinanceRepository.instance.exportAllTables();

    final syncTargets = <String, List<Map<String, Object?>>>{
      'accounts': dump['accounts'] ?? const [],
      'transactions': dump['transactions'] ?? const [],
      'investments': dump['investments'] ?? const [],
      'savings_entries': dump['savings_entries'] ?? const [],
      'savings_goals': dump['savings_goals'] ?? const [],
      'quick_add_templates': dump['quick_add_templates'] ?? const [],
    };

    try {
      for (final entry in syncTargets.entries) {
        final table = entry.key;
        final rows = entry.value;
        emit('Table "$table": ${rows.length} row(s) to sync.');

        if (rows.isEmpty) {
          emit('Table "$table": skipped (no rows).');
          continue;
        }

        final payload = rows
            .map((row) => row.map((k, v) => MapEntry(k, v)))
            .toList();

        emit('Table "$table": sending upsert request...');
        await client.from(table).upsert(payload, onConflict: 'id');
        emit('Table "$table": sync successful.');
      }

      final prefs = await SharedPreferences.getInstance();
      final now = DateTime.now();
      await prefs.setInt(_lastSyncAtKey, now.millisecondsSinceEpoch);
      emit('Sync completed. Last sync timestamp updated.');
    } catch (e, st) {
      emit('Sync failed: $e');
      emit('Stacktrace: $st');
      rethrow;
    }
  }

  Future<void> clearAllDataEverywhere({
    void Function(String message)? onLog,
  }) async {
    void emit(String message) {
      final line = '[${_formatTimeOnly(DateTime.now())}] $message';
      debugPrint(line);
      onLog?.call(line);
    }

    final client = Supabase.instance.client;

    const remoteDeleteOrder = <String>[
      'transactions',
      'investments',
      'quick_add_templates',
      'savings_entries',
      'savings_goals',
      'accounts',
    ];

    try {
      emit('Starting remote database cleanup...');
      for (final table in remoteDeleteOrder) {
        emit('Table "$table": deleting rows...');
        await client.from(table).delete().gte('id', 0);
        emit('Table "$table": deleted.');
      }

      emit('Starting local database cleanup...');
      await FinanceRepository.instance.clearAllLocalData();
      emit('Local database cleanup completed.');

      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_lastSyncAtKey);
      emit('Last sync timestamp cleared.');
      emit('Clear-all completed successfully.');
    } catch (e, st) {
      emit('Clear-all failed: $e');
      emit('Stacktrace: $st');
      rethrow;
    }
  }

  Future<void> clearRecentDataEverywhereByDuration(
    Duration duration, {
    void Function(String message)? onLog,
  }) async {
    void emit(String message) {
      final line = '[${_formatTimeOnly(DateTime.now())}] $message';
      debugPrint(line);
      onLog?.call(line);
    }

    final client = Supabase.instance.client;
    final cutoffMs = DateTime.now().subtract(duration).millisecondsSinceEpoch;

    try {
      emit('Starting remote partial clear by duration...');
      for (final table in _partialClearTables) {
        emit('Table "$table": deleting rows with created_at >= $cutoffMs');
        await client.from(table).delete().gte('created_at', cutoffMs);
        emit('Table "$table": deleted matching rows.');
      }

      emit('Starting local partial clear by duration...');
      await FinanceRepository.instance.clearRecentLocalDataByDuration(duration);
      emit('Local partial clear completed.');
    } catch (e, st) {
      emit('Partial clear failed: $e');
      emit('Stacktrace: $st');
      rethrow;
    }
  }

  Future<void> clearRecentDataEverywhereByLastRecords(
    int recordCount, {
    void Function(String message)? onLog,
  }) async {
    void emit(String message) {
      final line = '[${_formatTimeOnly(DateTime.now())}] $message';
      debugPrint(line);
      onLog?.call(line);
    }

    final client = Supabase.instance.client;

    try {
      emit('Starting remote partial clear by last $recordCount records...');
      for (final table in _partialClearTables) {
        emit('Table "$table": selecting latest IDs...');
        final rows = await client
            .from(table)
            .select('id')
            .order('created_at', ascending: false)
            .limit(recordCount);

        final ids = (rows as List)
            .map((e) => e['id'])
            .whereType<num>()
            .map((e) => e.toInt())
            .toList();

        if (ids.isEmpty) {
          emit('Table "$table": no rows to delete.');
          continue;
        }

        emit('Table "$table": deleting ${ids.length} row(s).');
        await client.from(table).delete().inFilter('id', ids);
        emit('Table "$table": deleted.');
      }

      emit('Starting local partial clear by last records...');
      await FinanceRepository.instance.clearRecentLocalDataByLastRecords(
        recordCount,
      );
      emit('Local partial clear completed.');
    } catch (e, st) {
      emit('Partial clear failed: $e');
      emit('Stacktrace: $st');
      rethrow;
    }
  }
}

class SyncProgressPage extends StatefulWidget {
  const SyncProgressPage({super.key});

  @override
  State<SyncProgressPage> createState() => _SyncProgressPageState();
}

class _SyncProgressPageState extends State<SyncProgressPage> {
  final List<String> _logs = [];
  bool _isRunning = true;
  bool _isSuccess = false;

  @override
  void initState() {
    super.initState();
    _runSync();
  }

  Future<void> _runSync() async {
    try {
      await SyncService.instance.syncAllLocalDataToSupabase(
        onLog: (message) {
          if (!mounted) return;
          setState(() {
            _logs.add(message);
          });
        },
      );
      if (!mounted) return;
      setState(() {
        _isRunning = false;
        _isSuccess = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isRunning = false;
        _isSuccess = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sync Progress')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                if (_isRunning)
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else
                  Icon(
                    _isSuccess
                        ? Icons.check_circle_outline
                        : Icons.error_outline,
                    color: _isSuccess
                        ? const Color(0xFF2E7D32)
                        : const Color(0xFFC62828),
                  ),
                const SizedBox(width: 8),
                Text(
                  _isRunning
                      ? 'Sync is running...'
                      : _isSuccess
                      ? 'Sync completed successfully'
                      : 'Sync failed',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(14),
              itemCount: _logs.length,
              itemBuilder: (context, index) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: SelectableText(
                  _logs[index],
                  style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _isRunning
                    ? null
                    : () => Navigator.of(context).pop(_isSuccess),
                child: const Text('Close'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AppLockGate extends StatefulWidget {
  const AppLockGate({super.key, required this.controller, required this.child});

  final AppSettingsController controller;
  final Widget child;

  @override
  State<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends State<AppLockGate> with WidgetsBindingObserver {
  bool _locked = false;
  bool _wasBackgrounded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _locked = widget.controller.isLockEnabled;
    widget.controller.addListener(_onSettingsChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onSettingsChanged);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _onSettingsChanged() {
    if (!mounted) return;
    if (!widget.controller.isLockEnabled && _locked) {
      setState(() => _locked = false);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _wasBackgrounded = true;
      return;
    }

    if (state == AppLifecycleState.resumed &&
        _wasBackgrounded &&
        widget.controller.isLockEnabled) {
      _wasBackgrounded = false;
      if (mounted) {
        setState(() => _locked = true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_locked && widget.controller.isLockEnabled) {
      return UnlockPage(
        controller: widget.controller,
        onUnlocked: () {
          if (!mounted) return;
          setState(() => _locked = false);
        },
      );
    }

    return widget.child;
  }
}

class UnlockPage extends StatefulWidget {
  const UnlockPage({
    super.key,
    required this.controller,
    required this.onUnlocked,
  });

  final AppSettingsController controller;
  final VoidCallback onUnlocked;

  @override
  State<UnlockPage> createState() => _UnlockPageState();
}

class _UnlockPageState extends State<UnlockPage> {
  final _passcodeController = TextEditingController();
  final _auth = LocalAuthentication();

  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.controller.biometricsEnabled) {
        _unlockWithBiometrics();
      }
    });
  }

  @override
  void dispose() {
    _passcodeController.dispose();
    super.dispose();
  }

  Future<void> _unlockWithBiometrics() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      final success = await _auth.authenticate(
        localizedReason: 'Unlock My budget',
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
        ),
      );
      if (success) {
        widget.onUnlocked();
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = 'Biometric unlock not available. Use PIN/password.';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  void _unlockWithPasscode() {
    final passcode = _passcodeController.text.trim();
    final ok = widget.controller.verifyPasscode(passcode);

    if (ok) {
      widget.onUnlocked();
      return;
    }

    setState(() {
      _error = 'Wrong PIN/password. Try again.';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.lock_outline),
                          SizedBox(width: 8),
                          Text(
                            'Application locked',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Use fingerprint or your PIN/password to unlock.',
                        style: TextStyle(color: Colors.black54),
                      ),
                      const SizedBox(height: 16),
                      if (widget.controller.hasPasscode)
                        TextField(
                          controller: _passcodeController,
                          obscureText: true,
                          decoration: const InputDecoration(
                            labelText: 'PIN or password',
                          ),
                          onSubmitted: (_) => _unlockWithPasscode(),
                        ),
                      if (_error != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          _error!,
                          style: const TextStyle(color: Colors.red),
                        ),
                      ],
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          if (widget.controller.hasPasscode)
                            FilledButton(
                              onPressed: _busy ? null : _unlockWithPasscode,
                              child: const Text('Unlock'),
                            ),
                          if (widget.controller.biometricsEnabled)
                            OutlinedButton.icon(
                              onPressed: _busy ? null : _unlockWithBiometrics,
                              icon: const Icon(Icons.fingerprint),
                              label: const Text('Use fingerprint'),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key, required this.controller});

  final AppSettingsController controller;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _auth = LocalAuthentication();
  bool _biometricAvailable = false;
  bool _isClearingAllData = false;
  bool _isClearingPartialData = false;

  static const _clearDataOptions = <_ClearDataOption>[
    _ClearDataOption(
      label: 'Clear past 1 hour',
      subtitle: 'Remove records created in the last hour',
      duration: Duration(hours: 1),
    ),
    _ClearDataOption(
      label: 'Clear past 1 day',
      subtitle: 'Remove records created in the last 24 hours',
      duration: Duration(days: 1),
    ),
    _ClearDataOption(
      label: 'Clear past 1 week',
      subtitle: 'Remove records created in the last 7 days',
      duration: Duration(days: 7),
    ),
    _ClearDataOption(
      label: 'Clear last 10 records',
      subtitle: 'Remove 10 most recent records per data table',
      lastRecords: 10,
    ),
    _ClearDataOption(
      label: 'Clear last 5 records',
      subtitle: 'Remove 5 most recent records per data table',
      lastRecords: 5,
    ),
    _ClearDataOption(
      label: 'Clear last 2 records',
      subtitle: 'Remove 2 most recent records per data table',
      lastRecords: 2,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadBiometricAvailability();
  }

  Future<void> _loadBiometricAvailability() async {
    try {
      final canUse =
          await _auth.canCheckBiometrics || await _auth.isDeviceSupported();
      if (!mounted) return;
      setState(() => _biometricAvailable = canUse);
    } catch (_) {
      if (!mounted) return;
      setState(() => _biometricAvailable = false);
    }
  }

  Future<String?> _showPasscodeInputDialog(String title) async {
    final controller = TextEditingController();

    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'PIN or password'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _enableLockFlow() async {
    if (widget.controller.hasPasscode ||
        (widget.controller.biometricsEnabled && _biometricAvailable)) {
      await widget.controller.setLockEnabled(true);
      return;
    }

    if (_biometricAvailable) {
      final method = await showModalBottomSheet<String>(
        context: context,
        builder: (context) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.fingerprint),
                title: const Text('Use fingerprint/biometrics'),
                onTap: () => Navigator.pop(context, 'biometric'),
              ),
              ListTile(
                leading: const Icon(Icons.password_outlined),
                title: const Text('Set PIN/password'),
                onTap: () => Navigator.pop(context, 'passcode'),
              ),
            ],
          ),
        ),
      );

      if (!mounted) return;
      if (method == 'biometric') {
        await widget.controller.setBiometricsEnabled(true);
        await widget.controller.setLockEnabled(true);
        return;
      }
      if (method != 'passcode') return;
    }

    final passcode = await _showPasscodeInputDialog('Set PIN or password');
    if (passcode == null || passcode.isEmpty) return;

    await widget.controller.setPasscode(passcode);
    await widget.controller.setLockEnabled(true);
  }

  Future<void> _clearAllData() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear everything?'),
        content: const Text(
          'This will delete all finance data in local database and Supabase database. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Clear All'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isClearingAllData = true);
    try {
      await SyncService.instance.clearAllDataEverywhere();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('All local and remote data cleared.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Failed to clear data: $e')));
    } finally {
      if (mounted) {
        setState(() => _isClearingAllData = false);
      }
    }
  }

  Future<void> _clearDataWithOption() async {
    final selected = await showModalBottomSheet<_ClearDataOption>(
      context: context,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const ListTile(
              title: Text('Clear Data Options'),
              subtitle: Text('Choose what data to remove'),
            ),
            const Divider(height: 1),
            ..._clearDataOptions.map(
              (option) => ListTile(
                leading: const Icon(Icons.cleaning_services_outlined),
                title: Text(option.label),
                subtitle: Text(option.subtitle),
                onTap: () => Navigator.pop(context, option),
              ),
            ),
          ],
        ),
      ),
    );

    if (selected == null) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm clear data'),
        content: Text(
          'This will run: ${selected.label}.\n\nIt deletes matching records from local and Supabase databases. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Clear Data'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isClearingPartialData = true);
    try {
      if (selected.duration != null) {
        await SyncService.instance.clearRecentDataEverywhereByDuration(
          selected.duration!,
        );
      } else {
        await SyncService.instance.clearRecentDataEverywhereByLastRecords(
          selected.lastRecords!,
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Done: ${selected.label}')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Failed to clear data: $e')));
    } finally {
      if (mounted) {
        setState(() => _isClearingPartialData = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final darkMode = widget.controller.themeMode == ThemeMode.dark;

        return Scaffold(
          appBar: AppBar(title: const Text('Settings')),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: SwitchListTile(
                  title: const Text('Dark theme'),
                  subtitle: const Text('Switch between light and dark mode'),
                  value: darkMode,
                  onChanged: (value) => widget.controller.setDarkMode(value),
                ),
              ),
              const SizedBox(height: 10),
              Card(
                child: Column(
                  children: [
                    SwitchListTile(
                      title: const Text('Lock application'),
                      subtitle: const Text('Require unlock when opening app'),
                      value: widget.controller.isLockEnabled,
                      onChanged: (enabled) async {
                        if (!enabled) {
                          await widget.controller.setLockEnabled(false);
                          return;
                        }
                        await _enableLockFlow();
                      },
                    ),
                    ListTile(
                      title: const Text('Use fingerprint/biometrics'),
                      subtitle: Text(
                        _biometricAvailable
                            ? 'Use biometric unlock if available'
                            : 'Biometric authentication not available on this device',
                      ),
                      trailing: Switch(
                        value: widget.controller.biometricsEnabled,
                        onChanged: !_biometricAvailable
                            ? null
                            : (value) async {
                                await widget.controller.setBiometricsEnabled(
                                  value,
                                );
                                if (value) {
                                  await widget.controller.setLockEnabled(true);
                                }
                              },
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.password_outlined),
                      title: Text(
                        widget.controller.hasPasscode
                            ? 'Change PIN/password'
                            : 'Set PIN/password',
                      ),
                      onTap: () async {
                        final value = await _showPasscodeInputDialog(
                          widget.controller.hasPasscode
                              ? 'Change PIN or password'
                              : 'Set PIN or password',
                        );
                        if (value == null || value.isEmpty) return;
                        await widget.controller.setPasscode(value);
                        await widget.controller.setLockEnabled(true);
                      },
                    ),
                    if (widget.controller.hasPasscode)
                      ListTile(
                        leading: const Icon(Icons.delete_outline),
                        title: const Text('Remove PIN/password'),
                        onTap: () async {
                          await widget.controller.clearPasscode();
                          if (!widget.controller.biometricsEnabled) {
                            await widget.controller.setLockEnabled(false);
                          }
                        },
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Card(
                child: ListTile(
                  enabled: !_isClearingPartialData,
                  leading: _isClearingPartialData
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.cleaning_services_outlined),
                  title: Text(
                    _isClearingPartialData
                        ? 'Clearing selected data...'
                        : 'Clear data',
                  ),
                  subtitle: const Text(
                    'Choose a specific time or recent-record range to clear',
                  ),
                  onTap: _isClearingPartialData ? null : _clearDataWithOption,
                ),
              ),
              const SizedBox(height: 10),
              Card(
                child: ListTile(
                  enabled: !_isClearingAllData,
                  leading: _isClearingAllData
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.delete_forever_outlined),
                  title: Text(
                    _isClearingAllData
                        ? 'Clearing all data...'
                        : 'Clear all data',
                  ),
                  subtitle: const Text(
                    'Delete everything from local DB and Supabase DB',
                  ),
                  onTap: _isClearingAllData ? null : _clearAllData,
                ),
              ),
              const SizedBox(height: 10),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.logout),
                  title: const Text('Logout'),
                  subtitle: const Text('Sign out from this account'),
                  onTap: () async {
                    await Supabase.instance.client.auth.signOut();
                    if (!mounted) return;
                    Navigator.of(context).pop();
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ClearDataOption {
  const _ClearDataOption({
    required this.label,
    required this.subtitle,
    this.duration,
    this.lastRecords,
  }) : assert(
         (duration != null && lastRecords == null) ||
             (duration == null && lastRecords != null),
         'Use either duration or lastRecords',
       );

  final String label;
  final String subtitle;
  final Duration? duration;
  final int? lastRecords;
}

class BudgetAppShell extends StatefulWidget {
  const BudgetAppShell({super.key});

  @override
  State<BudgetAppShell> createState() => _BudgetAppShellState();
}

class _BudgetAppShellState extends State<BudgetAppShell> {
  int _index = 0;
  int _refreshTick = 0;

  void _triggerRefresh() {
    setState(() {
      _refreshTick++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final settings = AppSettingsController.instance;

    final pages = [
      SummaryPage(refreshTick: _refreshTick),
      IncomeExpensePage(
        refreshTick: _refreshTick,
        onDataChanged: _triggerRefresh,
      ),
      InvestmentsPage(
        refreshTick: _refreshTick,
        onDataChanged: _triggerRefresh,
      ),
      SavingsPage(refreshTick: _refreshTick, onDataChanged: _triggerRefresh),
      ReportsPage(refreshTick: _refreshTick),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('My budget'),
        centerTitle: false,
        actions: [
          IconButton(
            onPressed: () async {
              final changed = await Navigator.of(context).push<bool>(
                MaterialPageRoute(builder: (_) => const QuickAddPage()),
              );
              if (!mounted) return;
              if (changed == true) {
                _triggerRefresh();
              }
            },
            tooltip: 'Quick Add',
            icon: const Icon(Icons.flash_on_outlined),
          ),
          IconButton(
            onPressed: () async {
              await Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => SettingsPage(controller: settings),
                ),
              );
              if (!mounted) return;
              setState(() {});
            },
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(padding: const EdgeInsets.all(16), child: pages[_index]),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (value) => setState(() => _index = value),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            label: 'Summary',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            label: 'I/E',
          ),
          NavigationDestination(
            icon: Icon(Icons.trending_up_outlined),
            label: 'Investments',
          ),
          NavigationDestination(
            icon: Icon(Icons.savings_outlined),
            label: 'Savings',
          ),
          NavigationDestination(
            icon: Icon(Icons.pie_chart_outline),
            label: 'Reports',
          ),
        ],
      ),
    );
  }
}

enum AccountType {
  income,
  expense,
  investment;

  String get dbValue => switch (this) {
    AccountType.income => 'income',
    AccountType.expense => 'expense',
    AccountType.investment => 'investment',
  };

  String get label => switch (this) {
    AccountType.income => 'Income',
    AccountType.expense => 'Expense',
    AccountType.investment => 'Investment',
  };
}

class FinanceAccount {
  const FinanceAccount({
    required this.id,
    required this.name,
    required this.type,
  });

  final int id;
  final String name;
  final AccountType type;

  factory FinanceAccount.fromMap(Map<String, Object?> map) {
    final rawType = map['type'] as String;
    final type = AccountType.values.firstWhere((e) => e.dbValue == rawType);
    return FinanceAccount(
      id: map['id'] as int,
      name: map['name'] as String,
      type: type,
    );
  }
}

class TransactionLog {
  const TransactionLog({
    required this.name,
    required this.amount,
    required this.kind,
    required this.accountName,
    required this.createdAt,
  });

  final String name;
  final double amount;
  final AccountType kind;
  final String accountName;
  final DateTime createdAt;
}

class InvestmentLog {
  const InvestmentLog({
    required this.amount,
    required this.accountName,
    required this.note,
    required this.createdAt,
  });

  final double amount;
  final String accountName;
  final String? note;
  final DateTime createdAt;
}

class ExpenseBreakdownItem {
  const ExpenseBreakdownItem({required this.accountName, required this.total});

  final String accountName;
  final double total;
}

enum TimeFilter { last24Hours, last2Days, lastWeek, lastMonth, custom }

class DateRangeFilter {
  const DateRangeFilter({required this.start, required this.end});

  final DateTime start;
  final DateTime end;
}

class SummaryData {
  const SummaryData({
    required this.spentInRange,
    required this.incomeInRange,
    required this.totalIncome,
    required this.totalExpenses,
    required this.totalInvestedInRange,
    required this.totalSavingsInRange,
    required this.expenseBreakdown,
  });

  final double spentInRange;
  final double incomeInRange;
  final double totalIncome;
  final double totalExpenses;
  final double totalInvestedInRange;
  final double totalSavingsInRange;
  final List<ExpenseBreakdownItem> expenseBreakdown;
}

class DayExpenseData {
  const DayExpenseData({required this.dayLabel, required this.total});

  final String dayLabel;
  final double total;
}

class ReportData {
  const ReportData({
    required this.totalExpenses,
    required this.totalIncome,
    required this.expenseBreakdown,
    required this.expenseByDay,
  });

  final double totalExpenses;
  final double totalIncome;
  final List<ExpenseBreakdownItem> expenseBreakdown;
  final List<DayExpenseData> expenseByDay;
}

class SavingsGoal {
  const SavingsGoal({
    required this.id,
    required this.name,
    required this.target,
  });

  final int id;
  final String name;
  final double target;

  factory SavingsGoal.fromMap(Map<String, Object?> map) {
    return SavingsGoal(
      id: map['id'] as int,
      name: map['name'] as String,
      target: (map['target'] as num).toDouble(),
    );
  }
}

class QuickAddTemplate {
  const QuickAddTemplate({
    required this.id,
    required this.name,
    required this.amount,
    required this.kind,
    required this.accountId,
    required this.accountName,
  });

  final int id;
  final String name;
  final double amount;
  final AccountType kind;
  final int accountId;
  final String accountName;

  factory QuickAddTemplate.fromMap(Map<String, Object?> map) {
    final rawType = map['kind'] as String;
    final kind = AccountType.values.firstWhere((e) => e.dbValue == rawType);
    return QuickAddTemplate(
      id: map['id'] as int,
      name: map['name'] as String,
      amount: (map['amount'] as num).toDouble(),
      kind: kind,
      accountId: map['account_id'] as int,
      accountName: map['account_name'] as String,
    );
  }
}

class FinanceRepository {
  FinanceRepository._();
  static final FinanceRepository instance = FinanceRepository._();

  Database? _db;

  Future<void> init() async {
    if (_db != null) return;

    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, 'budget_flow.db');

    _db = await openDatabase(
      path,
      version: 3,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE accounts (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            type TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE transactions (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            amount REAL NOT NULL,
            kind TEXT NOT NULL,
            account_id INTEGER NOT NULL,
            created_at INTEGER NOT NULL,
            FOREIGN KEY(account_id) REFERENCES accounts(id)
          )
        ''');

        await db.execute('''
          CREATE TABLE investments (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            account_id INTEGER NOT NULL,
            amount REAL NOT NULL,
            note TEXT,
            created_at INTEGER NOT NULL,
            FOREIGN KEY(account_id) REFERENCES accounts(id)
          )
        ''');

        await db.execute('''
          CREATE TABLE savings_entries (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            amount REAL NOT NULL,
            note TEXT,
            created_at INTEGER NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE savings_goals (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            target REAL NOT NULL,
            created_at INTEGER NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE quick_add_templates (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            amount REAL NOT NULL,
            kind TEXT NOT NULL,
            account_id INTEGER NOT NULL,
            created_at INTEGER NOT NULL,
            FOREIGN KEY(account_id) REFERENCES accounts(id)
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS savings_entries (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              amount REAL NOT NULL,
              note TEXT,
              created_at INTEGER NOT NULL
            )
          ''');

          await db.execute('''
            CREATE TABLE IF NOT EXISTS savings_goals (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              name TEXT NOT NULL,
              target REAL NOT NULL,
              created_at INTEGER NOT NULL
            )
          ''');
        }

        if (oldVersion < 3) {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS quick_add_templates (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              name TEXT NOT NULL,
              amount REAL NOT NULL,
              kind TEXT NOT NULL,
              account_id INTEGER NOT NULL,
              created_at INTEGER NOT NULL,
              FOREIGN KEY(account_id) REFERENCES accounts(id)
            )
          ''');
        }
      },
    );
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }

  Database get _database {
    final db = _db;
    if (db == null) {
      throw StateError('Database not initialized. Call init() first.');
    }
    return db;
  }

  Future<Map<String, List<Map<String, Object?>>>> exportAllTables() async {
    final accounts = await _database.query('accounts');
    final transactions = await _database.query('transactions');
    final investments = await _database.query('investments');
    final savingsEntries = await _database.query('savings_entries');
    final savingsGoals = await _database.query('savings_goals');
    final quickAdds = await _database.query('quick_add_templates');

    return {
      'accounts': accounts,
      'transactions': transactions,
      'investments': investments,
      'savings_entries': savingsEntries,
      'savings_goals': savingsGoals,
      'quick_add_templates': quickAdds,
    };
  }

  Future<void> clearAllLocalData() async {
    await _database.transaction((txn) async {
      await txn.delete('transactions');
      await txn.delete('investments');
      await txn.delete('quick_add_templates');
      await txn.delete('savings_entries');
      await txn.delete('savings_goals');
      await txn.delete('accounts');

      await txn.execute(
        "DELETE FROM sqlite_sequence WHERE name IN ('transactions','investments','quick_add_templates','savings_entries','savings_goals','accounts')",
      );
    });
  }

  Future<void> clearRecentLocalDataByDuration(Duration duration) async {
    final cutoffMs = DateTime.now().subtract(duration).millisecondsSinceEpoch;
    await _database.transaction((txn) async {
      await txn.delete(
        'transactions',
        where: 'created_at >= ?',
        whereArgs: [cutoffMs],
      );
      await txn.delete(
        'investments',
        where: 'created_at >= ?',
        whereArgs: [cutoffMs],
      );
      await txn.delete(
        'quick_add_templates',
        where: 'created_at >= ?',
        whereArgs: [cutoffMs],
      );
      await txn.delete(
        'savings_entries',
        where: 'created_at >= ?',
        whereArgs: [cutoffMs],
      );
      await txn.delete(
        'savings_goals',
        where: 'created_at >= ?',
        whereArgs: [cutoffMs],
      );
    });
  }

  Future<void> clearRecentLocalDataByLastRecords(int recordCount) async {
    if (recordCount <= 0) return;

    Future<void> deleteLatest(String table, DatabaseExecutor txn) async {
      final rows = await txn.query(
        table,
        columns: ['id'],
        orderBy: 'created_at DESC',
        limit: recordCount,
      );
      if (rows.isEmpty) return;

      final ids = rows
          .map((row) => row['id'])
          .whereType<num>()
          .map((e) => e.toInt())
          .toList();
      if (ids.isEmpty) return;

      final placeholders = List.filled(ids.length, '?').join(',');
      await txn.delete(table, where: 'id IN ($placeholders)', whereArgs: ids);
    }

    await _database.transaction((txn) async {
      await deleteLatest('transactions', txn);
      await deleteLatest('investments', txn);
      await deleteLatest('quick_add_templates', txn);
      await deleteLatest('savings_entries', txn);
      await deleteLatest('savings_goals', txn);
    });
  }

  Future<int> addAccount({required String name, required AccountType type}) {
    return _database.insert('accounts', {
      'name': name.trim(),
      'type': type.dbValue,
    });
  }

  Future<List<FinanceAccount>> getAccounts(AccountType type) async {
    final rows = await _database.query(
      'accounts',
      where: 'type = ?',
      whereArgs: [type.dbValue],
      orderBy: 'name COLLATE NOCASE ASC',
    );
    return rows.map(FinanceAccount.fromMap).toList();
  }

  Future<void> addIncomeExpenseTransaction({
    required int accountId,
    required String name,
    required double amount,
    required AccountType kind,
  }) async {
    if (kind != AccountType.income && kind != AccountType.expense) {
      throw ArgumentError('Kind must be income or expense.');
    }

    await _database.insert('transactions', {
      'name': name.trim(),
      'amount': amount,
      'kind': kind.dbValue,
      'account_id': accountId,
      'created_at': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<void> addInvestment({
    required int accountId,
    required double amount,
    String? note,
  }) async {
    await _database.insert('investments', {
      'account_id': accountId,
      'amount': amount,
      'note': note?.trim(),
      'created_at': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<List<InvestmentLog>> getRecentInvestments({int limit = 30}) async {
    final rows = await _database.rawQuery(
      '''
      SELECT i.amount AS amount,
             i.note AS note,
             i.created_at AS created_at,
             a.name AS account_name
      FROM investments i
      JOIN accounts a ON a.id = i.account_id
      ORDER BY i.created_at DESC
      LIMIT ?
      ''',
      [limit],
    );

    return rows
        .map(
          (row) => InvestmentLog(
            amount: (row['amount'] as num).toDouble(),
            accountName: row['account_name'] as String,
            note: row['note'] as String?,
            createdAt: DateTime.fromMillisecondsSinceEpoch(
              row['created_at'] as int,
            ),
          ),
        )
        .toList();
  }

  Future<void> addSavings({required double amount, String? note}) async {
    await _database.insert('savings_entries', {
      'amount': amount,
      'note': note?.trim(),
      'created_at': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<void> addSavingsGoal({
    required String name,
    required double target,
  }) async {
    await _database.insert('savings_goals', {
      'name': name.trim(),
      'target': target,
      'created_at': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<void> addQuickAddTemplate({
    required String name,
    required double amount,
    required AccountType kind,
    required int accountId,
  }) async {
    if (kind != AccountType.income && kind != AccountType.expense) {
      throw ArgumentError('Quick add supports income/expense only.');
    }

    await _database.insert('quick_add_templates', {
      'name': name.trim(),
      'amount': amount,
      'kind': kind.dbValue,
      'account_id': accountId,
      'created_at': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<List<QuickAddTemplate>> getQuickAddTemplates() async {
    final rows = await _database.rawQuery('''
      SELECT q.id AS id,
             q.name AS name,
             q.amount AS amount,
             q.kind AS kind,
             q.account_id AS account_id,
             a.name AS account_name
      FROM quick_add_templates q
      JOIN accounts a ON a.id = q.account_id
      ORDER BY q.created_at DESC
    ''');

    return rows.map(QuickAddTemplate.fromMap).toList();
  }

  Future<void> runQuickAddTemplate(QuickAddTemplate template) {
    return addIncomeExpenseTransaction(
      accountId: template.accountId,
      name: template.name,
      amount: template.amount,
      kind: template.kind,
    );
  }

  Future<double> getTotalSavings() async {
    final row = await _database.rawQuery(
      'SELECT COALESCE(SUM(amount), 0) AS total FROM savings_entries',
    );
    return ((row.first['total'] as num?) ?? 0).toDouble();
  }

  Future<List<SavingsGoal>> getSavingsGoals() async {
    final rows = await _database.query(
      'savings_goals',
      orderBy: 'created_at DESC',
    );
    return rows.map(SavingsGoal.fromMap).toList();
  }

  Future<List<TransactionLog>> getRecentTransactions({int limit = 8}) async {
    final rows = await _database.rawQuery(
      '''
      SELECT t.name AS name, t.amount AS amount, t.kind AS kind,
             t.created_at AS created_at, a.name AS account_name
      FROM transactions t
      JOIN accounts a ON a.id = t.account_id
      ORDER BY t.created_at DESC
      LIMIT ?
      ''',
      [limit],
    );

    return rows.map((row) {
      final kind = AccountType.values.firstWhere(
        (e) => e.dbValue == row['kind'],
      );
      return TransactionLog(
        name: row['name'] as String,
        amount: (row['amount'] as num).toDouble(),
        kind: kind,
        accountName: row['account_name'] as String,
        createdAt: DateTime.fromMillisecondsSinceEpoch(
          row['created_at'] as int,
        ),
      );
    }).toList();
  }

  int _toEpochMsStart(DateTime value) {
    final normalized = DateTime(value.year, value.month, value.day);
    return normalized.millisecondsSinceEpoch;
  }

  int _toEpochMsEnd(DateTime value) {
    final normalized = DateTime(
      value.year,
      value.month,
      value.day,
      23,
      59,
      59,
      999,
    );
    return normalized.millisecondsSinceEpoch;
  }

  Future<SummaryData> getSummaryData({
    required DateTime start,
    required DateTime end,
  }) async {
    final startMs = _toEpochMsStart(start);
    final endMs = _toEpochMsEnd(end);

    final spent24Row = await _database.rawQuery(
      'SELECT COALESCE(SUM(amount), 0) AS total FROM transactions WHERE kind = ? AND created_at BETWEEN ? AND ?',
      [AccountType.expense.dbValue, startMs, endMs],
    );

    final income24Row = await _database.rawQuery(
      'SELECT COALESCE(SUM(amount), 0) AS total FROM transactions WHERE kind = ? AND created_at BETWEEN ? AND ?',
      [AccountType.income.dbValue, startMs, endMs],
    );

    final incomeTotalRow = await _database.rawQuery(
      'SELECT COALESCE(SUM(amount), 0) AS total FROM transactions WHERE kind = ? AND created_at BETWEEN ? AND ?',
      [AccountType.income.dbValue, startMs, endMs],
    );

    final expenseTotalRow = await _database.rawQuery(
      'SELECT COALESCE(SUM(amount), 0) AS total FROM transactions WHERE kind = ? AND created_at BETWEEN ? AND ?',
      [AccountType.expense.dbValue, startMs, endMs],
    );

    final investedTotalRow = await _database.rawQuery(
      'SELECT COALESCE(SUM(amount), 0) AS total FROM investments WHERE created_at BETWEEN ? AND ?',
      [startMs, endMs],
    );

    final savingsTotalRow = await _database.rawQuery(
      'SELECT COALESCE(SUM(amount), 0) AS total FROM savings_entries WHERE created_at BETWEEN ? AND ?',
      [startMs, endMs],
    );

    final breakdownRows = await _database.rawQuery(
      '''
      SELECT a.name AS account_name, COALESCE(SUM(t.amount), 0) AS total
      FROM accounts a
      LEFT JOIN transactions t ON t.account_id = a.id AND t.kind = ?
          AND t.created_at BETWEEN ? AND ?
      WHERE a.type = ?
      GROUP BY a.id, a.name
      HAVING total > 0
      ORDER BY total DESC
    ''',
      [
        AccountType.expense.dbValue,
        startMs,
        endMs,
        AccountType.expense.dbValue,
      ],
    );

    return SummaryData(
      spentInRange: ((spent24Row.first['total'] as num?) ?? 0).toDouble(),
      incomeInRange: ((income24Row.first['total'] as num?) ?? 0).toDouble(),
      totalIncome: ((incomeTotalRow.first['total'] as num?) ?? 0).toDouble(),
      totalExpenses: ((expenseTotalRow.first['total'] as num?) ?? 0).toDouble(),
      totalInvestedInRange: ((investedTotalRow.first['total'] as num?) ?? 0)
          .toDouble(),
      totalSavingsInRange: ((savingsTotalRow.first['total'] as num?) ?? 0)
          .toDouble(),
      expenseBreakdown: breakdownRows
          .map(
            (row) => ExpenseBreakdownItem(
              accountName: row['account_name'] as String,
              total: (row['total'] as num).toDouble(),
            ),
          )
          .toList(),
    );
  }

  Future<ReportData> getReportData({
    required DateTime start,
    required DateTime end,
  }) async {
    final startMs = _toEpochMsStart(start);
    final endMs = _toEpochMsEnd(end);

    final totals = await _database.rawQuery(
      '''
      SELECT
        COALESCE(SUM(CASE WHEN kind = 'expense' THEN amount ELSE 0 END), 0) AS expense_total,
        COALESCE(SUM(CASE WHEN kind = 'income' THEN amount ELSE 0 END), 0) AS income_total
      FROM transactions
      WHERE created_at BETWEEN ? AND ?
      ''',
      [startMs, endMs],
    );

    final breakdownRows = await _database.rawQuery(
      '''
      SELECT a.name AS account_name, COALESCE(SUM(t.amount), 0) AS total
      FROM transactions t
      JOIN accounts a ON a.id = t.account_id
      WHERE t.kind = ? AND t.created_at BETWEEN ? AND ?
      GROUP BY a.id, a.name
      HAVING total > 0
      ORDER BY total DESC
      ''',
      [AccountType.expense.dbValue, startMs, endMs],
    );

    final byDayRows = await _database.rawQuery(
      '''
      SELECT strftime('%m/%d', datetime(created_at / 1000, 'unixepoch')) AS day_label,
             COALESCE(SUM(amount), 0) AS total
      FROM transactions
      WHERE kind = ? AND created_at BETWEEN ? AND ?
      GROUP BY day_label
      ORDER BY MIN(created_at) ASC
      ''',
      [AccountType.expense.dbValue, startMs, endMs],
    );

    return ReportData(
      totalExpenses: ((totals.first['expense_total'] as num?) ?? 0).toDouble(),
      totalIncome: ((totals.first['income_total'] as num?) ?? 0).toDouble(),
      expenseBreakdown: breakdownRows
          .map(
            (row) => ExpenseBreakdownItem(
              accountName: row['account_name'] as String,
              total: (row['total'] as num).toDouble(),
            ),
          )
          .toList(),
      expenseByDay: byDayRows
          .map(
            (row) => DayExpenseData(
              dayLabel: row['day_label'] as String? ?? '-',
              total: (row['total'] as num).toDouble(),
            ),
          )
          .toList(),
    );
  }
}

class SummaryPage extends StatefulWidget {
  const SummaryPage({super.key, required this.refreshTick});
  final int refreshTick;

  @override
  State<SummaryPage> createState() => _SummaryPageState();
}

class _SummaryPageState extends State<SummaryPage> {
  TimeFilter _selectedFilter = TimeFilter.last24Hours;
  DateTimeRange? _customRange;
  late Future<SummaryData> _summaryFuture;
  DateTime? _lastSyncAt;
  bool _isSyncing = false;

  DateRangeFilter get _activeDateRange {
    final now = DateTime.now();
    return switch (_selectedFilter) {
      TimeFilter.last24Hours => DateRangeFilter(
        start: now.subtract(const Duration(hours: 24)),
        end: now,
      ),
      TimeFilter.last2Days => DateRangeFilter(
        start: now.subtract(const Duration(days: 2)),
        end: now,
      ),
      TimeFilter.lastWeek => DateRangeFilter(
        start: now.subtract(const Duration(days: 7)),
        end: now,
      ),
      TimeFilter.lastMonth => DateRangeFilter(
        start: now.subtract(const Duration(days: 30)),
        end: now,
      ),
      TimeFilter.custom => DateRangeFilter(
        start: _customRange?.start ?? now.subtract(const Duration(days: 7)),
        end: _customRange?.end ?? now,
      ),
    };
  }

  String get _filterLabel {
    if (_selectedFilter == TimeFilter.custom && _customRange != null) {
      return '${_formatDateShort(_customRange!.start)} - ${_formatDateShort(_customRange!.end)}';
    }
    return switch (_selectedFilter) {
      TimeFilter.last24Hours => 'Last 24 hours',
      TimeFilter.last2Days => 'Last 2 days',
      TimeFilter.lastWeek => 'Last week',
      TimeFilter.lastMonth => 'Last month',
      TimeFilter.custom => 'Custom date',
    };
  }

  Future<void> _refreshSummary() async {
    final range = _activeDateRange;
    setState(() {
      _summaryFuture = FinanceRepository.instance.getSummaryData(
        start: range.start,
        end: range.end,
      );
    });
    await _summaryFuture;
  }

  Future<void> _loadLastSyncAt() async {
    final syncAt = await SyncService.instance.getLastSyncAt();
    if (!mounted) return;
    setState(() {
      _lastSyncAt = syncAt;
    });
  }

  Future<void> _syncDataNow() async {
    if (_isSyncing) return;
    setState(() => _isSyncing = true);

    try {
      final success = await Navigator.of(
        context,
      ).push<bool>(MaterialPageRoute(builder: (_) => const SyncProgressPage()));

      if (success == true) {
        await _loadLastSyncAt();
        await _refreshSummary();
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            success == true ? 'Sync completed successfully.' : 'Sync failed.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Sync failed: $e')));
    } finally {
      if (mounted) {
        setState(() => _isSyncing = false);
      }
    }
  }

  Future<void> _changeFilter(TimeFilter filter) async {
    if (filter == TimeFilter.custom) {
      final picked = await showDateRangePicker(
        context: context,
        firstDate: DateTime(2020),
        lastDate: DateTime(2100),
        initialDateRange:
            _customRange ??
            DateTimeRange(
              start: DateTime.now().subtract(const Duration(days: 7)),
              end: DateTime.now(),
            ),
      );
      if (picked == null) return;
      _customRange = picked;
    }

    _selectedFilter = filter;
    await _refreshSummary();
  }

  @override
  void initState() {
    super.initState();
    final range = _activeDateRange;
    _summaryFuture = FinanceRepository.instance.getSummaryData(
      start: range.start,
      end: range.end,
    );
    _loadLastSyncAt();
  }

  @override
  void didUpdateWidget(covariant SummaryPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshTick != widget.refreshTick) {
      _refreshSummary();
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<SummaryData>(
      future: _summaryFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        final data = snapshot.data!;

        return RefreshIndicator(
          onRefresh: _refreshSummary,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Last Sync',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _lastSyncAt == null
                                  ? 'Not synced yet'
                                  : _formatDateTimeFull(_lastSyncAt!),
                              style: TextStyle(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      FilledButton.icon(
                        onPressed: _isSyncing ? null : _syncDataNow,
                        icon: _isSyncing
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.sync),
                        label: Text(_isSyncing ? 'Syncing...' : 'Sync Data'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text('Filter', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _filterChip(TimeFilter.last24Hours, 'Last 24 hours'),
                  _filterChip(TimeFilter.last2Days, 'Last 2 days'),
                  _filterChip(TimeFilter.lastWeek, 'Last week'),
                  _filterChip(TimeFilter.lastMonth, 'Last month'),
                  _filterChip(TimeFilter.custom, 'Custom date'),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Showing: $_filterLabel',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              _summaryRow([
                _summaryCard(
                  'Spent ($_filterLabel)',
                  _money(data.spentInRange),
                  Icons.arrow_downward,
                  const Color(0xFFC62828),
                ),
                _summaryCard(
                  'Income ($_filterLabel)',
                  _money(data.incomeInRange),
                  Icons.arrow_upward,
                  const Color(0xFF2E7D32),
                ),
              ]),
              const SizedBox(height: 12),
              _summaryRow([
                _summaryCard(
                  'Income Total',
                  _money(data.totalIncome),
                  Icons.account_balance_wallet_outlined,
                  const Color(0xFF2E7D32),
                ),
                _summaryCard(
                  'Expense Total',
                  _money(data.totalExpenses),
                  Icons.money_off_csred_outlined,
                  const Color(0xFFD84315),
                ),
              ]),
              const SizedBox(height: 12),
              _summaryRow([
                _summaryCard(
                  'Invested ($_filterLabel)',
                  _money(data.totalInvestedInRange),
                  Icons.trending_up_outlined,
                  const Color(0xFF1565C0),
                ),
                _summaryCard(
                  'Savings ($_filterLabel)',
                  _money(data.totalSavingsInRange),
                  Icons.savings_outlined,
                  const Color(0xFF2E7D32),
                ),
              ]),
              const SizedBox(height: 16),
              Text(
                'Expense Accounts',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 10),
              if (data.expenseBreakdown.isEmpty)
                _emptyCard('No expenses yet. Add one from Income & Expenses.')
              else
                ...data.expenseBreakdown.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Card(
                      child: ListTile(
                        title: Text(item.accountName),
                        trailing: Text(
                          _money(item.total),
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _filterChip(TimeFilter value, String label) {
    return ChoiceChip(
      label: Text(label),
      selected: _selectedFilter == value,
      onSelected: (_) {
        _changeFilter(value);
      },
    );
  }

  Widget _summaryRow(List<Widget> children) {
    return Row(
      children: [
        Expanded(child: children[0]),
        const SizedBox(width: 12),
        Expanded(child: children[1]),
      ],
    );
  }

  Widget _summaryCard(
    String title,
    String value,
    IconData icon,
    Color iconColor, {
    bool fullWidth = false,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: iconColor),
            const SizedBox(height: 14),
            Text(
              title,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            if (fullWidth) const SizedBox(height: 4),
          ],
        ),
      ),
    );
  }

  Widget _emptyCard(String text) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          text,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key, required this.refreshTick});

  final int refreshTick;

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  TimeFilter _selectedFilter = TimeFilter.lastMonth;
  DateTimeRange? _customRange;
  late Future<ReportData> _reportFuture;

  DateRangeFilter get _activeDateRange {
    final now = DateTime.now();
    return switch (_selectedFilter) {
      TimeFilter.last24Hours => DateRangeFilter(
        start: now.subtract(const Duration(hours: 24)),
        end: now,
      ),
      TimeFilter.last2Days => DateRangeFilter(
        start: now.subtract(const Duration(days: 2)),
        end: now,
      ),
      TimeFilter.lastWeek => DateRangeFilter(
        start: now.subtract(const Duration(days: 7)),
        end: now,
      ),
      TimeFilter.lastMonth => DateRangeFilter(
        start: now.subtract(const Duration(days: 30)),
        end: now,
      ),
      TimeFilter.custom => DateRangeFilter(
        start: _customRange?.start ?? now.subtract(const Duration(days: 7)),
        end: _customRange?.end ?? now,
      ),
    };
  }

  String get _filterLabel {
    if (_selectedFilter == TimeFilter.custom && _customRange != null) {
      return '${_formatDateShort(_customRange!.start)} - ${_formatDateShort(_customRange!.end)}';
    }
    return switch (_selectedFilter) {
      TimeFilter.last24Hours => 'Last 24 hours',
      TimeFilter.last2Days => 'Last 2 days',
      TimeFilter.lastWeek => 'Last week',
      TimeFilter.lastMonth => 'Last month',
      TimeFilter.custom => 'Custom date',
    };
  }

  Future<void> _refreshReport() async {
    final range = _activeDateRange;
    setState(() {
      _reportFuture = FinanceRepository.instance.getReportData(
        start: range.start,
        end: range.end,
      );
    });
    await _reportFuture;
  }

  Future<void> _changeFilter(TimeFilter filter) async {
    if (filter == TimeFilter.custom) {
      final picked = await showDateRangePicker(
        context: context,
        firstDate: DateTime(2020),
        lastDate: DateTime(2100),
        initialDateRange:
            _customRange ??
            DateTimeRange(
              start: DateTime.now().subtract(const Duration(days: 7)),
              end: DateTime.now(),
            ),
      );
      if (picked == null) return;
      _customRange = picked;
    }

    _selectedFilter = filter;
    await _refreshReport();
  }

  @override
  void initState() {
    super.initState();
    final range = _activeDateRange;
    _reportFuture = FinanceRepository.instance.getReportData(
      start: range.start,
      end: range.end,
    );
  }

  @override
  void didUpdateWidget(covariant ReportsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshTick != widget.refreshTick) {
      _refreshReport();
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<ReportData>(
      future: _reportFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        final data = snapshot.data!;

        return RefreshIndicator(
          onRefresh: _refreshReport,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              Text('Reports', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _filterChip(TimeFilter.last24Hours, 'Last 24 hours'),
                  _filterChip(TimeFilter.last2Days, 'Last 2 days'),
                  _filterChip(TimeFilter.lastWeek, 'Last week'),
                  _filterChip(TimeFilter.lastMonth, 'Last month'),
                  _filterChip(TimeFilter.custom, 'Custom date'),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Showing: $_filterLabel',
                style: const TextStyle(color: Colors.black54),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _reportCard(
                      title: 'Total Expense',
                      value: _money(data.totalExpenses),
                      color: const Color(0xFFC62828),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _reportCard(
                      title: 'Total Income',
                      value: _money(data.totalIncome),
                      color: const Color(0xFF2E7D32),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Spending by Account (Pie)',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 10),
                      if (data.expenseBreakdown.isEmpty)
                        const Text(
                          'No expense data in this period.',
                          style: TextStyle(color: Colors.black54),
                        )
                      else
                        Row(
                          children: [
                            SizedBox(
                              width: 140,
                              height: 140,
                              child: _ExpensePieChart(
                                items: data.expenseBreakdown,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                children: data.expenseBreakdown
                                    .asMap()
                                    .entries
                                    .take(6)
                                    .map(
                                      (entry) => Padding(
                                        padding: const EdgeInsets.only(
                                          bottom: 8,
                                        ),
                                        child: Row(
                                          children: [
                                            Container(
                                              width: 10,
                                              height: 10,
                                              decoration: BoxDecoration(
                                                color: _chartColor(entry.key),
                                                borderRadius:
                                                    BorderRadius.circular(99),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                entry.value.accountName,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            Text(_money(entry.value.total)),
                                          ],
                                        ),
                                      ),
                                    )
                                    .toList(),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Daily Spending (Bar)',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 10),
                      if (data.expenseByDay.isEmpty)
                        const Text(
                          'No spending trend available for this period.',
                          style: TextStyle(color: Colors.black54),
                        )
                      else
                        _ExpenseBars(items: data.expenseByDay),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _reportCard({
    required String title,
    required String value,
    required Color color,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _filterChip(TimeFilter value, String label) {
    return ChoiceChip(
      label: Text(label),
      selected: _selectedFilter == value,
      onSelected: (_) {
        _changeFilter(value);
      },
    );
  }
}

class _ExpensePieChart extends StatelessWidget {
  const _ExpensePieChart({required this.items});

  final List<ExpenseBreakdownItem> items;

  @override
  Widget build(BuildContext context) {
    final total = items.fold<double>(0, (sum, e) => sum + e.total);

    return CustomPaint(
      painter: _PieChartPainter(items: items, total: total),
      child: const SizedBox.expand(),
    );
  }
}

class _PieChartPainter extends CustomPainter {
  _PieChartPainter({required this.items, required this.total});

  final List<ExpenseBreakdownItem> items;
  final double total;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final paint = Paint()..style = PaintingStyle.fill;

    double start = -math.pi / 2;
    for (var i = 0; i < items.length; i++) {
      final fraction = total == 0 ? 0 : (items[i].total / total);
      final sweep = fraction * math.pi * 2;
      paint.color = _chartColor(i);
      canvas.drawArc(rect, start, sweep, true, paint);
      start += sweep;
    }

    final holePaint = Paint()..color = Colors.white;
    canvas.drawCircle(center, radius * 0.55, holePaint);
  }

  @override
  bool shouldRepaint(covariant _PieChartPainter oldDelegate) {
    return oldDelegate.items != items || oldDelegate.total != total;
  }
}

class _ExpenseBars extends StatelessWidget {
  const _ExpenseBars({required this.items});

  final List<DayExpenseData> items;

  @override
  Widget build(BuildContext context) {
    final maxValue = items
        .map((e) => e.total)
        .fold<double>(0, (prev, curr) => curr > prev ? curr : prev);

    return SizedBox(
      height: 210,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: items
            .map(
              (item) => Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        _money(item.total),
                        style: const TextStyle(
                          fontSize: 10,
                          color: Colors.black54,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      FractionallySizedBox(
                        widthFactor: 0.7,
                        child: Container(
                          height: maxValue <= 0
                              ? 2
                              : (item.total / maxValue) * 130,
                          decoration: BoxDecoration(
                            color: const Color(0xFF1E8E3E),
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        item.dayLabel,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}

class QuickAddPage extends StatefulWidget {
  const QuickAddPage({super.key});

  @override
  State<QuickAddPage> createState() => _QuickAddPageState();
}

class _QuickAddPageState extends State<QuickAddPage> {
  List<QuickAddTemplate> _templates = const [];
  bool _isLoading = true;
  bool _changed = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    final templates = await FinanceRepository.instance.getQuickAddTemplates();

    if (!mounted) return;
    setState(() {
      _templates = templates;
      _isLoading = false;
    });
  }

  Future<void> _openAddQuickAddPage() async {
    final created = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => const QuickAddCreatePage()));

    if (created == true) {
      _changed = true;
      await _loadData();
    }
  }

  Future<void> _runQuickAdd(QuickAddTemplate template) async {
    await FinanceRepository.instance.runQuickAddTemplate(template);
    _changed = true;
    _showSnack('${template.name} added.');
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Quick Add'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.of(context).pop(_changed),
          ),
          actions: [
            IconButton(
              onPressed: _openAddQuickAddPage,
              tooltip: 'Add Quick Add',
              icon: const Icon(Icons.add),
            ),
          ],
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return WillPopScope(
      onWillPop: () async {
        Navigator.of(context).pop(_changed);
        return false;
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Quick Add'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.of(context).pop(_changed),
          ),
          actions: [
            IconButton(
              onPressed: _openAddQuickAddPage,
              tooltip: 'Add Quick Add',
              icon: const Icon(Icons.add),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Quick Add Options',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            if (_templates.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Text(
                    'No quick add options yet. Use + to create one.',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              )
            else
              ..._templates.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => _runQuickAdd(item),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: item.kind == AccountType.expense
                                    ? const Color(0xFFFFEBEE)
                                    : const Color(0xFFE8F5E9),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                item.kind == AccountType.expense
                                    ? Icons.remove_circle_outline
                                    : Icons.add_circle_outline,
                                color: item.kind == AccountType.expense
                                    ? const Color(0xFFC62828)
                                    : const Color(0xFF2E7D32),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.name,
                                    style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${item.accountName} • ${item.kind.label}',
                                    style: TextStyle(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              _money(item.amount),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 18,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class QuickAddCreatePage extends StatefulWidget {
  const QuickAddCreatePage({super.key});

  @override
  State<QuickAddCreatePage> createState() => _QuickAddCreatePageState();
}

class _QuickAddCreatePageState extends State<QuickAddCreatePage> {
  AccountType _selectedType = AccountType.expense;

  final _nameController = TextEditingController();
  final _amountController = TextEditingController();

  List<FinanceAccount> _accounts = const [];
  int? _selectedAccountId;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAccounts();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _loadAccounts() async {
    setState(() => _isLoading = true);
    final accounts = await FinanceRepository.instance.getAccounts(
      _selectedType,
    );
    if (!mounted) return;

    setState(() {
      _accounts = accounts;
      _selectedAccountId = accounts.isEmpty ? null : accounts.first.id;
      _isLoading = false;
    });
  }

  Future<void> _saveQuickAdd() async {
    final name = _nameController.text.trim();
    final amount = double.tryParse(_amountController.text.trim());
    final accountId = _selectedAccountId;

    if (name.isEmpty || amount == null || amount <= 0 || accountId == null) {
      _showSnack('Enter valid name, amount, and account.');
      return;
    }

    await FinanceRepository.instance.addQuickAddTemplate(
      name: name,
      amount: amount,
      kind: _selectedType,
      accountId: accountId,
    );

    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add Quick Add')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SegmentedButton<AccountType>(
                          segments: const [
                            ButtonSegment(
                              value: AccountType.income,
                              label: Text('Income'),
                            ),
                            ButtonSegment(
                              value: AccountType.expense,
                              label: Text('Expense'),
                            ),
                          ],
                          selected: {_selectedType},
                          onSelectionChanged: (value) async {
                            _selectedType = value.first;
                            await _loadAccounts();
                          },
                        ),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<int>(
                          value: _selectedAccountId,
                          items: _accounts
                              .map(
                                (account) => DropdownMenuItem<int>(
                                  value: account.id,
                                  child: Text(account.name),
                                ),
                              )
                              .toList(),
                          onChanged: _accounts.isEmpty
                              ? null
                              : (value) =>
                                    setState(() => _selectedAccountId = value),
                          decoration: const InputDecoration(
                            labelText: 'Select account',
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _nameController,
                          decoration: const InputDecoration(
                            labelText: 'Quick add name',
                            hintText: 'e.g. Uber ride, Lunch, Salary',
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _amountController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Amount',
                          ),
                        ),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: _accounts.isEmpty ? null : _saveQuickAdd,
                          child: const Text('Save Quick Add'),
                        ),
                        if (_accounts.isEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              'Create an ${_selectedType.label.toLowerCase()} account first in I/E page.',
                              style: TextStyle(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class IncomeExpensePage extends StatefulWidget {
  const IncomeExpensePage({
    super.key,
    required this.refreshTick,
    required this.onDataChanged,
  });

  final int refreshTick;
  final VoidCallback onDataChanged;

  @override
  State<IncomeExpensePage> createState() => _IncomeExpensePageState();
}

class _IncomeExpensePageState extends State<IncomeExpensePage> {
  AccountType _selectedType = AccountType.expense;

  final _accountNameController = TextEditingController();
  final _transactionNameController = TextEditingController();
  final _amountController = TextEditingController();

  List<FinanceAccount> _accounts = const [];
  List<TransactionLog> _recent = const [];
  int? _selectedAccountId;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void didUpdateWidget(covariant IncomeExpensePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshTick != widget.refreshTick) {
      _loadData();
    }
  }

  @override
  void dispose() {
    _accountNameController.dispose();
    _transactionNameController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    final repo = FinanceRepository.instance;
    final accounts = await repo.getAccounts(_selectedType);
    final recent = await repo.getRecentTransactions();

    if (!mounted) return;

    setState(() {
      _accounts = accounts;
      _recent = recent;
      if (accounts.isEmpty) {
        _selectedAccountId = null;
      } else {
        _selectedAccountId = accounts.any((a) => a.id == _selectedAccountId)
            ? _selectedAccountId
            : accounts.first.id;
      }
      _isLoading = false;
    });
  }

  Future<void> _addAccount() async {
    final name = _accountNameController.text.trim();
    if (name.isEmpty) return;

    await FinanceRepository.instance.addAccount(
      name: name,
      type: _selectedType,
    );
    _accountNameController.clear();
    await _loadData();
    widget.onDataChanged();
  }

  Future<void> _saveTransaction() async {
    final txName = _transactionNameController.text.trim();
    final amount = double.tryParse(_amountController.text.trim());
    final accountId = _selectedAccountId;

    if (txName.isEmpty || amount == null || amount <= 0 || accountId == null) {
      _showSnack('Enter valid transaction name, amount, and account.');
      return;
    }

    await FinanceRepository.instance.addIncomeExpenseTransaction(
      accountId: accountId,
      name: txName,
      amount: amount,
      kind: _selectedType,
    );

    _transactionNameController.clear();
    _amountController.clear();
    await _loadData();
    widget.onDataChanged();
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return ListView(
      children: [
        SegmentedButton<AccountType>(
          segments: const [
            ButtonSegment(value: AccountType.income, label: Text('Income')),
            ButtonSegment(value: AccountType.expense, label: Text('Expense')),
          ],
          selected: {_selectedType},
          onSelectionChanged: (value) async {
            setState(() => _selectedType = value.first);
            await _loadData();
          },
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Create ${_selectedType.label} Account',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _accountNameController,
                  decoration: const InputDecoration(labelText: 'Account name'),
                ),
                const SizedBox(height: 10),
                FilledButton(
                  onPressed: _addAccount,
                  child: const Text('Create Account'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Add ${_selectedType.label}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<int>(
                  value: _selectedAccountId,
                  items: _accounts
                      .map(
                        (account) => DropdownMenuItem<int>(
                          value: account.id,
                          child: Text(account.name),
                        ),
                      )
                      .toList(),
                  onChanged: _accounts.isEmpty
                      ? null
                      : (value) => setState(() => _selectedAccountId = value),
                  decoration: const InputDecoration(
                    labelText: 'Select account',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _transactionNameController,
                  decoration: const InputDecoration(
                    labelText: 'Transaction name',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _amountController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(labelText: 'Amount'),
                ),
                const SizedBox(height: 10),
                FilledButton(
                  onPressed: _accounts.isEmpty ? null : _saveTransaction,
                  child: const Text('Save'),
                ),
                if (_accounts.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text(
                      'Create an account first to add entries.',
                      style: TextStyle(color: Colors.black54),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text('Recent Activity', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        if (_recent.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Text(
                'No transactions yet.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          )
        else
          ..._recent.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                child: ListTile(
                  title: Text(item.name),
                  subtitle: Text(
                    '${item.accountName} • ${_formatDate(item.createdAt)}',
                  ),
                  trailing: Text(
                    '${item.kind == AccountType.expense ? '-' : '+'}${_money(item.amount)}',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: item.kind == AccountType.expense
                          ? const Color(0xFFC62828)
                          : const Color(0xFF2E7D32),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class InvestmentsPage extends StatefulWidget {
  const InvestmentsPage({
    super.key,
    required this.refreshTick,
    required this.onDataChanged,
  });

  final int refreshTick;
  final VoidCallback onDataChanged;

  @override
  State<InvestmentsPage> createState() => _InvestmentsPageState();
}

class SavingsPage extends StatefulWidget {
  const SavingsPage({
    super.key,
    required this.refreshTick,
    required this.onDataChanged,
  });

  final int refreshTick;
  final VoidCallback onDataChanged;

  @override
  State<SavingsPage> createState() => _SavingsPageState();
}

class _SavingsPageState extends State<SavingsPage> {
  final _savingsAmountController = TextEditingController();
  final _savingsNoteController = TextEditingController();
  final _goalNameController = TextEditingController();
  final _goalTargetController = TextEditingController();

  bool _isLoading = true;
  double _totalSavings = 0;
  List<SavingsGoal> _goals = const [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void didUpdateWidget(covariant SavingsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshTick != widget.refreshTick) {
      _loadData();
    }
  }

  @override
  void dispose() {
    _savingsAmountController.dispose();
    _savingsNoteController.dispose();
    _goalNameController.dispose();
    _goalTargetController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    final repo = FinanceRepository.instance;
    final total = await repo.getTotalSavings();
    final goals = await repo.getSavingsGoals();

    if (!mounted) return;
    setState(() {
      _totalSavings = total;
      _goals = goals;
      _isLoading = false;
    });
  }

  Future<void> _addSavings() async {
    final amount = double.tryParse(_savingsAmountController.text.trim());
    if (amount == null || amount <= 0) {
      _showSnack('Enter a valid savings amount.');
      return;
    }

    await FinanceRepository.instance.addSavings(
      amount: amount,
      note: _savingsNoteController.text,
    );
    _savingsAmountController.clear();
    _savingsNoteController.clear();
    await _loadData();
    widget.onDataChanged();
  }

  Future<void> _addGoal() async {
    final goalName = _goalNameController.text.trim();
    final target = double.tryParse(_goalTargetController.text.trim());

    if (goalName.isEmpty || target == null || target <= 0) {
      _showSnack('Enter a goal name and valid target amount.');
      return;
    }

    await FinanceRepository.instance.addSavingsGoal(
      name: goalName,
      target: target,
    );
    _goalNameController.clear();
    _goalTargetController.clear();
    await _loadData();
    _showSnack('Savings goal created.');
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return ListView(
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Total Savings',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  _money(_totalSavings),
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1E8E3E),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Add Savings',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _savingsAmountController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(labelText: 'Amount'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _savingsNoteController,
                  decoration: const InputDecoration(
                    labelText: 'Note (optional)',
                  ),
                ),
                const SizedBox(height: 10),
                FilledButton(
                  onPressed: _addSavings,
                  child: const Text('Save Savings'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Create Savings Goal',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _goalNameController,
                  decoration: const InputDecoration(labelText: 'Goal name'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _goalTargetController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(labelText: 'Target amount'),
                ),
                const SizedBox(height: 10),
                FilledButton(
                  onPressed: _addGoal,
                  child: const Text('Create Goal'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text('Goal Progress', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        if (_goals.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Text(
                'No savings goals yet. Create one above.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          )
        else
          ..._goals.map((goal) {
            final progress = goal.target <= 0
                ? 0.0
                : (_totalSavings / goal.target).clamp(0, 1).toDouble();
            final isComplete = _totalSavings >= goal.target;

            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              goal.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 16,
                              ),
                            ),
                          ),
                          Text(
                            '${_money(_totalSavings)} / ${_money(goal.target)}',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 10,
                          backgroundColor: const Color(0xFFE6EFE8),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        isComplete
                            ? 'Goal reached ✅'
                            : '${(progress * 100).toStringAsFixed(1)}% complete',
                        style: TextStyle(
                          color: isComplete
                              ? const Color(0xFF2E7D32)
                              : Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }
}

class _InvestmentsPageState extends State<InvestmentsPage> {
  final _accountNameController = TextEditingController();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  List<FinanceAccount> _accounts = const [];
  List<InvestmentLog> _investments = const [];
  int? _selectedAccountId;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void didUpdateWidget(covariant InvestmentsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshTick != widget.refreshTick) {
      _loadData();
    }
  }

  @override
  void dispose() {
    _accountNameController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    final accounts = await FinanceRepository.instance.getAccounts(
      AccountType.investment,
    );
    final investments = await FinanceRepository.instance.getRecentInvestments();

    if (!mounted) return;

    setState(() {
      _accounts = accounts;
      _investments = investments;
      if (accounts.isEmpty) {
        _selectedAccountId = null;
      } else {
        _selectedAccountId = accounts.any((a) => a.id == _selectedAccountId)
            ? _selectedAccountId
            : accounts.first.id;
      }
      _isLoading = false;
    });
  }

  Future<void> _createAccount() async {
    final name = _accountNameController.text.trim();
    if (name.isEmpty) return;

    await FinanceRepository.instance.addAccount(
      name: name,
      type: AccountType.investment,
    );
    _accountNameController.clear();
    await _loadData();
    widget.onDataChanged();
  }

  Future<void> _addInvestment() async {
    final amount = double.tryParse(_amountController.text.trim());
    final accountId = _selectedAccountId;

    if (amount == null || amount <= 0 || accountId == null) {
      _showSnack('Enter a valid amount and account.');
      return;
    }

    await FinanceRepository.instance.addInvestment(
      accountId: accountId,
      amount: amount,
      note: _noteController.text,
    );

    _amountController.clear();
    _noteController.clear();
    await _loadData();
    widget.onDataChanged();
    if (!mounted) return;
    _showSnack('Investment saved.');
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return ListView(
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Create Investment Account',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _accountNameController,
                  decoration: const InputDecoration(labelText: 'Account name'),
                ),
                const SizedBox(height: 10),
                FilledButton(
                  onPressed: _createAccount,
                  child: const Text('Create Account'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Add Investment',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<int>(
                  value: _selectedAccountId,
                  items: _accounts
                      .map(
                        (account) => DropdownMenuItem<int>(
                          value: account.id,
                          child: Text(account.name),
                        ),
                      )
                      .toList(),
                  onChanged: _accounts.isEmpty
                      ? null
                      : (value) => setState(() => _selectedAccountId = value),
                  decoration: const InputDecoration(
                    labelText: 'Investment account',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _amountController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Amount invested',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _noteController,
                  decoration: const InputDecoration(
                    labelText: 'Note (optional)',
                  ),
                ),
                const SizedBox(height: 10),
                FilledButton(
                  onPressed: _accounts.isEmpty ? null : _addInvestment,
                  child: const Text('Save Investment'),
                ),
                if (_accounts.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text(
                      'Create an investment account first.',
                      style: TextStyle(color: Colors.black54),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text('My Investments', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        if (_investments.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Text(
                'No investments yet.',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          )
        else
          ..._investments.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                child: ListTile(
                  leading: const Icon(Icons.trending_up_outlined),
                  title: Text(_money(item.amount)),
                  subtitle: Text(
                    '${item.accountName} • ${_formatDate(item.createdAt)}${(item.note ?? '').trim().isNotEmpty ? '\n${item.note!.trim()}' : ''}',
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

String _money(double value) => '\$${value.toStringAsFixed(2)}';

String _formatDateShort(DateTime dateTime) {
  final mm = dateTime.month.toString().padLeft(2, '0');
  final dd = dateTime.day.toString().padLeft(2, '0');
  final yy = dateTime.year.toString();
  return '$mm/$dd/$yy';
}

Color _chartColor(int index) {
  const palette = [
    Color(0xFF1E8E3E),
    Color(0xFF2E7D32),
    Color(0xFF43A047),
    Color(0xFF66BB6A),
    Color(0xFF00897B),
    Color(0xFF5E35B1),
    Color(0xFFD84315),
    Color(0xFF1565C0),
  ];
  return palette[index % palette.length];
}

String _formatDate(DateTime dateTime) {
  final mm = dateTime.month.toString().padLeft(2, '0');
  final dd = dateTime.day.toString().padLeft(2, '0');
  final hh = dateTime.hour.toString().padLeft(2, '0');
  final min = dateTime.minute.toString().padLeft(2, '0');
  return '$mm/$dd ${hh}:$min';
}

String _formatDateTimeFull(DateTime dateTime) {
  final mm = dateTime.month.toString().padLeft(2, '0');
  final dd = dateTime.day.toString().padLeft(2, '0');
  final yyyy = dateTime.year.toString();
  final hh = dateTime.hour.toString().padLeft(2, '0');
  final min = dateTime.minute.toString().padLeft(2, '0');
  final sec = dateTime.second.toString().padLeft(2, '0');
  return '$mm/$dd/$yyyy $hh:$min:$sec';
}

String _formatTimeOnly(DateTime dateTime) {
  final hh = dateTime.hour.toString().padLeft(2, '0');
  final min = dateTime.minute.toString().padLeft(2, '0');
  final sec = dateTime.second.toString().padLeft(2, '0');
  return '$hh:$min:$sec';
}
