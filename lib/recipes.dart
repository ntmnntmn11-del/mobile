class Ingredient {
  final String name, unit;
  final int amount;
  final int? maxAmount;
  const Ingredient(this.name, this.amount, this.unit, [this.maxAmount]);

  // A zero amount means the source doesn't prescribe a fixed amount.
  int forPortions(int portions, int basePortions) {
    final scaled = (amount * portions / basePortions).round();
    return amount > 0 && scaled == 0 ? 1 : scaled;
  }

  String labelFor(int portions, int basePortions) {
    if (amount == 0) return unit;
    final n=forPortions(portions, basePortions);
    if(maxAmount!=null) {
      final high=(maxAmount!*portions/basePortions).round();
      return '$n–$high $unit';
    }
    return '$n $unit';
  }
}

class Recipe {
  final String id, name, category, photo, sourceName, recipeSource, note;
  final String? photoAsset, photoCredit;
  final int minutes, basePortions;
  final List<Ingredient> ingredients;
  final List<String> steps;

  const Recipe(this.id, this.name, this.category, this.minutes, this.photo,
      this.ingredients, this.steps,
      {required this.sourceName, required this.recipeSource,
      this.basePortions = 1, this.note = '', this.photoAsset, this.photoCredit});

  String get photoUrl => 'https://commons.wikimedia.org/wiki/Special:FilePath/${Uri.encodeComponent(photo)}?width=800';
  String get source => 'https://commons.wikimedia.org/wiki/File:${Uri.encodeComponent(photo)}';
  int amountFor(Ingredient ingredient, int portions) => ingredient.forPortions(portions, basePortions);
  String amountLabel(Ingredient ingredient, int portions) => ingredient.labelFor(portions, basePortions);
}

const _mongol = 'https://www.mongolfood.info/en/recipes';
const _portionEstimate = 'Эх сурвалж порцын тоо заагаагүй. Порцын тооцоо нь АМТ-ын баримжаа.';
const _salt = Ingredient('Давс',0,'амталгаагаар');
const _pepper = Ingredient('Хар перец',0,'амталгаагаар');
const _oil = Ingredient('Тос',0,'шаардлагатай хэмжээгээр');
const _water = Ingredient('Ус',0,'шаардлагатай хэмжээгээр');
const _doughIngredients = <Ingredient>[
  Ingredient('Татсан мах',300,'г'), Ingredient('Гурил',250,'г'),
  Ingredient('Сонгино',1,'ш'), Ingredient('Сармис',2,'ш'),
  Ingredient('Гурил зуурах ус',150,'мл'), Ingredient('Шанзны ус',0,'3–5 хоолны халбага'), _salt, _pepper
];

