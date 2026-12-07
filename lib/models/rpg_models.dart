import 'package:flutter/material.dart';

enum BaseClass {
  archer,
  assassin,
  mage,
  berserker,
  // Rare
  ranger,
  shadowBlade,
  elementalist,
  gladiator,
  // Epic
  bloodMage,
  runeKnight,
  poisonAlchemist,
  stormHunter,
  // Mythic
  chronomancer,
  dragonRider,
  voidReaper,
}

enum ClassRarity { common, rare, epic, mythic }

enum ElementRune { none, fire, ice, poison, shadow }

enum ArmorResonance { none, battleMage, mistWeave, vampiric }

enum DungeonBiome { crypt, crystalCave, poisonSwamp, voidFortress }

class AvatarConfig {
  int bodyType; // 0: Atletik, 1: Yapılı
  int hairStyle; // 0..5
  Color hairColor;
  Color eyeColor;
  bool runePaint;

  AvatarConfig({
    this.bodyType = 0,
    this.hairStyle = 0,
    this.hairColor = const Color(0xFFE2E8F0),
    this.eyeColor = const Color(0xFFFF2E55),
    this.runePaint = true,
  });
}

class ClassInfo {
  final BaseClass id;
  final String name;
  final String role;
  final ClassRarity rarity;
  final Color color;
  final IconData icon;
  final String passiveName;
  final String passiveDesc;
  final String skill1Name;
  final String skill2Name;
  final String ultiName;
  final BaseClass archetype; // Maps to core combat kit (archer/assassin/mage/berserker)

  const ClassInfo({
    required this.id,
    required this.name,
    required this.role,
    required this.rarity,
    required this.color,
    required this.icon,
    required this.passiveName,
    required this.passiveDesc,
    required this.skill1Name,
    required this.skill2Name,
    required this.ultiName,
    required this.archetype,
  });
}

class HybridInfo {
  final String title;
  final String weaponName;
  final String synergyName;
  final String synergyDesc;
  final Color color;

  const HybridInfo({
    required this.title,
    required this.weaponName,
    required this.synergyName,
    required this.synergyDesc,
    required this.color,
  });
}

class BiomeInfo {
  final DungeonBiome id;
  final String name;
  final String bossName;
  final String mechanicHint;
  final Color primaryColor;
  final Color tileEven;
  final Color tileOdd;

  const BiomeInfo({
    required this.id,
    required this.name,
    required this.bossName,
    required this.mechanicHint,
    required this.primaryColor,
    required this.tileEven,
    required this.tileOdd,
  });
}

const Map<DungeonBiome, BiomeInfo> kBiomes = {
  DungeonBiome.crypt: BiomeInfo(
    id: DungeonBiome.crypt,
    name: 'Unutulmuş Kripta',
    bossName: 'Kemik Lordu Vaelor',
    mechanicHint: '3 Tabut iskelet çağırır — Tabutları parçala!',
    primaryColor: Color(0xFF94A3B8),
    tileEven: Color(0xFF1A1B26),
    tileOdd: Color(0xFF13141D),
  ),
  DungeonBiome.crystalCave: BiomeInfo(
    id: DungeonBiome.crystalCave,
    name: 'Rünik Kristal Mağaraları',
    bossName: 'Kadim Rün Golemi (Khaz-Modan)',
    mechanicHint: '4 Mana Sütunu aktifken boss %80 dirençlidir!',
    primaryColor: Color(0xFF22D3EE),
    tileEven: Color(0xFF1D182C),
    tileOdd: Color(0xFF161222),
  ),
  DungeonBiome.poisonSwamp: BiomeInfo(
    id: DungeonBiome.poisonSwamp,
    name: 'Zehirli Bataklık Tapınağı',
    bossName: 'Zehir Kraliçesi Seraphina',
    mechanicHint: 'Zehirli sporlar ve tuzak plakalarına dikkat et!',
    primaryColor: Color(0xFF4ADE80),
    tileEven: Color(0xFF12261C),
    tileOdd: Color(0xFF0D1D15),
  ),
  DungeonBiome.voidFortress: BiomeInfo(
    id: DungeonBiome.voidFortress,
    name: 'Hiçlik Kalesi (Mythic)',
    bossName: 'Zaman Yiyen Kronos',
    mechanicHint: 'Gölge Klonları ve yüksek ani hasar gerektirir!',
    primaryColor: Color(0xFFC084FC),
    tileEven: Color(0xFF220E2E),
    tileOdd: Color(0xFF180A21),
  ),
};

