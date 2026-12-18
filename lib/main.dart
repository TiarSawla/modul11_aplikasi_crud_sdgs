import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_page.dart';
import 'stok_pangan_page.dart';
import 'startup_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const url = String.fromEnvironment('SUPABASE_URL');
  const key = String.fromEnvironment('SUPABASE_KEY');
  if (url.isEmpty || key.isEmpty) {
    runApp(
      const MaterialApp(
        home: Scaffold(
          body: Center(child: Text('Isi URL dan key melalui dart-define.')),
        ),
      ),
    );
    return;
  }
  runApp(
    StartupPage(
      initialize: () async {
        await Supabase.initialize(url: url, publishableKey: key);
      },
      ready: const StokPanganApp(),
    ),
  );
}

class StokPanganApp extends StatefulWidget {
  const StokPanganApp({super.key});

  @override
  State<StokPanganApp> createState() => _StokPanganAppState();
}

class _StokPanganAppState extends State<StokPanganApp> {
  final auth = Supabase.instance.client.auth;
  late final events = auth.onAuthStateChange;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'StokPangan',
      theme: ThemeData(colorSchemeSeed: Colors.teal),
      debugShowCheckedModeBanner: false,
      home: StreamBuilder<AuthState>(
        stream: events,
        builder: (context, snapshot) {
          final user = auth.currentSession?.user;
          if (user == null) return const AuthPage();
          return StokPanganPage(key: ValueKey(user.id));
        },
      ),
    );
  }
}
