import 'package:url_launcher/url_launcher.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'recipes.dart';
import 'seasonings.dart';

const green = Color(0xff29674d);
const cream = Color(0xfff8f7f1);
const categories = ['Бүгд', 'Монгол хоол', 'Гадаад хоол', 'Хялбар хоол'];
const foreignCountries = {'Солонгос', 'Франц', 'Итали'};
bool recipeInGroup(Recipe r, String group) => switch (group) {
      'Монгол хоол' => r.category == 'Монгол',
      'Гадаад хоол' => foreignCountries.contains(r.category),
      'Хялбар хоол' => r.minutes <= 15,
      _ => true,
    };
const basics = {'Ус', 'Давс', 'Тос', 'Хар перец'};
const estimatedPortions = {'tsuivan', 'guriltai'};
bool isSeasoning(String name) => RegExp(
        r'давс|перец|тос|сармис|гой?чужан|гочүжан|соус|сүмс|кимчиний шүүс|гүнжидийн үр|гоньд',
        caseSensitive: false)
    .hasMatch(name);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  runApp(AmtApp(store: AmtStore(prefs)));
}

// Shared State: нүүр, дэлгэрэнгүй, дуртай болон миний орц нэг өгөгдөл ашиглана.
class AmtStore extends ChangeNotifier {
  final SharedPreferences prefs;
  late final Set<String> favorites;
  final Map<String, int> pantry = {};
  AmtStore(this.prefs) {
    favorites = (prefs.getStringList('favorites') ?? []).toSet();
    try {
      final data = jsonDecode(prefs.getString('pantry') ?? '{}') as Map;
      for (final e in data.entries) {
        if (e.key is String && e.value is int && e.value > 0) {
          pantry[e.key as String] = e.value as int;
        }
      }
    } catch (_) {
      pantry.clear();
    }
  }
  void toggle(String id) {
    if (!favorites.remove(id)) favorites.add(id);
    prefs.setStringList('favorites', favorites.toList());
    notifyListeners();
  }

  String key(String name, String unit) => '$name|$unit';
  void put(String name, String unit, int amount) {
    pantry[key(name, unit)] = amount;
    save();
  }

  void remove(String key) {
    pantry.remove(key);
    save();
  }

  void save() {
    prefs.setString('pantry', jsonEncode(pantry));
    notifyListeners();
  }

  int available(Ingredient i) => pantry[key(i.name, i.unit)] ?? 0;
  List<Ingredient> requiredFor(Recipe r) => r.ingredients
      .where((i) =>
          i.amount > 0 &&
          !isSeasoning(i.name) &&
          !basics.contains(i.name) &&
          !i.name.endsWith('ус'))
      .toList();
  int matched(Recipe r, int portions) => requiredFor(r)
      .where((i) => available(i) >= r.amountFor(i, portions))
      .length;
  List<String> missing(Recipe r, int portions) => requiredFor(r)
      .where((i) => available(i) < r.amountFor(i, portions))
      .map((i) =>
          '${i.name} ${r.amountFor(i, portions) - available(i)} ${i.unit}')
      .toList();
}

class AmtApp extends StatelessWidget {
  final AmtStore store;
  const AmtApp({super.key, required this.store});
  @override
  Widget build(BuildContext context) => MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Амт',
      theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: green),
          scaffoldBackgroundColor: cream,
          appBarTheme:
              const AppBarTheme(backgroundColor: cream, foregroundColor: green),
          inputDecorationTheme: InputDecorationTheme(
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none))),
      home: Home(store: store));
}

class Home extends StatefulWidget {
  final AmtStore store;
  const Home({super.key, required this.store});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  int tab = 0;
  String category = 'Бүгд';
  final search = TextEditingController();
  final focus = FocusNode();
  @override
  void dispose() {
    search.dispose();
    focus.dispose();
    super.dispose();
  }

