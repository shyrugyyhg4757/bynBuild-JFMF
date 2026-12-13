import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';

const gold = Color(0xFFE3B857);
const green = Color(0xFF0E4D45);
const deep = Color(0xFF072B27);
const ivory = Color(0xFFF6F1DF);
const target = 100;

void main() => runApp(MaterialApp(
      title: 'مسبحة',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: gold, brightness: Brightness.dark)
            .copyWith(primary: gold, onPrimary: deep, surface: deep),
        chipTheme: const ChipThemeData(side: BorderSide(color: gold)),
        scaffoldBackgroundColor: deep,
      ),
      builder: (_, child) => Directionality(textDirection: TextDirection.rtl, child: child!),
      home: const Home(),
    ));

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  final tts = FlutterTts();
  final base = ['اسمك يا ربي', 'سبحان الله', 'الحمد لله', 'لا إله إلا الله', 'الله أكبر', 'أستغفر الله', 'يا رب'];
  List<String> custom = [];
  String current = 'سبحان الله';
  int count = 0, total = 0;
  bool sound = true, ready = false, voiceReady = false;
  SharedPreferences? prefs;

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    tts.stop();
    super.dispose();
  }

  Future<void> load() async {
    try {
      final p = prefs = await SharedPreferences.getInstance();
      custom = p.getStringList('custom') ?? [];
      current = p.getString('current') ?? current;
      count = p.getInt('count') ?? 0;
      total = p.getInt('total') ?? 0;
      sound = p.getBool('sound') ?? true;
    } catch (_) {}
    if (mounted) setState(() => ready = true);
  }

  void change(VoidCallback update) {
    setState(update);
    prefs?.setStringList('custom', custom);
    prefs?.setString('current', current);
    prefs?.setInt('count', count);
    prefs?.setInt('total', total);
    prefs?.setBool('sound', sound);
  }

  void toast(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> speak(String text) async {
    try {
      if (!voiceReady) {
        if (await tts.isLanguageAvailable('ar') != true) {
          toast('الصوت العربي غير متوفر. ثبّته من إعدادات «تحويل النص إلى كلام» في هاتفك.');
          return;
        }
        await tts.setLanguage('ar');
        await tts.setSpeechRate(0.45);
        voiceReady = true;
      }
      await tts.stop();
      await tts.speak(text);
    } catch (_) {
      toast('تعذّر تشغيل الصوت');
    }
  }

  Future<void> tap() async {
    HapticFeedback.lightImpact();
    change(() {
      count++;
      total++;
    });
    if (count < target) {
      if (sound) speak(current);
      return;
    }
    HapticFeedback.vibrate();
    change(() => count = 0);
    const message = 'اسمك يا ربي\nأحسنت! يا رب تقبّل مني.\nالله أكبر، الله أكبر.\nسبحان الله، سبحان الله.';
    if (sound) speak('يا الله. $message');
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: green,
        scrollable: true,
        title: const Text('الله',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 72, color: gold, fontWeight: FontWeight.bold)),
        content: const Text(message,
            textAlign: TextAlign.center, style: TextStyle(fontSize: 24, height: 1.9, color: ivory)),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton.icon(
              onPressed: () => speak('يا الله. $message'),
              icon: const Icon(Icons.volume_up),
              label: const Text('اقرأها لي')),
          FilledButton(onPressed: () => Navigator.pop(context), child: const Text('متابعة')),
        ],
      ),
    );
  }

  Future<void> addCustom() async {
    var text = '';
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const Text('ذكر جديد'),
        content: TextField(autofocus: true, maxLength: 60, onChanged: (v) => text = v),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(context, text.trim()), child: const Text('إضافة')),
        ],
      ),
    );
    if (result == null || result.isEmpty) return;
    change(() {
      if (!base.contains(result) && !custom.contains(result)) custom.add(result);
      current = result;
      count = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!ready) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    return Scaffold(
      appBar: AppBar(
        backgroundColor: green,
        foregroundColor: gold,
        centerTitle: true,
        title: const Text('مسبحة'),
        actions: [
          IconButton(
            tooltip: 'الصوت',
            icon: Icon(sound ? Icons.volume_up : Icons.volume_off),
            onPressed: () {
              change(() => sound = !sound);
              if (!sound) tts.stop();
            },
          ),
          IconButton(
            tooltip: 'تصفير العداد',
            icon: const Icon(Icons.refresh),
            onPressed: () {
              final old = count;
              final dhikr = current;
              change(() => count = 0);
              ScaffoldMessenger.of(context)
                ..clearSnackBars()
                ..showSnackBar(SnackBar(
                  content: const Text('تم تصفير العداد'),
                  action: SnackBarAction(label: 'تراجع', onPressed: () {
                    if (current == dhikr) change(() => count = old);
                  }),
                ));
            },
          ),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(builder: (context, box) {
          final size = (box.biggest.shortestSide * 0.75).clamp(200.0, 360.0);
          return SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight, minWidth: box.maxWidth),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  const Padding(
                    padding: EdgeInsets.all(12),
                    child: Column(children: [
                      ClipOval(child: Image(image: AssetImage('assets/icon.png'), width: 90, height: 90)),
                      Text('اسمك يا ربي',
                          style: TextStyle(fontSize: 30, color: gold, fontWeight: FontWeight.bold)),
                    ]),
                  ),
                  Wrap(
                    spacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      for (final d in [...base, ...custom])
                        InputChip(
                          label: Text(d),
                          selected: d == current,
                          showCheckmark: false,
                          selectedColor: green,
                          onPressed: () {
                            if (d != current) {
                              change(() {
                                current = d;
                                count = 0;
                              });
                            }
                          },
                          onDeleted: custom.contains(d)
                              ? () => change(() {
                                    custom.remove(d);
                                    if (current == d) {
                                      current = base.first;
                                      count = 0;
                                    }
                                  })
                              : null,
                        ),
                      ActionChip(
                          avatar: const Icon(Icons.add),
                          label: const Text('ذكر جديد'),
                          onPressed: addCustom),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(current,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 34, color: gold, fontWeight: FontWeight.bold)),
                  ),
                  SizedBox.square(
                    dimension: size,
                    child: CustomPaint(
                      painter: Beads(count),
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Material(
                          color: green,
                          shape: const CircleBorder(),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: tap,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text('$count',
                                    style: TextStyle(
                                        fontSize: size * .28, color: ivory, fontWeight: FontWeight.bold)),
                                const Text('اضغط للتسبيح', style: TextStyle(color: gold)),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  OutlinedButton.icon(
                      onPressed: () => speak(current),
                      icon: const Icon(Icons.volume_up),
                      label: const Text('اقرأها لي')),
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text('المجموع الكلي: $total', style: const TextStyle(color: ivory)),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

// حبّات المسبحة: كل تسبيحة تضيء حبّة
class Beads extends CustomPainter {
  const Beads(this.count);
  final int count;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2 - 6;
    final step = 2 * pi * radius / target;
    for (var i = 0; i < target; i++) {
      final angle = -pi / 2 - 2 * pi * i / target;
      final lit = i < count;
      canvas.drawCircle(
        center + Offset(cos(angle), sin(angle)) * radius,
        step * (lit ? .45 : .3),
        Paint()..color = lit ? gold : const Color(0x40F6F1DF),
      );
    }
  }

  @override
  bool shouldRepaint(Beads old) => old.count != count;
}