const Map<BaseClass, ClassInfo> kBaseClasses = {
  // Common (Temel)
  BaseClass.archer: ClassInfo(
    id: BaseClass.archer,
    name: 'Okçu',
    role: 'Menzil & Tuzak',
    rarity: ClassRarity.common,
    color: Color(0xFF10B981),
    icon: Icons.gps_fixed_rounded,
    passiveName: 'Şahin Gözü',
    passiveDesc: 'Tuzakları tespit eder; işaretli hedefe ilk vuruş %100 kritik.',
    skill1Name: 'Delici Ok',
    skill2Name: 'Sarmaşık Tuzağı',
    ultiName: 'Yıldız Yağmuru',
    archetype: BaseClass.archer,
  ),
  BaseClass.assassin: ClassInfo(
    id: BaseClass.assassin,
    name: 'Suikastçı',
    role: 'Gizlilik & Zehir',
    rarity: ClassRarity.common,
    color: Color(0xFFA855F7),
    icon: Icons.visibility_off_rounded,
    passiveName: 'Gölgelerin Örtüsü',
    passiveDesc: 'Görünmezlikten çıkış saldırıları 2.5x hasar verir.',
    skill1Name: 'Zehirli Hançer',
    skill2Name: 'Gölge Adımı',
    ultiName: 'Ölüm Dansı',
    archetype: BaseClass.assassin,
  ),
  BaseClass.mage: ClassInfo(
    id: BaseClass.mage,
    name: 'Büyücü',
    role: 'Element & AoE',
    rarity: ClassRarity.common,
    color: Color(0xFF38BDF8),
    icon: Icons.auto_fix_high_rounded,
    passiveName: 'Rün Yankısı',
    passiveDesc: 'Her 3. yetenek bedelsizdir ve Element Yükü biriktirir.',
    skill1Name: 'Buz Mızrağı',
    skill2Name: 'Yıldırım Zinciri',
    ultiName: 'Meteor Çağrısı',
    archetype: BaseClass.mage,
  ),
  BaseClass.berserker: ClassInfo(
    id: BaseClass.berserker,
    name: 'Berserker',
    role: 'Öfke & Can Çalma',
    rarity: ClassRarity.common,
    color: Color(0xFFFF2E55),
    icon: Icons.gavel_rounded,
    passiveName: 'Kan Öfkesi',
    passiveDesc: 'Can azaldıkça saldırı hızı ve can çalma artar.',
    skill1Name: 'Deprem Darbesi',
    skill2Name: 'Kanlı Kükreme',
    ultiName: 'Kıyamet Kasırgası',
    archetype: BaseClass.berserker,
  ),
  // Rare
  BaseClass.ranger: ClassInfo(
    id: BaseClass.ranger,
    name: 'Korucu',
    role: 'Nadir Menzil',
    rarity: ClassRarity.rare,
    color: Color(0xFF34D399),
    icon: Icons.forest_rounded,
    passiveName: 'Vahşi İz',
    passiveDesc: 'Hareket hızı %15 artar, oklar hedefleri yavaşlatır.',
    skill1Name: 'Delici Ok',
    skill2Name: 'Sarmaşık Tuzağı',
    ultiName: 'Yıldız Yağmuru',
    archetype: BaseClass.archer,
  ),
  BaseClass.shadowBlade: ClassInfo(
    id: BaseClass.shadowBlade,
    name: 'Gölge Bıçağı',
    role: 'Nadir Suikast',
    rarity: ClassRarity.rare,
    color: Color(0xFFC084FC),
    icon: Icons.nights_stay_rounded,
    passiveName: 'Karanlık Kesik',
    passiveDesc: 'Kritik şansı %10 artar.',
    skill1Name: 'Zehirli Hançer',
    skill2Name: 'Gölge Adımı',
    ultiName: 'Ölüm Dansı',
    archetype: BaseClass.assassin,
  ),
  BaseClass.elementalist: ClassInfo(
    id: BaseClass.elementalist,
    name: 'Elementalist',
    role: 'Nadir Element',
    rarity: ClassRarity.rare,
    color: Color(0xFF22D3EE),
    icon: Icons.ac_unit_rounded,
    passiveName: 'Elemental Akış',
    passiveDesc: 'Element hasarı %20 artar.',
    skill1Name: 'Buz Mızrağı',
    skill2Name: 'Yıldırım Zinciri',
    ultiName: 'Meteor Çağrısı',
    archetype: BaseClass.mage,
  ),
  BaseClass.gladiator: ClassInfo(
    id: BaseClass.gladiator,
    name: 'Gladyatör',
    role: 'Nadir Savaşçı',
    rarity: ClassRarity.rare,
    color: Color(0xFFFB7185),
    icon: Icons.shield_rounded,
    passiveName: 'Arena Ruhu',
    passiveDesc: 'Maksimum can %15 artar.',
    skill1Name: 'Deprem Darbesi',
    skill2Name: 'Kanlı Kükreme',
    ultiName: 'Kıyamet Kasırgası',
    archetype: BaseClass.berserker,
  ),
  // Epic
  BaseClass.bloodMage: ClassInfo(
    id: BaseClass.bloodMage,
    name: 'Kan Büyücüsü',
    role: 'Destansı Büyü',
    rarity: ClassRarity.epic,
    color: Color(0xFFE11D48),
    icon: Icons.water_drop_rounded,
    passiveName: 'Kan Paktı',
    passiveDesc: 'Büyüler verilen hasarın %10\'unu cana çevirir.',
    skill1Name: 'Buz Mızrağı',
    skill2Name: 'Yıldırım Zinciri',
    ultiName: 'Meteor Çağrısı',
    archetype: BaseClass.mage,
  ),
  BaseClass.runeKnight: ClassInfo(
    id: BaseClass.runeKnight,
    name: 'Rün Şövalyesi',
    role: 'Destansı Tank',
    rarity: ClassRarity.epic,
    color: Color(0xFF60A5FA),
    icon: Icons.security_rounded,
    passiveName: 'Rün Kalkanı',
    passiveDesc: 'Her yetenek kalkan üretir.',
    skill1Name: 'Deprem Darbesi',
    skill2Name: 'Kanlı Kükreme',
    ultiName: 'Kıyamet Kasırgası',
    archetype: BaseClass.berserker,
  ),
  BaseClass.poisonAlchemist: ClassInfo(
    id: BaseClass.poisonAlchemist,
    name: 'Zehir Simyacısı',
    role: 'Destansı Zehir',
    rarity: ClassRarity.epic,
    color: Color(0xFF22C55E),
    icon: Icons.science_rounded,
    passiveName: 'Toksik Karışım',
    passiveDesc: 'Zehir hasarı %45 artar.',
    skill1Name: 'Zehirli Hançer',
    skill2Name: 'Gölge Adımı',
    ultiName: 'Ölüm Dansı',
    archetype: BaseClass.assassin,
  ),
  BaseClass.stormHunter: ClassInfo(
    id: BaseClass.stormHunter,
    name: 'Fırtına Avcısı',
    role: 'Destansı Okçu',
    rarity: ClassRarity.epic,
    color: Color(0xFF38BDF8),
    icon: Icons.bolt_rounded,
    passiveName: 'Fırtına Rüzgarı',
    passiveDesc: 'Saldırı hızı %25 artar.',
    skill1Name: 'Delici Ok',
    skill2Name: 'Sarmaşık Tuzağı',
    ultiName: 'Yıldız Yağmuru',
    archetype: BaseClass.archer,
  ),
  // Mythic (Gizli)
  BaseClass.chronomancer: ClassInfo(
    id: BaseClass.chronomancer,
    name: 'Zaman Bükücü',
    role: 'Mythic Kronomansi',
    rarity: ClassRarity.mythic,
    color: Color(0xFF67E8F9),
    icon: Icons.hourglass_bottom_rounded,
    passiveName: 'Zaman Akışı',
    passiveDesc: 'Yetenek bekleme süreleri %20 azalır.',
    skill1Name: 'Buz Mızrağı',
    skill2Name: 'Yıldırım Zinciri',
    ultiName: 'Zaman Kilidi',
    archetype: BaseClass.mage,
  ),
  BaseClass.dragonRider: ClassInfo(
    id: BaseClass.dragonRider,
    name: 'Ejderha Süvarisi',
    role: 'Mythic Ejderha',
    rarity: ClassRarity.mythic,
    color: Color(0xFFF97316),
    icon: Icons.local_fire_department_rounded,
    passiveName: 'Ejder Pulu',
    passiveDesc: 'Ateş hasarına bağışıklık ve +30% hasar.',
    skill1Name: 'Deprem Darbesi',
    skill2Name: 'Kanlı Kükreme',
    ultiName: 'Ejderha Dönüşümü',
    archetype: BaseClass.berserker,
  ),
  BaseClass.voidReaper: ClassInfo(
    id: BaseClass.voidReaper,
    name: 'Hiçlik Azraili',
    role: 'Mythic İnfaz',
    rarity: ClassRarity.mythic,
    color: Color(0xFFD946EF),
    icon: Icons.auto_awesome_rounded,
    passiveName: 'Ruh Toplayıcı',
    passiveDesc: 'Her öldürme hasarı kalıcı olarak artırır.',
    skill1Name: 'Zehirli Hançer',
    skill2Name: 'Gölge Adımı',
    ultiName: 'Ruh Hasadı',
    archetype: BaseClass.assassin,
  ),
};

