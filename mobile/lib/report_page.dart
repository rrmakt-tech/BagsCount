import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'api.dart';
import 'theme.dart';
import 'main.dart' show toast;

class ReportPage extends StatefulWidget {
  final Map data;
  final Uint8List? imageBytes;   // present when coming straight from a new count
  final List<Offset>? marks;     // fractions 0..1
  const ReportPage({super.key, required this.data, this.imageBytes, this.marks});
  @override
  State<ReportPage> createState() => _ReportPageState();
}

class _ReportPageState extends State<ReportPage> {
  final GlobalKey _shot = GlobalKey();
  bool busy = false;

  String get _line {
    final d = widget.data;
    final mode = d["mode"] == "chatta" ? "चट्टा (${d["front"]}×${d["depth"]})" : "तौल";
    final bits = <String>[
      "मोड: $mode",
      if ((d["lot"] ?? "").toString().isNotEmpty) "लॉट: ${d["lot"]}",
      if ((d["party"] ?? "").toString().isNotEmpty) "पार्टी: ${d["party"]}",
      if ((d["note"] ?? "").toString().isNotEmpty) "नोट: ${d["note"]}",
    ];
    return bits.join("\n");
  }

  String _when() {
    try {
      final t = DateTime.parse(widget.data["at"]).toLocal();
      return "${t.day}/${t.month}/${t.year}  ${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}";
    } catch (_) {
      return "";
    }
  }

  Future<Uint8List?> _capture() async {
    try {
      final b = _shot.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (b == null) return null;
      final im = await b.toImage(pixelRatio: 2.0);
      final bd = await im.toByteData(format: ui.ImageByteFormat.png);
      return bd?.buffer.asUint8List();
    } catch (_) {
      return null;
    }
  }

  Future<void> _share() async {
    setState(() => busy = true);
    try {
      final cap = "Bags Count — कुल ${widget.data["total"]} बोरी\n${_line}\n${_when()}";
      final png = widget.imageBytes != null ? await _capture() : null;
      if (png != null) {
        final dir = await getTemporaryDirectory();
        final f = File("${dir.path}/bagscount_${DateTime.now().millisecondsSinceEpoch}.png");
        await f.writeAsBytes(png);
        await Share.shareXFiles([XFile(f.path)], text: cap);
      } else {
        await Share.share(cap);
      }
    } catch (e) {
      toast("Share नहीं हो पाया: $e");
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _pdf() async {
    setState(() => busy = true);
    try {
      final png = widget.imageBytes != null ? await _capture() : null;
      pw.Font font;
      try {
        font = await PdfGoogleFonts.notoSansDevanagariRegular();
      } catch (_) {
        font = pw.Font.helvetica();
      }
      final doc = pw.Document();
      final d = widget.data;
      doc.addPage(pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (ctx) => pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.Text("Bags Count", style: pw.TextStyle(font: font, fontSize: 22, color: PdfColor.fromInt(0xFF4A3FF0))),
          if (Api.company.isNotEmpty) pw.Text(Api.company, style: pw.TextStyle(font: font, fontSize: 13)),
          pw.SizedBox(height: 10),
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(color: PdfColor.fromInt(0xFFF1F3F8), borderRadius: pw.BorderRadius.circular(8)),
            child: pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
              pw.Text("कुल बोरी", style: pw.TextStyle(font: font, fontSize: 14)),
              pw.Text("${d["total"]}", style: pw.TextStyle(font: font, fontSize: 24)),
            ]),
          ),
          pw.SizedBox(height: 12),
          pw.Text(_line, style: pw.TextStyle(font: font, fontSize: 13)),
          pw.SizedBox(height: 4),
          pw.Text(_when(), style: pw.TextStyle(font: font, fontSize: 12, color: PdfColors.grey700)),
          if (png != null) ...[
            pw.SizedBox(height: 14),
            pw.ClipRRect(horizontalRadius: 8, verticalRadius: 8, child: pw.Image(pw.MemoryImage(png), width: 480)),
          ],
          pw.Spacer(),
          pw.Text("Developed By: SmartBiz Solution (9300106111)",
              style: pw.TextStyle(font: font, fontSize: 10, color: PdfColors.grey600)),
        ]),
      ));
      await Printing.sharePdf(bytes: await doc.save(), filename: "BagsCount_${d["total"]}_boriya.pdf");
    } catch (e) {
      toast("PDF नहीं बना: $e");
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    return Scaffold(
      appBar: AppBar(title: const Text("रिपोर्ट")),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          RepaintBoundary(
            key: _shot,
            child: Container(
              color: Colors.white,
              padding: const EdgeInsets.all(2),
              child: Column(children: [
                if (widget.imageBytes != null)
                  AspectRatio(
                    aspectRatio: 4 / 3,
                    child: LayoutBuilder(builder: (ctx, bc) {
                      final w = bc.maxWidth, h = bc.maxHeight;
                      return Container(
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), color: Colors.black12),
                        child: Stack(fit: StackFit.expand, children: [
                          Image.memory(widget.imageBytes!, fit: BoxFit.cover),
                          ...(widget.marks ?? []).map((m) => Positioned(
                                left: m.dx * w - 8, top: m.dy * h - 8,
                                child: Container(
                                  width: 16, height: 16,
                                  decoration: BoxDecoration(
                                      shape: BoxShape.circle, color: const Color(0x3300E676),
                                      border: Border.all(color: const Color(0xFF00E676), width: 2)),
                                ),
                              )),
                        ]),
                      );
                    }),
                  ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: T.head, borderRadius: BorderRadius.circular(12)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text("कुल ${d["total"]} बोरी",
                        style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: T.indigo)),
                    const SizedBox(height: 6),
                    Text(_line, style: const TextStyle(fontSize: 13, color: T.text)),
                    const SizedBox(height: 2),
                    Text(_when(), style: const TextStyle(fontSize: 12, color: T.dim)),
                  ]),
                ),
              ]),
            ),
          ),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: OutlinedButton.icon(
                onPressed: busy ? null : _share, icon: const Icon(Icons.share), label: const Text("Share"))),
            const SizedBox(width: 10),
            Expanded(child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: T.indigo),
                onPressed: busy ? null : _pdf, icon: const Icon(Icons.picture_as_pdf), label: const Text("PDF"))),
          ]),
          if (busy) const Padding(padding: EdgeInsets.only(top: 16), child: Center(child: CircularProgressIndicator())),
        ],
      ),
    );
  }
}
