import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'auth_screen.dart';
import 'chat_screen.dart';
import 'firebase_options.dart';
import 'interview_screen.dart';

const ink = Color(0xFF0B3D2E); // bank green
const marigold = Color(0xFFD4A017); // gold
const paper = Color(0xFFF7F3E8); // cream

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const App());
}

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Bank Interview Coach',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: ink, primary: ink),
          scaffoldBackgroundColor: paper,
          appBarTheme: const AppBarTheme(
              backgroundColor: paper, foregroundColor: ink, elevation: 0, centerTitle: true),
        ),
        builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: paper),
          child: ColoredBox(
            color: paper,
            child: SafeArea(bottom: false, left: false, right: false, child: child!),
          ),
        ),
        home: StreamBuilder<User?>(
          stream: FirebaseAuth.instance.authStateChanges(),
          builder: (_, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const Scaffold(body: Center(child: CircularProgressIndicator()));
            }
            return snap.hasData ? const HomeScreen() : const AuthScreen();
          },
        ),
      );
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static const modes = [
    ('Banking awareness', 'Banking basics, RBI, loans, deposits, KYC, digital banking and bank products for a bank job interview in India',
        Icons.account_balance),
    ('HR & situational', 'HR and situational questions for a bank PO or clerk interview in India: why banking, customer handling, pressure, ethics',
        Icons.handshake),
    ('Economy & current affairs', 'Indian economy, budget, inflation, RBI policy and recent banking news for a bank interview',
        Icons.trending_up),
    ('English speaking', 'simple everyday and bank interview topics to practise spoken English',
        Icons.record_voice_over),
  ];

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final name = user?.displayName ?? user?.email?.split('@').first ?? 'there';
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Hello, $name',
                    style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: ink)),
                const Text('Ready for your bank interview?'),
              ]),
            ),
            IconButton.filledTonal(
              tooltip: 'Log out',
              icon: const Icon(Icons.logout),
              onPressed: () => FirebaseAuth.instance.signOut(),
            ),
          ]),
          const SizedBox(height: 20),
          Expanded(
            child: GridView.count(
              crossAxisCount: 2,
              mainAxisSpacing: 14,
              crossAxisSpacing: 14,
              childAspectRatio: 0.95,
              children: [
                for (final (title, topic, icon) in modes)
                  InkWell(
                    borderRadius: BorderRadius.circular(22),
                    onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => InterviewScreen(title: title, topic: topic))),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: marigold.withAlpha(90)),
                      ),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            CircleAvatar(
                                radius: 26,
                                backgroundColor: marigold.withAlpha(50),
                                child: Icon(icon, color: ink, size: 28)),
                            Text(title,
                                style: const TextStyle(
                                    fontSize: 17, fontWeight: FontWeight.w700, color: ink)),
                          ]),
                    ),
                  ),
              ],
            ),
          ),
          InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: () => Navigator.push(
                context, MaterialPageRoute(builder: (_) => const ChatScreen())),
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(color: ink, borderRadius: BorderRadius.circular(22)),
              child: const Row(children: [
                Icon(Icons.auto_awesome, color: marigold),
                SizedBox(width: 12),
                Expanded(
                  child: Text('Banking assistant: jobs, exams and news',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                ),
                Icon(Icons.arrow_forward, color: marigold),
              ]),
            ),
          ),
          SizedBox(height: MediaQuery.paddingOf(context).bottom),
        ]),
      ),
    );
  }
}