const recipes = <Recipe>[
  Recipe('tsuivan','Цуйван','Монгол',25-30,'Tsuivan.jpg',[
    Ingredient('Хонины мах',200,'г'),Ingredient('Гурил',300,'г'),
    Ingredient('Байцаа, лууван',350,'г'),Ingredient('Сонгино',1,'ш'),
    Ingredient('Сармис',2,'ш'),Ingredient('Гурил зуурах ус',200,'мл'),
    Ingredient('Хуурах үед нэмэх ус',0,'2–4 хоолны халбага'),_oil,_salt,_pepper],
    ['Гурилаа зуураад 15 минут амраана. Элдэж тослоод давхарлан нарийн хэрчинэ.',
      'Сонгино, мах, ногоогоо хуурч сармис, амтлагч, ус нэмнэ.',
      'Хэрчсэн гурилаа дээр нь тавьж, таглаад 15 минут орчим жигнэнэ.',
      'Гурилаа салгаж, мах ногоотой холино.'],
    photoAsset:'assets/images/user-tsuivan.png',photoCredit:'Хэрэглэгчийн өгсөн зураг',
    sourceName:'MongolFood',recipeSource:'$_mongol/tsuivan.html',basePortions:3,
    note:'$_portionEstimate Хуурахад 2–4 хоолны халбага ус нэмнэ; жигнэх үед ногооны өндрийн гуравны хоёр хүртэл ус нэмнэ.'),
  Recipe('buuz','Бууз','Монгол',25,'Buuz.jpg',_doughIngredients,
    ['Гурилаа зуураад 15 минут амраана.',
      'Мах, сонгино, сармисаа хольж шанзны ус, амтлагчаа нэмнэ.',
      'Гурилаа тасалж элдээд шанзаа хийж чимхэнэ.',
      'Уурын тогоонд мах бүрэн болтол 15–20 минут орчим жигнэнэ.'],
    photoAsset:'assets/images/user-buuz.jpg',photoCredit:'Хэрэглэгчийн өгсөн зураг',
    sourceName:'MongolFood',recipeSource:'$_mongol/buuz.html',basePortions:2,
    note:'Эх жорын үндсэн хоолны 2 хүний хэмжээнээс тооцсон. Шанзны усыг махны шүүслэгээс хамаарч тааруулна.'),
  Recipe('khorkhog','Хорхог','Монгол',120,'', [
    Ingredient('Ястай хонины мах',1500,'г'),
    Ingredient('Төмс',3,'ширхэг',4),
    Ingredient('Лууван',2,'ш'),
    Ingredient('Сонгино',1,'ш'),
    Ingredient('Байцаа',1,'толгой'),
    Ingredient('Ус',0,'Шаардлагатай хэмжээгээр')],
    ['Махаа ястай нь хэсэглэж, ногоогоо томхон хэрчинэ.', 'Уламжлалт хорхогт мах, ногоо, халаасан чулууг ээлжлэн өрж болгодог. Халуун чулуутай аргыг туршлагатай хүн хийнэ.', 'Махаа зөөлөртөл болгож, таваглахаас өмнө чулууг салгана.'],
    sourceName:'Discover Mongolia · Н. Намнансүрэн',recipeSource:'https://www.discovermongolia.mn/blogs/how-to-cook-the-top-10-mongolian-dishes-while-at-home', photoAsset:'assets/images/khorkhog.jpg',photoCredit:'Хэрэглэгчийн өгсөн зураг',note:'Эх жор порц заагаагүй. АМТ-д 1 хүнд 1 кг 500 г ястай махаар тооцох тохиргоо ашиглав.'),
  Recipe('guriltai','Гурилтай шөл','Монгол',35,'',[
    Ingredient('Хонины мах',200,'г'),Ingredient('Ногоо',150,'г'),
    Ingredient('Сонгино',1,'ш'),Ingredient('Хайрч хэрчсэн гурил',300,'г'),
    _water,_salt,_pepper,_oil],
    ['Сонгино, ногоогоо бага тосонд хуурна.',
      'Жижиг хэрчсэн махаа нэмж хуураад ус хийж буцалгана.',
      'Мах зөөлөрсний дараа хайрч хэрчсэн гурилаа хийж 5 минут орчим чанана.',
      'Давс, перецээр амтлаад аягална.'],
    sourceName:'MongolFood',recipeSource:'$_mongol/guriltai-shul.html',
    basePortions:3,photoAsset:'assets/images/guriltai-shul.png',
    photoCredit:'Хэрэглэгчийн өгсөн зураг',
    note:'Эх жор порц, шөлний усны хэмжээ заагаагүй. Бүтэн орцыг харуулав.'),
  Recipe('khuushuur','Хуушуур','Монгол',45,'MongolianKhuushuur.JPG',[
    ..._doughIngredients,_oil],
    ['Гурилаа зуураад амраана.',
      'Мах, сонгино, сармисаа хольж шанзны ус, амтлагчаа нэмнэ.',
      'Гурилаа нимгэн элдэж шанзаа хийгээд захыг сайтар чимхэнэ.',
      'Хоёр талыг нь тосонд шарж махыг бүрэн болгоно.'],
    photoAsset:'assets/images/user-khuushuur.png',photoCredit:'Хэрэглэгчийн өгсөн зураг',
    sourceName:'MongolFood',recipeSource:'$_mongol/khuushuur.html',basePortions:2,
    note:'Эх жорын үндсэн хоолны 2 хүний хэмжээнээс тооцсон. Тосны хэмжээ хайруулын тавагнаас хамаарна.'),
  Recipe('kimchi','Кимчитэй будаа','Солонгос',10,'Korean Kimchi fried rice.jpg',[
    Ingredient('Агшаасан будаа',3,'аяга'),Ingredient('Хэрчсэн исгэлэн кимчи',1,'аяга'),
    Ingredient('Ус',0,'Аяганы дөрөвний нэг'),Ingredient('Ногоон сонгино',1,'ш'),Ingredient('Шарсан гим далайн байцаа',1,'хуудас')],
    ['Тосонд кимчигээ түр хуурна.','Будаа, кимчиний шүүс, ус, гочүжангаа хийж хутгана.','Гүнжидийн тосоор амтлаад сонгино, гим, гүнжидийн үрээр хачирлана.'],
    photoAsset:'assets/images/user-kimchi.png',photoCredit:'Хэрэглэгчийн өгсөн зураг',
    sourceName:'Maangchi',recipeSource:'https://www.maangchi.com/recipe/kimchi-bokkeumbap',basePortions:3, note:'Эхийн 2–3 хүний бүтэн хэмжээ. Өндөг нэмэх нь сонголттой.'),
  Recipe('bibimbap','Бибимбап','Солонгос',35,'Bibimbap.jpg',[
    Ingredient('Агшаасан богино ширхэгтэй будаа',5,'аяга'),Ingredient('Шар буурцгийн соёолж',340,'г'),
    Ingredient('Чанаж шүүсэн бууцай',227,'г'),Ingredient('Том лууван',1,'ш'),Ingredient('Амтат улаан чинжүү',1,'ш'),
    Ingredient('Том цуккини',1,'ш'),Ingredient('Өргөст хэмх',1,'ш'),Ingredient('Ногоон сонгино',0,'3–4 ширхэг'),
    Ingredient('Өөхгүй үхрийн мах',227,'г'),Ingredient('Дэвтээсэн эсвэл шинэ госари',113,'г'),
    Ingredient('Хатаасан доражи',28,'г'),Ingredient('Өндөг',4,'ш')],
    ['Будаагаа агшаана. Хатаасан доражиг эх жорын дагуу дэвтээнэ.','Ногоо бүрийг тусад нь бэлдэж амтална. Амтлагчийн бүтэн жагсаалт болон ногоо тус бүрийн алхмыг эх холбоосоос үзнэ.','Амталсан махаа бүрэн болгож, будаа, ногоо, өндөг, гочүжантай хольж таваглана.'],
    photoAsset:'assets/images/user-bibimbap.png',photoCredit:'Хэрэглэгчийн өгсөн зураг',
    sourceName:'Maangchi',recipeSource:'https://www.maangchi.com/recipe/bibimbap',basePortions:4,
    note:'Эх жорын унц, фунтыг ойролцоо граммаар харуулав.'),
  Recipe('omelette','Франц омлет','Франц',10,'Omelette.jpg',[
    Ingredient('Өндөг',3,'ш'),Ingredient('Тунгаасан цөцгийн тос',30,'мл'),_salt,_pepper],
    ['Өндгөө давс, перецээр амтлаад жигд болтол хутгана.',
      'Хайруулын тавганд цөцгийн тос хайлуулна.',
      'Өндгөө зөөлөн гал дээр хутган барьцалдуулж, болсон омлетаа хуйлна.'],
    photoAsset:'assets/images/user-omelette.png',photoCredit:'Хэрэглэгчийн өгсөн зураг',
    sourceName:'Le Cordon Bleu',recipeSource:'https://www.cordonbleu.edu/news/classic-omelette-recipe/en',note:'1 омлетын жор. Хайрах тос, таваглах тосыг тусад нь хэмжинэ.'),
  Recipe('pasta','Карбонара','Итали',25,'Spaghetti alla Carbonara.jpg', [
    Ingredient('Спагетти',350,'г'),
    Ingredient('Өндөг',3,'ш'),
    Ingredient('Пекорино бяслаг',50,'г'),
    Ingredient('Гуанчале',120,'г')],
    ['Гуанчалег оливын тос, бяцалсан сармистай хуурна. Сармисаа авч, галаас буулгана.', 'Өндөг, пекорино бяслаг, чимх давсаа холино. Гоймонгоо давстай усанд чанана.', 'Халуун гоймонг гуанчале болон өндөгний холимогтой хутгаж, хар перец цацна.'],
    sourceName:'Accademia Italiana della Cucina',recipeSource:'https://www.accademiaitalianadellacucina.it/en/ricette/ricetta/spaghetti-alla-carbonara',basePortions:4),
];
