import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'data.dart';

void main() => runApp(const App());

class App extends StatelessWidget {
  const App({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'دليل الثقافة الزوجية',
        theme: ThemeData(
          useMaterial3: true,
          colorSchemeSeed: const Color(0xFF8E3B5C),
          brightness: Brightness.light,
        ),
        builder: (c, w) => Directionality(textDirection: TextDirection.rtl, child: w ?? const SizedBox()),
        home: const Home(),
      );
}

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  int tab = 0;
  Set<String> favs = {};
  SharedPreferences? prefs;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      prefs = await SharedPreferences.getInstance();
      favs = (prefs!.getStringList('favs') ?? []).toSet();
    } catch (_) {}
    if (!mounted) return;
    setState(() => loading = false);
    if (!(prefs?.getBool('ok18') ?? false)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _gate());
    }
  }

  void _gate() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (c) => PopScope(
        canPop: false,
        child: AlertDialog(
          title: const Text('تنبيه'),
          content: const Text(
              'هذا التطبيق تثقيفي للأزواج البالغين فقط (18 سنة فأكثر). المعلومات عامة ولا تغني عن استشارة الطبيب أو المختص.'),
          actions: [
            TextButton(onPressed: () => SystemNavigator.pop(), child: const Text('خروج')),
            FilledButton(
              onPressed: () {
                prefs?.setBool('ok18', true);
                Navigator.pop(c);
              },
              child: const Text('أنا بالغ وأوافق'),
            ),
          ],
        ),
      ),
    );
  }

  void toggle(String id) {
    setState(() => favs.contains(id) ? favs.remove(id) : favs.add(id));
    prefs?.setStringList('favs', favs.toList());
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final pages = <Widget>[
      const TopicList(items: articles),
      PositionsPage(key: const ValueKey('all'), favs: favs, onFav: toggle, onlyFavs: false),
      const TopicList(items: healthTopics, banner: 'معلومات عامة وليست وصفة علاجية. استشر الطبيب لحالتك.'),
      PositionsPage(key: const ValueKey('fav'), favs: favs, onFav: toggle, onlyFavs: true),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('دليل الثقافة الزوجية'), centerTitle: true),
      body: pages[tab],
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.menu_book_outlined), label: 'مقالات'),
          NavigationDestination(icon: Icon(Icons.favorite_border), label: 'الأوضاع'),
          NavigationDestination(icon: Icon(Icons.health_and_safety_outlined), label: 'الصحة'),
          NavigationDestination(icon: Icon(Icons.bookmark_border), label: 'المفضلة'),
        ],
      ),
    );
  }
}

class TopicList extends StatelessWidget {
  final List<Article> items;
  final String? banner;
  const TopicList({super.key, required this.items, this.banner});
  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        if (banner != null)
          Card(
            color: Theme.of(context).colorScheme.secondaryContainer,
            child: Padding(padding: const EdgeInsets.all(12), child: Text(banner!)),
          ),
        for (final a in items)
          Card(
            child: ListTile(
              leading: Icon(a.icon),
              title: Text(a.title, style: const TextStyle(fontWeight: FontWeight.bold)),
              trailing: const Icon(Icons.chevron_left),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ArticlePage(a))),
            ),
          ),
      ],
    );
  }
}

class ArticlePage extends StatelessWidget {
  final Article a;
  const ArticlePage(this.a, {super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(a.title)),
        body: ListView(
          padding: const EdgeInsets.all(18),
          children: [Text(a.body, style: const TextStyle(fontSize: 17, height: 1.8))],
        ),
      );
}

Widget posImage(Pos p, {double h = 180}) => ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Image.asset(
        'assets/positions/${p.id}.jpg',
        height: h,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (c, e, s) => Container(
          height: h,
          width: double.infinity,
          color: Theme.of(c).colorScheme.primaryContainer,
          child: Icon(Icons.favorite, size: 48, color: Theme.of(c).colorScheme.primary),
        ),
      ),
    );

class PositionsPage extends StatefulWidget {
  final Set<String> favs;
  final void Function(String) onFav;
  final bool onlyFavs;
  const PositionsPage({super.key, required this.favs, required this.onFav, required this.onlyFavs});
  @override
  State<PositionsPage> createState() => _PositionsPageState();
}

class _PositionsPageState extends State<PositionsPage> {
  String q = '';
  String level = 'الكل';

  @override
  Widget build(BuildContext context) {
    final list = positions.where((p) {
      if (widget.onlyFavs && !widget.favs.contains(p.id)) return false;
      if (level != 'الكل' && p.level != level) return false;
      if (q.isNotEmpty && !(p.name.contains(q) || p.desc.contains(q))) return false;
      return true;
    }).toList();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          child: TextField(
            decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'ابحث', border: OutlineInputBorder()),
            onChanged: (v) => setState(() => q = v.trim()),
          ),
        ),
        SizedBox(
          height: 52,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            children: [
              for (final l in ['الكل', 'سهل', 'متوسط', 'متقدم'])
                Padding(
                  padding: const EdgeInsets.all(4),
                  child: ChoiceChip(label: Text(l), selected: level == l, onSelected: (_) => setState(() => level = l)),
                ),
            ],
          ),
        ),
        Expanded(
          child: list.isEmpty
              ? Center(child: Text(widget.onlyFavs ? 'لا توجد عناصر في المفضلة بعد' : 'لا توجد نتائج'))
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: list.length,
                  itemBuilder: (c, i) {
                    final p = list[i];
                    final fav = widget.favs.contains(p.id);
                    return Card(
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => PositionDetail(p: p, fav: fav, onFav: widget.onFav)),
                        ).then((_) => setState(() {})),
                        child: Padding(
                          padding: const EdgeInsets.all(10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              posImage(p, h: 120),
                              const SizedBox(height: 8),
                              Row(children: [
                                Expanded(child: Text(p.name, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold))),
                                Chip(label: Text(p.level)),
                                IconButton(
                                  icon: Icon(fav ? Icons.bookmark : Icons.bookmark_border),
                                  onPressed: () {
                                    widget.onFav(p.id);
                                    setState(() {});
                                  },
                                ),
                              ]),
                              Text(p.desc, maxLines: 2, overflow: TextOverflow.ellipsis),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class PositionDetail extends StatefulWidget {
  final Pos p;
  final bool fav;
  final void Function(String) onFav;
  const PositionDetail({super.key, required this.p, required this.fav, required this.onFav});
  @override
  State<PositionDetail> createState() => _PositionDetailState();
}

class _PositionDetailState extends State<PositionDetail> {
  late bool fav = widget.fav;
  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    return Scaffold(
      appBar: AppBar(
        title: Text(p.name),
        actions: [
          IconButton(
            icon: Icon(fav ? Icons.bookmark : Icons.bookmark_border),
            onPressed: () {
              widget.onFav(p.id);
              setState(() => fav = !fav);
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          posImage(p, h: 240),
          const SizedBox(height: 14),
          Chip(label: Text('المستوى: ${p.level}')),
          const SizedBox(height: 10),
          Text(p.desc, style: const TextStyle(fontSize: 17, height: 1.8)),
          const SizedBox(height: 12),
          Card(
            color: Theme.of(context).colorScheme.secondaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text('نصيحة: ${p.tip}', style: const TextStyle(fontSize: 16, height: 1.7)),
            ),
          ),
          const SizedBox(height: 12),
          const Text('توقفا فورًا عند الألم أو الانزعاج، وراعيا راحة الطرفين.', style: TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }
}