  void select(int i) {
    FocusScope.of(context).unfocus();
    setState(() => tab = i);
    if (i == 1)
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && tab == 1) focus.requestFocus();
      });
  }

  void open(Recipe r) {
    FocusScope.of(context).unfocus();
    Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => RecipePage(recipe: r, store: widget.store)));
  }

  Widget searchBox({bool active = false}) => TextField(
      controller: search,
      focusNode: active ? focus : null,
      onChanged: (_) {
        setState(() {
          if (!active) tab = 1;
        });
      },
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
          hintText: 'Хоолны нэрээр хайх...',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: IconButton(
              icon: const Icon(Icons.close),
              onPressed: () {
                search.clear();
                setState(() {});
              })),
      onTap: active
          ? null
          : () {
              select(1);
            });
  Widget list(List<Recipe> items, {String empty = 'Хоол олдсонгүй'}) =>
      items.isEmpty
          ? EmptyState(icon: Icons.restaurant_menu, text: empty)
          : Column(
              children: items
                  .map((r) => RecipeTile(
                      recipe: r, store: widget.store, onTap: () => open(r)))
                  .toList());
  Widget homePage() =>
      ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
        const Text('Өнөөдөр юу хийх вэ?',
            style: TextStyle(
                fontSize: 27, fontWeight: FontWeight.bold, color: green)),
        const SizedBox(height: 6),
        const Text('Амттай хоолыг өөрийн гараар.'),
        const SizedBox(height: 18),
        searchBox(),
        const SizedBox(height: 18),
        InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: () => select(2),
            child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                    color: green, borderRadius: BorderRadius.circular(22)),
                child: const Row(children: [
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        Text('Миний орц',
                            style: TextStyle(
                                fontSize: 24,
                                color: Colors.white,
                                fontWeight: FontWeight.bold)),
                        SizedBox(height: 6),
                        Text('Гэрт байгаа орцоороо хоол сонгоорой',
                            style: TextStyle(color: Colors.white70))
                      ])),
                  Icon(Icons.kitchen_outlined, size: 54, color: Colors.white)
                ]))),
        const SizedBox(height: 20),
        const SectionTitle('Хоолны төрөл'),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 6, children: [
          for (final group in categories)
            ChoiceChip(
                label: Text(group),
                selected: category == group,
                onSelected: (_) => setState(() => category = group))
        ]),
        const SizedBox(height: 20),
        SectionTitle(category == 'Бүгд' ? 'Санал болгох жор' : category),
        if (category == 'Хялбар хоол') const Text('15 минут хүртэлх жорууд'),
        const SizedBox(height: 8),
        list(recipes.where((r) => recipeInGroup(r, category)).toList())
      ]);
  Widget searchPage() => ListView(padding: const EdgeInsets.all(16), children: [
        searchBox(active: true),
        const SizedBox(height: 18),
        const SectionTitle('Хайлтын үр дүн'),
        const SizedBox(height: 10),
        list(recipes
            .where((r) =>
                r.name.toLowerCase().contains(search.text.trim().toLowerCase()))
            .toList())
      ]);
  Widget favoritePage() =>
      ListView(padding: const EdgeInsets.all(16), children: [
        const SectionTitle('Хадгалсан жорууд'),
        const SizedBox(height: 10),
        list(
            recipes
                .where((r) => widget.store.favorites.contains(r.id))
                .toList(),
            empty:
                'Дуртай хоол хараахан байхгүй. Зүрхэн дээр дарж хадгалаарай.')
      ]);
  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) => Scaffold(
          appBar: AppBar(
              title: Text(['АМТ', 'Хайх', 'Миний орц', 'Дуртай хоол'][tab],
                  style: const TextStyle(fontWeight: FontWeight.w900)),
              centerTitle: false),
          drawer: Drawer(
              child: SafeArea(
                  child: Column(children: [
            const DrawerHeader(
                child: Center(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.restaurant, size: 50, color: green),
              Text('АМТ',
                  style: TextStyle(
                      fontSize: 28, fontWeight: FontWeight.bold, color: green)),
              Text('Хоолны жорын апп')
            ]))),
            for (int i = 0; i < 4; i++)
              ListTile(
                  leading: Icon([
                    Icons.home,
                    Icons.search,
                    Icons.kitchen,
                    Icons.favorite
                  ][i]),
                  title: Text(['Нүүр', 'Хайлт', 'Миний орц', 'Дуртай хоол'][i]),
                  selected: tab == i,
                  onTap: () {
                    Navigator.pop(context);
                    select(i);
                  }),
            ListTile(
                leading: const Icon(Icons.info_outline),
                title: const Text('Аппын тухай'),
                onTap: () {
                  Navigator.pop(context);
                  showAboutDialog(
                      context: context,
                      applicationName: 'Амт',
                      applicationVersion: '1.0.0',
                      children: [
                        const Text(
                            'Flutter / Dart • Мобайл программчлалын бие даалт. Жорууд нь гэрийн нөхцөлд тохируулсан жишээ.')
                      ]);
                })
          ]))),
          body: IndexedStack(index: tab, children: [
            homePage(),
            searchPage(),
            PantryPage(store: widget.store, onOpen: open),
            favoritePage()
          ]),
          bottomNavigationBar: NavigationBar(
              selectedIndex: tab,
              onDestinationSelected: select,
              destinations: const [
                NavigationDestination(
                    icon: Icon(Icons.home_outlined),
                    selectedIcon: Icon(Icons.home),
                    label: 'Нүүр'),
                NavigationDestination(icon: Icon(Icons.search), label: 'Хайх'),
                NavigationDestination(
                    icon: Icon(Icons.kitchen_outlined), label: 'Миний орц'),
                NavigationDestination(
                    icon: Icon(Icons.favorite_border),
                    selectedIcon: Icon(Icons.favorite),
                    label: 'Дуртай')
              ])));
}

