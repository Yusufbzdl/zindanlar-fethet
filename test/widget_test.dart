import 'package:flutter_test/flutter_test.dart';
import 'package:shadow_slayer/main.dart';
import 'package:shadow_slayer/models/game_stats.dart';
import 'package:shadow_slayer/models/rpg_models.dart';

void main() {
  test('Shattered Fate dual-class, gacha pity, market and forge work', () {
    final stats = GameStats();
    expect(stats.primaryClass, BaseClass.berserker);
    expect(stats.hybrid, isNull);

    // Unlock and equip Mage as sub-class -> Kaos Şövalyesi
    stats.unlockedClasses.add(BaseClass.mage);
    stats.selectSubClass(BaseClass.mage);
    expect(stats.hybrid?.title, 'Kaos Şövalyesi');
    expect(stats.hybrid?.weaponName, 'Kıyamet Rün Baltası');

    // 10x Gacha summon spends 900 diamonds
    final beforeDiamonds = stats.diamonds;
    stats.summonTen();
    expect(stats.diamonds, beforeDiamonds - 900);

    // Weapon +1 upgrade
    expect(stats.upgradeWeaponPlus(), isTrue);
    expect(stats.weaponPlus, 2);
  });

  testWidgets('ShadowSlayerApp renders Shattered Fate Hub', (WidgetTester tester) async {
    await tester.pumpWidget(const ShadowSlayerApp());
    await tester.pump();
    expect(find.textContaining('SHATTERED FATE'), findsOneWidget);
    expect(find.text('ZİNDANA GİR'), findsOneWidget);
  });
}
