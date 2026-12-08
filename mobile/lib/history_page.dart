import 'package:flutter/material.dart';
import 'api.dart';
import 'theme.dart';
import 'main.dart' show toast;
import 'report_page.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});
  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  List<dynamic> items = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => loading = true);
    try {
      items = await Api.history();
    } catch (e) {
      toast(e.toString());
    }
    if (mounted) setState(() => loading = false);
  }

  String _when(String at) {
    try {
      final t = DateTime.parse(at).toLocal();
      return "${t.day}/${t.month}/${t.year}  ${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}";
    } catch (_) {
      return "";
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("पुरानी गिनती")),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : items.isEmpty
              ? const Center(child: Text("अभी कोई गिनती नहीं।", style: TextStyle(color: T.dim)))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.separated(
                    padding: const EdgeInsets.all(14),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, i) {
                      final d = Map<String, dynamic>.from(items[i]);
                      final chatta = d["mode"] == "chatta";
                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: chatta ? T.sky : T.indigo,
                            child: Text("${d["total"]}",
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13)),
                          ),
                          title: Text("कुल ${d["total"]} बोरी",
                              style: const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text([
                            chatta ? "चट्टा ${d["front"]}×${d["depth"]}" : "तौल",
                            if ((d["lot"] ?? "").toString().isNotEmpty) "लॉट ${d["lot"]}",
                            if ((d["party"] ?? "").toString().isNotEmpty) "${d["party"]}",
                            _when(d["at"] ?? ""),
                          ].where((s) => s.toString().isNotEmpty).join(" · ")),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => ReportPage(data: d))),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