class SectionTitle extends StatelessWidget {
  final String text;
  const SectionTitle(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Text(text,
      style: const TextStyle(
          fontSize: 20, fontWeight: FontWeight.bold, color: green));
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String text;
  const EmptyState({super.key, required this.icon, required this.text});
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.all(30),
      child: Column(children: [
        Icon(icon, size: 50, color: Colors.grey),
        const SizedBox(height: 12),
        Text(text, textAlign: TextAlign.center)
      ]));
}

class FoodPhoto extends StatelessWidget {
  final Recipe recipe;
  final bool thumbnail;
  const FoodPhoto({super.key, required this.recipe, this.thumbnail = false});

  @override
  Widget build(BuildContext context) {
    final asset = recipe.photoAsset;
    const fill = Color(0xffeef2e9);
    Widget placeholder([bool busy = false]) => SizedBox(
          width: thumbnail ? 120 : 460,
          height: thumbnail ? 96 : 180,
          child: Center(
            child: busy
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.restaurant, size: 36, color: green),
          ),
        );
    final photo = asset != null
        ? Image.asset(asset,
            fit: BoxFit.contain,
            filterQuality: FilterQuality.medium,
            semanticLabel: '${recipe.name} зураг',
            errorBuilder: (_, __, ___) => placeholder())
        : Image.network(recipe.photoUrl,
            fit: BoxFit.contain,
            filterQuality: FilterQuality.medium,
            semanticLabel: '${recipe.name} зураг',
            errorBuilder: (_, __, ___) => placeholder(),
            loadingBuilder: (_, child, progress) =>
                progress == null ? child : placeholder(true));
    if (thumbnail) {
      return ColoredBox(color: fill, child: Center(child: photo));
    }
    return Center(
        child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 720, maxHeight: 400),
      child: ClipRRect(borderRadius: BorderRadius.circular(16), child: photo),
    ));
  }
}

class SourceLink extends StatelessWidget {
  final String label, url;
  const SourceLink({super.key, required this.label, required this.url});
  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          icon: const Icon(Icons.open_in_new, size: 16),
          label: Text(label),
          onPressed: () async {
            var opened = false;
            try {
              opened = await launchUrl(Uri.parse(url),
                  mode: LaunchMode.externalApplication,
                  webOnlyWindowName: '_blank');
            } catch (_) {
              // Still offer the address if the platform cannot open an external page.
            }
            if (!opened && context.mounted) {
              showDialog<void>(
                  context: context,
                  builder: (dialogContext) => AlertDialog(
                          title: const Text('Эх сурвалжийн холбоос'),
                          content: SelectableText(url),
                          actions: [
                            TextButton(
                                onPressed: () => Navigator.pop(dialogContext),
                                child: const Text('Хаах'))
                          ]));
            }
          },
        ),
      );
}

