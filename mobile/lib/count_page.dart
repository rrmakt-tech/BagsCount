import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'api.dart';
import 'theme.dart';
import 'main.dart' show toast;
import 'report_page.dart';

class CountPage extends StatefulWidget {
  final String mode; // "tol" or "chatta"
  const CountPage({super.key, required this.mode});
  @override
  State<CountPage> createState() => _CountPageState();
}

class _CountPageState extends State<CountPage> {
  Uint8List? img;
  double aspect = 4 / 3;          // image width/height
  final List<Offset> marks = []; // fractions 0..1
  Rect? sel;                      // selection box in fractions (l,t,r,b)
  Offset? _dragStart;            // while drawing the box
  bool boxMode = false;          // true = draw box, false = tap to correct marks
  bool busy = false;
  bool aiDone = false;
  int depth = 5;
  final lot = TextEditingController();
  final party = TextEditingController();
  final note = TextEditingController();

  bool get isChatta => widget.mode == "chatta";
  int get front => marks.length;
  int get total => isChatta ? front * depth : front;

  Future<void> _pick(ImageSource src) async {
    try {
      final x = await ImagePicker().pickImage(source: src, imageQuality: 88, maxWidth: 2200);
      if (x == null) return;
      final bytes = await x.readAsBytes();
      final dec = await decodeImageFromList(bytes);
      setState(() {
        img = bytes;
        aspect = dec.width / dec.height;
        marks.clear();
        sel = null;
        boxMode = false;
        aiDone = false;
      });
      await _analyze();
    } catch (e) {
      toast("फ़ोटो नहीं खुली: $e");
    }
  }

