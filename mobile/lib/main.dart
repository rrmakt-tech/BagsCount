import 'package:flutter/material.dart';
import 'api.dart';
import 'theme.dart';
import 'home_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Api.load();
  runApp(const BagsApp());
}

final GlobalKey<ScaffoldMessengerState> msgKey = GlobalKey<ScaffoldMessengerState>();

void toast(String m) {
  final s = msgKey.currentState;
  if (s == null) return;
  s
    ..removeCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(m, style: const TextStyle(fontWeight: FontWeight.w600)),
      duration: const Duration(seconds: 3),
      behavior: SnackBarBehavior.floating,
      backgroundColor: T.indigo,
    ));
}

class BagsApp extends StatelessWidget {
  const BagsApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "Bags Count",
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: msgKey,
      theme: T.theme(),
      home: Api.loggedIn ? const HomePage() : const LoginPage(),
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final code = TextEditingController();
  final name = TextEditingController();
  bool busy = false;

  Future<void> _login() async {
    if (code.text.trim().isEmpty || name.text.trim().isEmpty) {
      toast("Code और नाम भरें।");
      return;
    }
    setState(() => busy = true);
    try {
      await Api.login(code.text.trim().toUpperCase(), name.text.trim());
      if (mounted) {
        Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const HomePage()));
      }
    } catch (e) {
      toast(e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _serverDialog() async {
    final c = TextEditingController(text: Api.base);
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Server का पता"),
        content: TextField(controller: c, decoration: const InputDecoration(hintText: "https://…run.app")),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("रद्द")),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text("सेव")),
        ],
      ),
    );
    if (ok == true) {
      await Api.setBase(c.text.trim());
      toast("Server का पता सेव हुआ।");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: T.indigo,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Image.asset("assets/logo.png", width: 92, height: 92, fit: BoxFit.cover),
                ),
                const SizedBox(height: 12),
                const Text("Bags Count",
                    style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800)),
                const Text("AI से बोरी गिनती",
                    style: TextStyle(color: Color(0xFFCFCBFF), fontSize: 14)),
                const SizedBox(height: 24),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(children: [
                      _field(code, "Code", "जैसे BC-ABC-123", cap: true),
                      const SizedBox(height: 12),
                      _field(name, "फ़ोन/यूज़र का नाम", "जैसे गोदाम फ़ोन"),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity, height: 50,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                              backgroundColor: T.indigo,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                          onPressed: busy ? null : _login,
                          child: busy
                              ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                              : const Text("चालू करें", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                        ),
                      ),
                    ]),
                  ),
                ),
                const SizedBox(height: 10),
                TextButton(
                  onPressed: _serverDialog,
                  child: const Text("⚙️ Server का पता", style: TextStyle(color: Color(0xFFCFCBFF))),
                ),
                const Text("Code डेवलपर से मिलेगा।",
                    textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFCFCBFF), fontSize: 12)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _field(TextEditingController c, String label, String hint, {bool cap = false}) {
    return TextField(
      controller: c,
      textCapitalization: cap ? TextCapitalization.characters : TextCapitalization.none,
      decoration: InputDecoration(labelText: label, hintText: hint),
    );
  }
}