class RecipeTile extends StatelessWidget {
  final Recipe recipe;
  final AmtStore store;
  final VoidCallback onTap;
  final String? note;
  const RecipeTile(
      {super.key,
      required this.recipe,
      required this.store,
      required this.onTap,
      this.note});
  @override
  Widget build(BuildContext context) => Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
          onTap: onTap,
          child: Row(children: [
            SizedBox(
                width: 120,
                height: 96,
                child: FoodPhoto(recipe: recipe, thumbnail: true)),
            Expanded(
                child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(recipe.name,
                              style: const TextStyle(
                                  fontSize: 17, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 5),
                          Text('${recipe.category} • ${recipe.minutes} мин'),
                          if (note != null) ...[
                            const SizedBox(height: 5),
                            Text(note!,
                                style:
                                    const TextStyle(fontSize: 12, color: green))
                          ]
                        ]))),
            IconButton(
                tooltip: 'Дуртай хоол',
                onPressed: () => store.toggle(recipe.id),
                icon: Icon(
                    store.favorites.contains(recipe.id)
                        ? Icons.favorite
                        : Icons.favorite_border,
                    color: store.favorites.contains(recipe.id)
                        ? Colors.red
                        : green))
          ])));
}

class RecipePage extends StatefulWidget {
  final Recipe recipe;
  final AmtStore store;
  const RecipePage({super.key, required this.recipe, required this.store});
  @override
  State<RecipePage> createState() => _RecipePageState();
}

class _RecipePageState extends State<RecipePage> {
  int? portions;
  @override
  void initState() {
    super.initState();
    if (widget.recipe.id == 'khorkhog') portions = 1;
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.recipe;
    final batch = sourceSeasonings[r.id]!;
    final selected = portions ?? r.basePortions;
    return ListenableBuilder(
        listenable: widget.store,
        builder: (context, _) => Scaffold(
            appBar: AppBar(title: Text(r.name), actions: [
              IconButton(
                  onPressed: () => widget.store.toggle(r.id),
                  icon: Icon(
                      widget.store.favorites.contains(r.id)
                          ? Icons.favorite
                          : Icons.favorite_border,
                      color: Colors.red))
            ]),
            body: RecipeDetailLayout(recipe: r, info: [
              Text(r.name,
                  style: const TextStyle(
                      fontSize: 28, fontWeight: FontWeight.bold, color: green)),
              Text('${r.category} • ${r.minutes} минут'),
              const SizedBox(height: 16),
              const SectionTitle('Порц'),
              if (estimatedPortions.contains(r.id))
                const Text(
                    'Эх жор хүний тоо заагаагүй. АМТ бүтэн жорыг 3 хүнийх гэж баримжаалав.'),
              if (r.id == 'kimchi')
                const Text(
                    'Эх жор 2–3 хүнийх. Тооцоонд бүтэн жорыг 3 хүнийхээр авлаа.'),
              if (r.id == 'khorkhog')
                const Text('Тохиргоо: 1 хүнд 1 кг 500 г ястай мах.'),
              const SizedBox(height: 8),
              Wrap(spacing: 8, children: [
                ChoiceChip(
                    label: const Text('Эх жор'),
                    selected: portions == null,
                    onSelected: (_) => setState(() => portions = null)),
                ...List.generate(
                    5,
                    (i) => ChoiceChip(
                        label: Text('${i + 1} хүн'),
                        selected: portions == i + 1,
                        onSelected: (_) => setState(() => portions = i + 1))),
              ]),
              const SizedBox(height: 20),
              const SectionTitle('Үндсэн орц'),
              if (portions != null)
                const Text('Энэ тооцоо үндсэн орцод л үйлчилнэ.'),
              for (final ingredient
                  in r.ingredients.where((i) => !isSeasoning(i.name)))
                Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(children: [
                      Expanded(child: Text(ingredient.name)),
                      Expanded(
                          child: Text(r.amountLabel(ingredient, selected),
                              textAlign: TextAlign.end,
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold)))
                    ])),
              const Divider(),
              const SectionTitle('Эх жорын амтлагч'),
              Text(batch.$1),
              const Text(
                  'Доорх нь бүтэн жорын хэмжээ. Бага порцод бүтнээр нь нэмж болохгүй.'),
              for (final spice in batch.$2)
                Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(children: [
                      Expanded(child: Text(spice.$1)),
                      Expanded(
                          child: Text(spice.$2,
                              textAlign: TextAlign.end,
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold)))
                    ])),
              const Divider(),
              const SectionTitle('Хийх дараалал'),
              const SizedBox(height: 8),
              for (var i = 0; i < r.steps.length; i++)
                Card(
                    elevation: 0,
                    child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        child: Text('${i + 1}. ${r.steps[i]}'))),
              const SizedBox(height: 20),
              const SectionTitle('Эх сурвалж'),
              if (r.note.isNotEmpty)
                Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(r.note)),
              SourceLink(label: 'Жор: ${r.sourceName}', url: r.recipeSource),
              if (r.photoAsset == null && r.photo.isNotEmpty)
                SourceLink(label: 'Зураг: Wikimedia Commons', url: r.source)
            ])));
  }
}

