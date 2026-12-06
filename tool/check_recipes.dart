import '../lib/recipes.dart';
import '../lib/seasonings.dart';

void verify(bool value) {
  if (!value) throw StateError('Recipe verification failed');
}

void main() {
  verify(recipes.length == 9);
  verify(!recipes.any((r)=>const {'ratatouille','rice','soup'}.contains(r.id)));
  for (final id in const ['tsuivan','buuz','khuushuur','kimchi','bibimbap','omelette']) {
    final recipe=recipes.firstWhere((r)=>r.id==id);
    verify(recipe.photoAsset?.contains('user-$id.') ?? false);
  }
  verify(recipes.map((r) => r.id).toSet().length == 9);
  for (final recipe in recipes) {
    verify(Uri.parse(recipe.recipeSource).scheme == 'https');
    for (var n = 1; n <= 5; n++) {
      for (final ingredient in recipe.ingredients) {
        final label = recipe.amountLabel(ingredient, n);
        verify(!RegExp(r'[½¼¾⅓⅔]|[0-9][.,][0-9]').hasMatch(label));
        verify(recipe.amountFor(ingredient, n) >= 0);
        if (ingredient.amount > 0 && ingredient.maxAmount == null) verify(label.startsWith('${recipe.amountFor(ingredient, n)} '));
      }
    }
  }
  final soup = recipes.firstWhere((r) => r.id == 'guriltai');
  verify(soup.amountLabel(soup.ingredients.first, soup.basePortions) == '200 г');
  verify(soup.photoAsset != null);
  verify(soup.amountLabel(soup.ingredients.first, 1) == '67 г');
  verify(soup.amountLabel(soup.ingredients.first, 5) == '333 г');
  final khorkhog = recipes.firstWhere((r) => r.id == 'khorkhog');
  verify(khorkhog.amountLabel(khorkhog.ingredients.first, khorkhog.basePortions) == '1500 г');
  verify(khorkhog.photoAsset != null);
  for(var n=1;n<=5;n++){
    verify(khorkhog.amountLabel(khorkhog.ingredients.first,n)=='${1500*n} г');
    verify(khorkhog.amountLabel(khorkhog.ingredients[1],n)=='${3*n}–${4*n} ширхэг');
  }
  verify(sourceSeasonings.length == recipes.length);
  verify(sourceSeasonings['buuz']!.$2.contains(('Давс','Амталгаагаар')));
  verify(sourceSeasonings['kimchi']!.$2.contains(('Гочүжан','2–3 хоолны халбага')));
  print('Verified source-batch quantities, all 9 seasoning panels, and photo references.');
}
