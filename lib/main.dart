import 'dart:developer';
import 'dart:js_interop';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:web/web.dart' as web;
import 'runtime/ui_renderer.dart';
import 'services/firebase_config.dart';
import 'services/session_loader.dart';

Future<void> main() async {
  log('🚀 Starting Avid Layout Shell...');
  WidgetsFlutterBinding.ensureInitialized();

  log('📄 Loading environment variables...');
  await dotenv.load(fileName: ".env");

  log('🔥 Initializing Firebase...');
  await Firebase.initializeApp(options: FirebaseConfig.firebaseOptions);
  log('✅ Firebase initialized successfully');

  runApp(const AppShell());
}

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  String? userId;
  String? specId;
  Map<String, dynamic>? manualSpec;

  @override
  void initState() {
    super.initState();
    _initialize();
    _listenForPostMessages();
  }

  void _initialize() {
    // Read URL parameters: ?userId=XXX&specId=YYY
    final url = Uri.parse(web.window.location.href);
    log('🌐 Current URL: ${url.toString()}');
    log('📋 URL Parameters: ${url.queryParameters}');

    userId = url.queryParameters['userId'] ?? url.queryParameters['user'];
    specId = url.queryParameters['specId'] ?? url.queryParameters['spec'];

    log('👤 User ID: $userId');
    log('📝 Spec ID: $specId');
  }

  void _listenForPostMessages() {
    // Allow manual updates via postMessage (overrides Firebase)
    web.window.addEventListener(
      'message',
      (web.Event e) {
        final messageEvent = e as web.MessageEvent;
        final data = messageEvent.data.dartify();

        if (data is! Map) return;

        if (data['type'] == 'updateSpec') {
          setState(() {
            manualSpec = data['spec'] as Map<String, dynamic>;
          });
        }
      }.toJS,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Validate required parameters
    if (userId == null || specId == null) {
      return MaterialApp(
        home: Scaffold(
          body: Center(
            child: Text(
              "Error: Missing required parameters\n\n"
              "Required: ?userId=XXX&specId=YYY\n"
              "Or: ?user=XXX&spec=YYY",
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    // Use manual spec if provided via postMessage
    if (manualSpec != null) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        home: UIRenderer(spec: manualSpec!),
      );
    }

    // Stream realtime updates from Firebase
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: StreamBuilder<Map<String, dynamic>>(
        stream: SessionLoader.watchSession(userId: userId!, specId: specId!),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Scaffold(
              body: Center(child: Text("Error: ${snapshot.error}")),
            );
          }

          if (!snapshot.hasData) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          log("Snapshot data: $snapshot.data");
          return UIRenderer(spec: snapshot.data!);
        },
      ),
    );
  }
}