class RecipeDetailLayout extends StatelessWidget {
  final Recipe recipe;
  final List<Widget> info;
  const RecipeDetailLayout(
      {super.key, required this.recipe, required this.info});

  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(builder: (context, limits) {
        final wide = limits.maxWidth >= 820;
        final picture = FoodPhoto(recipe: recipe);
        final details = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch, children: info);
        return ListView(
          padding: EdgeInsets.symmetric(
              horizontal: wide ? 32 : 16, vertical: wide ? 24 : 16),
          children: [
            Center(
                child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1420),
              child: wide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                          Expanded(flex: 5, child: picture),
                          const SizedBox(width: 32),
                          Expanded(flex: 6, child: details),
                        ])
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                          picture,
                          const SizedBox(height: 16),
                          details,
                        ]),
            )),
          ],
        );
      });
}

class PantryPage extends StatefulWidget {
  final AmtStore store;
  final ValueChanged<Recipe> onOpen;
  const PantryPage({super.key, required this.store, required this.onOpen});
  @override
  State<PantryPage> createState() => _PantryPageState();
}

class _PantryPageState extends State<PantryPage> {
  final name = TextEditingController(), amount = TextEditingController();
  String unit = 'г';
  int portions = 1;
  bool showAll = false;
  final form = GlobalKey<FormState>();
  @override
  void dispose() {
    name.dispose();
    amount.dispose();
    super.dispose();
  }

