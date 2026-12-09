import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

// Talks to the Bags Count server. The server URL is baked in but can be changed in
// Settings (saved in prefs) in case the Cloud Run address changes.
class Api {
  // Bags Count server (Cloud Run, project ricecheckmaster)। ज़रूरत पड़े तो login के ⚙️ से बदल सकते हैं।
  static const String defaultBase = "https://bagscount-kvh2pw4xaa-el.a.run.app";

  static String base = defaultBase;
  static String token = "";
  static String company = "";
  static String myName = "";
  static String myId = "";
  static int daysLeft = 9999;

  static Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    base = p.getString("bc_base") ?? defaultBase;
    token = p.getString("bc_tok") ?? "";
    company = p.getString("bc_company") ?? "";
    myName = p.getString("bc_name") ?? "";
    myId = p.getString("bc_id") ?? "";
  }

  static Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString("bc_base", base);
    await p.setString("bc_tok", token);
    await p.setString("bc_company", company);
    await p.setString("bc_name", myName);
    await p.setString("bc_id", myId);
  }

  static Future<void> setBase(String b) async {
    base = b.trim();
    final p = await SharedPreferences.getInstance();
    await p.setString("bc_base", base);
  }

  static Future<void> logout() async {
    final p = await SharedPreferences.getInstance();
    token = "";
    await p.remove("bc_tok");
  }

  static bool get loggedIn => token.isNotEmpty;

  static Uri _u(String path, [Map<String, String>? q]) =>
      Uri.parse("$base$path").replace(queryParameters: q);

  static Future<Map<String, dynamic>> _post(String path, Map body,
      {Duration timeout = const Duration(seconds: 30)}) async {
    final b = Map<String, dynamic>.from(body);
    if (token.isNotEmpty) b["tok"] = token;
    final r = await http
        .post(_u(path),
            headers: {"Content-Type": "application/json", "X-Bc-Token": token},
            body: jsonEncode(b))
        .timeout(timeout);
    final j = r.body.isNotEmpty ? jsonDecode(r.body) : {};
    if (r.statusCode >= 400) {
      throw (j is Map && j["error"] != null) ? j["error"].toString() : "गड़बड़ (${r.statusCode})";
    }
    return Map<String, dynamic>.from(j);
  }

  static Future<Map<String, dynamic>> _get(String path, [Map<String, String>? q]) async {
    final qq = {...(q ?? {}), if (token.isNotEmpty) "tok": token};
    final r = await http
        .get(_u(path, qq), headers: {"X-Bc-Token": token})
        .timeout(const Duration(seconds: 30));
    final j = r.body.isNotEmpty ? jsonDecode(r.body) : {};
    if (r.statusCode >= 400) {
      throw (j is Map && j["error"] != null) ? j["error"].toString() : "गड़बड़ (${r.statusCode})";
    }
    return Map<String, dynamic>.from(j);
  }

  // ---------------- endpoints
  static Future<void> login(String code, String name) async {
    final r = await _post("/b/login", {"code": code, "name": name});
    token = r["tok"] ?? "";
    company = r["company"] ?? "";
    myName = r["name"] ?? name;
    myId = r["dev"] ?? "";
    daysLeft = (r["daysLeft"] is int) ? r["daysLeft"] : 9999;
    await save();
  }

  // send a photo (base64), get {count, points:[[x,y]...], ai}.
  // region (optional) = [l,t,r,b] fractions 0..1: count only inside that box.
  static Future<Map<String, dynamic>> analyze(String imageB64, {List<double>? region}) =>
      _post("/b/analyze", {"image": imageB64, if (region != null) "region": region},
          timeout: const Duration(seconds: 60));

  static Future<Map<String, dynamic>> saveCount({
    required String mode,
    required int front,
    required int depth,
    required int total,
    String lot = "",
    String party = "",
    String note = "",
    List points = const [],
  }) =>
      _post("/b/count", {
        "mode": mode, "front": front, "depth": depth, "total": total,
        "lot": lot, "party": party, "note": note, "points": points,
      });

  static Future<List<dynamic>> history() async => (await _get("/b/history"))["counts"] ?? [];
  static Future<Map<String, dynamic>> countOne(String id) async =>
      (await _get("/b/count", {"id": id}))["count"] ?? {};
}