Color rarityColor(ClassRarity r) => switch (r) {
      ClassRarity.common => const Color(0xFF94A3B8),
      ClassRarity.rare => const Color(0xFF38BDF8),
      ClassRarity.epic => const Color(0xFFA855F7),
      ClassRarity.mythic => const Color(0xFFF59E0B),
    };

String rarityLabel(ClassRarity r) => switch (r) {
      ClassRarity.common => 'Sıradan',
      ClassRarity.rare => 'Nadir',
      ClassRarity.epic => 'Destansı',
      ClassRarity.mythic => 'Mythic',
    };

HybridInfo? resolveHybrid(BaseClass primary, BaseClass? sub) {
  if (sub == null || sub == primary) return null;
  final pArch = kBaseClasses[primary]!.archetype;
  final sArch = kBaseClasses[sub]!.archetype;
  if (pArch == sArch) return null;

  final pair = {pArch, sArch};
  if (pair.containsAll({BaseClass.archer, BaseClass.assassin})) {
    return const HybridInfo(
      title: 'Gölge Avcısı',
      weaponName: 'Fısıltı Tatar Yayı',
      synergyName: 'Zehirli Pusula',
      synergyDesc: 'Delici Ok zehir uygular; gizlilikten çıkış kritik vurur.',
      color: Color(0xFF34D399),
    );
  }
  if (pair.containsAll({BaseClass.archer, BaseClass.mage})) {
    return const HybridInfo(
      title: 'Rün Nişancısı',
      weaponName: 'Astral Mana Yayı',
      synergyName: 'Elemental Oklar',
      synergyDesc: 'Yıldız Yağmuru aynı anda Buz ve Yıldırım şoku yağdırır.',
      color: Color(0xFF22D3EE),
    );
  }
  if (pair.containsAll({BaseClass.archer, BaseClass.berserker})) {
    return const HybridInfo(
      title: 'Kuşatma Yıkıcısı',
      weaponName: 'Ejderkıran Büyük Yay',
      synergyName: 'Ağır Yay',
      synergyDesc: 'Kan Öfkesi aktifken oklar zırhı %40 deler.',
      color: Color(0xFFF97316),
    );
  }
  if (pair.containsAll({BaseClass.assassin, BaseClass.mage})) {
    return const HybridInfo(
      title: 'Hiçlik Büyücüsü',
      weaponName: 'Rünlü İkiz Hançerler',
      synergyName: 'Büyü Sıçraması',
      synergyDesc: 'Gölge Adımı sonrası ardında Meteor patlaması bırakır.',
      color: Color(0xFFC084FC),
    );
  }
  if (pair.containsAll({BaseClass.assassin, BaseClass.berserker})) {
    return const HybridInfo(
      title: 'Kan Biçici',
      weaponName: 'Zincirli Kan Orakları',
      synergyName: 'Vampirik Kesik',
      synergyDesc: 'Ölüm Dansı vuruşları hasarın %15\'ini cana çevirir.',
      color: Color(0xFFFB7185),
    );
  }
  if (pair.containsAll({BaseClass.mage, BaseClass.berserker})) {
    return const HybridInfo(
      title: 'Kaos Şövalyesi',
      weaponName: 'Kıyamet Rün Baltası',
      synergyName: 'Alevli Kasırga',
      synergyDesc: 'Kıyamet Kasırgası dönerken etrafa Yıldırım Zinciri saçar.',
      color: Color(0xFFF43F5E),
    );
  }
  return null;
}

String elementRuneName(ElementRune r) => switch (r) {
      ElementRune.none => 'Yok',
      ElementRune.fire => 'Yakut (Ateş)',
      ElementRune.ice => 'Safir (Buz)',
      ElementRune.poison => 'Zümrüt (Zehir)',
      ElementRune.shadow => 'Ametist (Gölge)',
    };

Color elementRuneColor(ElementRune r) => switch (r) {
      ElementRune.none => Colors.white38,
      ElementRune.fire => const Color(0xFFFF4D4D),
      ElementRune.ice => const Color(0xFF38BDF8),
      ElementRune.poison => const Color(0xFF4ADE80),
      ElementRune.shadow => const Color(0xFFA855F7),
    };

String armorResonanceName(ArmorResonance a) => switch (a) {
      ArmorResonance.none => 'Standart Zırh',
      ArmorResonance.battleMage => '2 Ağır + 1 Cübbe (Savaş Büyücüsü)',
      ArmorResonance.mistWeave => '2 Hafif + 1 Cübbe (Sis Dokuması)',
      ArmorResonance.vampiric => '2 Ağır + 1 Hafif (Vampirik Zırh)',
    };