  Iterable<Ingredient> get pantryIngredients =>
      recipes.expand((r) => r.ingredients).where((i) =>
          i.amount > 0 &&
          !isSeasoning(i.name) &&
          !basics.contains(i.name) &&
          !i.name.endsWith('ус'));
  List<String> get suggestions =>
      pantryIngredients.map((i) => i.name).toSet().toList()..sort();
  List<String> get units =>
      {'г', 'ш', 'мл', ...pantryIngredients.map((i) => i.unit)}.toList();
  void add() {
    if (!form.currentState!.validate()) return;
    final raw = name.text.trim();
    final canonical = suggestions.firstWhere(
        (n) => n.toLowerCase() == raw.toLowerCase(),
        orElse: () => raw);
    widget.store.put(canonical, unit, int.parse(amount.text.trim()));
    name.clear();
    amount.clear();
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final store = widget.store;
        final ranked = recipes
            .where((r) =>
                store.matched(r, portions) > 0 &&
                (showAll || store.missing(r, portions).isEmpty))
            .toList()
          ..sort((a, b) {
            final x = store.matched(a, portions) / store.requiredFor(a).length;
            final y = store.matched(b, portions) / store.requiredFor(b).length;
            return y.compareTo(x);
          });
        return ListView(padding: const EdgeInsets.all(16), children: [
          const SectionTitle('Гэрт ямар орц байна вэ?'),
          const SizedBox(height: 10),
          const Text(
              'Орцын нэр, хэмжээг бичнэ үү. Жишээ: Өндөг 2 ш, Төмс 500 г.'),
          const SizedBox(height: 12),
          Form(
              key: form,
              child: Column(children: [
                TextFormField(
                    controller: name,
                    decoration: const InputDecoration(labelText: 'Орцын нэр'),
                    validator: (v) =>
                        v == null || v.trim().isEmpty || v.contains('|')
                            ? 'Орцын нэрээ зөв оруулна уу'
                            : null),
                const SizedBox(height: 8),
                SizedBox(
                    height: 43,
                    child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: suggestions.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 6),
                        itemBuilder: (_, i) => ActionChip(
                            label: Text(suggestions[i]),
                            onPressed: () {
                              final selected = suggestions[i];
                              name.text = selected;
                              setState(() => unit = pantryIngredients
                                  .firstWhere((e) => e.name == selected)
                                  .unit);
                            }))),
                const SizedBox(height: 8),
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(
                      child: TextFormField(
                          controller: amount,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Хэмжээ'),
                          validator: (v) {
                            final n = int.tryParse(v?.trim() ?? '');
                            return n == null || n <= 0 || n > 100000
                                ? 'Эерэг бүхэл тоо'
                                : null;
                          })),
                  const SizedBox(width: 8),
                  SizedBox(
                      width: 125,
                      child: InputDecorator(
                          decoration: const InputDecoration(),
                          child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                  isExpanded: true,
                                  value: unit,
                                  items: units
                                      .map((u) => DropdownMenuItem(
                                          value: u, child: Text(u)))
                                      .toList(),
                                  onChanged: (v) =>
                                      setState(() => unit = v ?? 'г')))))
                ]),
                const SizedBox(height: 12),
                SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                        onPressed: add,
                        icon: const Icon(Icons.add),
                        label: const Text('Орц нэмэх / шинэчлэх')))
              ])),
          const SizedBox(height: 20),
          const SectionTitle('Байгаа орц'),
          if (store.pantry.isEmpty)
            const Padding(
                padding: EdgeInsets.all(12),
                child: Text('Орц нэмээгүй байна.')),
          for (final e in store.pantry.entries)
            Card(
                elevation: 0,
                child: ListTile(
                    title: Text(e.key.split('|').first),
                    subtitle: Text('${e.value} ${e.key.split('|').last}'),
                    trailing: IconButton(
                        onPressed: () => store.remove(e.key),
                        icon: const Icon(Icons.delete_outline)))),
          const SizedBox(height: 16),
          const SectionTitle('Хийж болох хоол'),
          const Text(
              'Ус, давс, тос, перец болон хэмжээг заагаагүй орцыг тооцохгүй.'),
          Wrap(
              spacing: 6,
              children: List.generate(
                  5,
                  (i) => ChoiceChip(
                      label: Text('${i + 1} хүн'),
                      selected: portions == i + 1,
                      onSelected: (_) => setState(() => portions = i + 1)))),
          SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Дутуу орцтой жор харуулах'),
              value: showAll,
              onChanged: (v) => setState(() => showAll = v)),
          if (ranked.isEmpty)
            const EmptyState(
                icon: Icons.soup_kitchen_outlined,
                text:
                    'Тохирох жор алга. Нэмэлт орц оруулах эсвэл дутуу орцтой жорыг харуулна уу.'),
          for (final r in ranked)
            RecipeTile(
                recipe: r,
                store: store,
                onTap: () => widget.onOpen(r),
                note: store.missing(r, portions).isEmpty
                    ? 'Бүх үндсэн орц хүрэлцээтэй'
                    : 'Дутуу: ${store.missing(r, portions).join(', ')}')
        ]);
      });
}
