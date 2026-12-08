import 'package:flutter/material.dart';
import 'api.dart';
import 'theme.dart';
import 'main.dart' show toast, LoginPage;
import 'count_page.dart';
import 'history_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  Map<String, dynamic>? last;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => loading = true);
    try {
      final h = await Api.history();
      last = h.isNotEmpty ? Map<String, dynamic>.from(h.first) : null;
    } catch (_) {
      last = null;
    }
    if (mounted) setState(() => loading = false);
  }

  Future<void> _logout() async {
    await Api.logout();
    if (mounted) {
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const LoginPage()));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(children: [
          const Icon(Icons.inventory_2_outlined, size: 22),
          const SizedBox(width: 8),
          const Text("Bags Count"),
        ]),
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
          IconButton(onPressed: _logout, icon: const Icon(Icons.logout)),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // company + validity
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: T.head, borderRadius: BorderRadius.circular(12)),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(Api.company.isEmpty ? "Bags Count" : Api.company,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                    Text(Api.myName, style: const TextStyle(color: T.dim, fontSize: 13)),
                  ]),
                ),
                if (Api.daysLeft <= 15)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(color: const Color(0xFFFFF4DB), borderRadius: BorderRadius.circular(20)),
                    child: Text("${Api.daysLeft} दिन बाकी",
                        style: const TextStyle(color: Color(0xFF8A5A00), fontWeight: FontWeight.w700, fontSize: 12)),
                  ),
              ]),
            ),
            const SizedBox(height: 14),

            // last count tile
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: loading
                    ? const Center(child: Padding(padding: EdgeInsets.all(8), child: CircularProgressIndicator(strokeWidth: 2)))
                    : last == null
                        ? const Text("अभी तक कोई गिनती नहीं। नीचे से नई गिनती शुरू करें।",
                            style: TextStyle(color: T.dim))
                        : Row(children: [
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                const Text("पिछली गिनती", style: TextStyle(color: T.dim, fontSize: 12)),
                                Text("कुल ${last!["total"]} बोरी",
                                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                                Text([
                                  last!["mode"] == "chatta" ? "चट्टा" : "तौल",
                                  if ((last!["lot"] ?? "").toString().isNotEmpty) "लॉट ${last!["lot"]}",
                                  if ((last!["party"] ?? "").toString().isNotEmpty) "${last!["party"]}",
                                ].join(" · "), style: const TextStyle(color: T.dim, fontSize: 12)),
                              ]),
                            ),
                          ]),
              ),
            ),
            const SizedBox(height: 14),

            Row(children: [
              Expanded(child: _bigBtn(Icons.camera_alt, "नई गिनती", "तौल की बोरी", T.indigo,
                  () => _go("tol"))),
              const SizedBox(width: 12),
              Expanded(child: _bigBtn(Icons.dashboard_outlined, "चट्टा गिनती", "stack + गहराई", T.sky,
                  () => _go("chatta"))),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: _tile(Icons.history, "पुरानी गिनती", () async {
                await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const HistoryPage()));
                _load();
              })),
              const SizedBox(width: 12),
              Expanded(child: _tile(Icons.description_outlined, "रिपोर्ट", () async {
                await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const HistoryPage()));
                _load();
              })),
            ]),
          ],
        ),
      ),
    );
  }

  Future<void> _go(String mode) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => CountPage(mode: mode)));
    _load();
  }

  Widget _bigBtn(IconData ic, String title, String sub, Color col, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        height: 112,
        decoration: BoxDecoration(color: col, borderRadius: BorderRadius.circular(14)),
        padding: const EdgeInsets.all(12),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(ic, color: Colors.white, size: 30),
          const SizedBox(height: 8),
          Text(title, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
          Text(sub, style: const TextStyle(color: Colors.white70, fontSize: 12)),
        ]),
      ),
    );
  }

  Widget _tile(IconData ic, String title, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        height: 76,
        decoration: BoxDecoration(
            color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: T.line)),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(ic, color: T.indigo, size: 24),
          const SizedBox(height: 6),
          Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        ]),
      ),
    );
  }
}