  Future<void> _analyze({bool useBox = false}) async {
    if (img == null) return;
    setState(() => busy = true);
    try {
      List<double>? region;
      if (useBox && sel != null) {
        region = [sel!.left, sel!.top, sel!.right, sel!.bottom];
      }
      final r = await Api.analyze(base64Encode(img!), region: region);
      final pts = (r["points"] as List?) ?? [];
      marks
        ..clear()
        ..addAll(pts.map((p) => Offset((p[0] as num).toDouble(), (p[1] as num).toDouble())));
      aiDone = true;
      final ai = r["ai"] == true;
      final where = region != null ? "चुने हिस्से में " : "";
      toast(ai ? "AI ने $where${marks.length} बोरी गिनीं — छूटी/गलत को tap से ठीक करें।"
               : (r["msg"]?.toString() ?? "हाथ से tap करके गिनें।"));
      // after counting, switch to correct-mode so taps fix marks
      setState(() => boxMode = false);
    } catch (e) {
      toast(e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void _tapMark(Offset frac) {
    int near = -1;
    double best = 0.035;
    for (var i = 0; i < marks.length; i++) {
      final d = (marks[i] - frac).distance;
      if (d < best) {
        best = d;
        near = i;
      }
    }
    setState(() {
      if (near >= 0) {
        marks.removeAt(near);
      } else {
        marks.add(frac);
      }
    });
  }

  double _c01(double v) => v < 0 ? 0 : (v > 1 ? 1 : v);

  Future<void> _save() async {
    if (total <= 0) {
      toast("पहले फ़ोटो से या tap करके बोरी गिनें।");
      return;
    }
    setState(() => busy = true);
    try {
      final r = await Api.saveCount(
        mode: widget.mode, front: front, depth: isChatta ? depth : 1, total: total,
        lot: lot.text.trim(), party: party.text.trim(), note: note.text.trim(),
        points: marks.map((m) => [double.parse(m.dx.toStringAsFixed(4)), double.parse(m.dy.toStringAsFixed(4))]).toList(),
      );
      if (!mounted) return;
      final rec = {
        "id": r["id"], "mode": widget.mode, "front": front, "depth": depth, "total": total,
        "lot": lot.text.trim(), "party": party.text.trim(), "note": note.text.trim(),
        "name": Api.myName, "at": DateTime.now().toIso8601String(),
      };
      Navigator.of(context).pushReplacement(MaterialPageRoute(
          builder: (_) => ReportPage(data: rec, imageBytes: img, marks: List.of(marks))));
    } catch (e) {
      toast(e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final col = isChatta ? T.sky : T.indigo;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: col,
        title: Text(isChatta ? "चट्टा गिनती" : "नई गिनती — तौल की बोरी"),
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          // mode toggle
          if (img != null)
            Row(children: [
              Expanded(child: _modeChip("निशान ठीक करें", Icons.touch_app, !boxMode, () => setState(() => boxMode = false))),
              const SizedBox(width: 8),
              Expanded(child: _modeChip("box चुनें", Icons.crop_free, boxMode, () => setState(() => boxMode = true))),
            ]),
          if (img != null) const SizedBox(height: 8),

          // image + markers + selection box
          AspectRatio(
            aspectRatio: aspect,
            child: LayoutBuilder(builder: (ctx, bc) {
              final w = bc.maxWidth, h = bc.maxHeight;
              return GestureDetector(
                onTapUp: (img == null || boxMode) ? null : (d) {
                  _tapMark(Offset(d.localPosition.dx / w, d.localPosition.dy / h));
                },
                onPanStart: (img == null || !boxMode) ? null : (d) {
                  _dragStart = Offset(_c01(d.localPosition.dx / w), _c01(d.localPosition.dy / h));
                },
                onPanUpdate: (img == null || !boxMode) ? null : (d) {
                  final cur = Offset(_c01(d.localPosition.dx / w), _c01(d.localPosition.dy / h));
                  setState(() => sel = Rect.fromPoints(_dragStart ?? cur, cur));
                },
                child: Container(
                  decoration: BoxDecoration(
                      color: const Color(0xFF2C2C2A), borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: T.line)),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(fit: StackFit.expand, children: [
                    if (img != null) Image.memory(img!, fit: BoxFit.cover)
                    else const Center(child: Text("फ़ोटो लें या चुनें", style: TextStyle(color: Colors.white54))),
                    // selection box
                    if (sel != null)
                      Positioned(
                        left: sel!.left * w, top: sel!.top * h,
                        width: sel!.width * w, height: sel!.height * h,
                        child: Container(
                          decoration: BoxDecoration(
                              border: Border.all(color: const Color(0xFF00E676), width: 2.5),
                              borderRadius: BorderRadius.circular(6),
                              color: const Color(0x1400E676)),
                        ),
                      ),
                    // markers
                    ...marks.map((m) => Positioned(
                          left: m.dx * w - 9, top: m.dy * h - 9,
                          child: Container(
                            width: 18, height: 18,
                            decoration: BoxDecoration(
                                shape: BoxShape.circle, color: const Color(0x3300E676),
                                border: Border.all(color: const Color(0xFF00E676), width: 2)),
                          ),
                        )),
                    if (busy) const Center(child: CircularProgressIndicator(color: Colors.white)),
                    Positioned(
                      left: 10, bottom: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(color: T.green, borderRadius: BorderRadius.circular(20)),
                        child: Text(isChatta ? "सामने: $front" : "कुल: $front बोरी",
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ]),
                ),
              );
            }),
          ),
          const SizedBox(height: 6),
          Text(
            img == null
                ? "फ़ोटो लें — फिर चाहें तो box खींचकर सिर्फ़ सामने का ढेर गिनें।"
                : boxMode
                    ? "उंगली से box खींचें — सिर्फ़ उतने हिस्से की बोरियाँ गिनी जाएँगी (पीछे का चट्टा छूट जाएगा)।"
                    : "छूटी बोरी पर tap करके जोड़ें, गलत निशान पर tap करके हटाएँ।",
            style: const TextStyle(color: T.dim, fontSize: 12),
          ),
          const SizedBox(height: 10),

          // analyze within box / whole
          if (img != null)
            Row(children: [
              Expanded(child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: col),
                onPressed: busy || sel == null ? null : () => _analyze(useBox: true),
                icon: const Icon(Icons.center_focus_strong, size: 18),
                label: const Text("इस हिस्से को गिनें"),
              )),
              const SizedBox(width: 8),
              Expanded(child: OutlinedButton.icon(
                onPressed: busy ? null : () { setState(() => sel = null); _analyze(); },
                icon: const Icon(Icons.fullscreen, size: 18),
                label: const Text("पूरा गिनें"),
              )),
            ]),
          if (img != null && sel != null)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => setState(() => sel = null),
                icon: const Icon(Icons.close, size: 16),
                label: const Text("box हटाओ"),
              ),
            ),
          const SizedBox(height: 6),

          Row(children: [
            Expanded(child: OutlinedButton.icon(
                onPressed: busy ? null : () => _pick(ImageSource.camera),
                icon: const Icon(Icons.camera_alt), label: const Text("कैमरा"))),
            const SizedBox(width: 10),
            Expanded(child: OutlinedButton.icon(
                onPressed: busy ? null : () => _pick(ImageSource.gallery),
                icon: const Icon(Icons.photo_library_outlined), label: const Text("गैलरी"))),
          ]),
          const SizedBox(height: 14),

          if (isChatta)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(children: [
                  const Text("कतार पीछे (गहराई)", style: TextStyle(fontWeight: FontWeight.w600)),
                  const Spacer(),
                  IconButton(onPressed: () => setState(() => depth = depth > 1 ? depth - 1 : 1),
                      icon: const Icon(Icons.remove_circle_outline)),
                  Text("$depth", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  IconButton(onPressed: () => setState(() => depth++),
                      icon: const Icon(Icons.add_circle_outline)),
                ]),
              ),
            ),

          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: T.head, borderRadius: BorderRadius.circular(12)),
            child: Row(children: [
              Text(isChatta ? "$front × $depth =" : "कुल बोरी",
                  style: const TextStyle(color: T.dim, fontSize: 14)),
              const Spacer(),
              Text("$total", style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: T.indigo)),
            ]),
          ),
          const SizedBox(height: 12),

          TextField(controller: lot, decoration: const InputDecoration(labelText: "लॉट / गोदाम (ऐच्छिक)")),
          const SizedBox(height: 10),
          TextField(controller: party, decoration: const InputDecoration(labelText: "पार्टी (ऐच्छिक)")),
          const SizedBox(height: 10),
          TextField(controller: note, decoration: const InputDecoration(labelText: "नोट (ऐच्छिक)")),
          const SizedBox(height: 16),

          SizedBox(
            height: 52,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: col,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              onPressed: busy ? null : _save,
              icon: const Icon(Icons.save),
              label: const Text("गिनती सेव करें", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _modeChip(String label, IconData ic, bool on, VoidCallback onTap) {
    final col = isChatta ? T.sky : T.indigo;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
            color: on ? col : Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: on ? col : T.line)),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(ic, size: 18, color: on ? Colors.white : T.dim),
          const SizedBox(width: 6),
          Text(label, style: TextStyle(color: on ? Colors.white : T.text, fontWeight: FontWeight.w600, fontSize: 13)),
        ]),
      ),
    );
  }
}
