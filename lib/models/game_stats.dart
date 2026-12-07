import 'dart:math';
import 'package:flutter/foundation.dart';
import 'rpg_models.dart';

enum GamePhase { hub, playing, paused, victory, defeat }

class SkillCooldown {
  double remaining = 0;
  final double duration;

  SkillCooldown(this.duration);

  bool get isReady => remaining <= 0;
  double get progress =>
      duration <= 0 ? 0 : (remaining / duration).clamp(0.0, 1.0);

  void trigger() => remaining = duration;

  void tick(double dt) {
    if (remaining > 0) {
      remaining = (remaining - dt).clamp(0.0, duration);
    }
  }

  void reset() => remaining = 0;
}

class GameStats extends ChangeNotifier {
  GamePhase phase = GamePhase.hub;

  // Avatar Customization
  final AvatarConfig avatar = AvatarConfig();

  // Classes & Dual-Class Fusion
  BaseClass primaryClass = BaseClass.berserker;
  BaseClass? subClass;
  final Set<BaseClass> unlockedClasses = {BaseClass.berserker};
  // Newly pulled, unequipped (non-soulbound) class souls for Gölge Pazarı
  final Map<BaseClass, int> tradeableSouls = {};
  final Map<BaseClass, int> classLevels = {
    for (final c in BaseClass.values) c: 1,
  };

  // Gacha Pity
  int epicPity = 0; // Guarantee at 50
  int mythicPity = 0; // Guarantee at 120

  // Economy & Materials
  int gold = 300;
  int diamonds = 1200; // Enough for a 10x Gacha test right away!
  int ironOre = 15;
  int classCrystals = 10;
  int lockStones = 2;

  // Gear & Forge
  int weaponPlus = 1; // +1 .. +15
  int armorLevel = 1;
  int infusedSouls = 0;
  ElementRune equippedRune = ElementRune.none;
  final Set<ElementRune> unlockedRunes = {ElementRune.none, ElementRune.fire};
  ArmorResonance armorResonance = ArmorResonance.none;
  double reforgeCritBonus = 0.04;

  // Town / Hub State
  int? activeHubModal; // null = walking in town; 0=Avatar, 1=Kader Sunağı, 2=Füzyon Örsü, 3=Gölge Pazarı, 4=Zindan Kapısı
  String? activeTownPrompt;

  // Dungeon Run State
  DungeonBiome selectedBiome = DungeonBiome.crystalCave;
  int stage = 1;
  int floor = 1; // 1..4 (Kat 1..3 + Kat 4 Boss)
  int kills = 0;
  double hp = 260;
  double maxHp = 260;
  double shield = 0;
  String? activeInteractPrompt;

  // Boss HUD
  String? activeBossName;
  int bossPhase = 1;
  double bossHp = 0;
  double bossMaxHp = 1;
  bool bossShielded = false;

  // Cooldowns
  final SkillCooldown dashCd = SkillCooldown(1.4);
  final SkillCooldown skill1Cd = SkillCooldown(4.0);
  final SkillCooldown skill2Cd = SkillCooldown(6.5);
  final SkillCooldown skill3Cd = SkillCooldown(11.0);

  final Random _rng = Random();

  HybridInfo? get hybrid => resolveHybrid(primaryClass, subClass);
  ClassInfo get primaryInfo => kBaseClasses[primaryClass]!;
  ClassInfo? get subInfo => subClass == null ? null : kBaseClasses[subClass]!;
  BiomeInfo get biomeInfo => kBiomes[selectedBiome]!;

  bool hasClassAbility(BaseClass cls) =>
      primaryInfo.archetype == cls ||
      subInfo?.archetype == cls ||
      primaryClass == cls ||
      subClass == cls;

  int get primaryLevel => classLevels[primaryClass] ?? 1;

  double get attackDamage {
    final rarityMult = switch (primaryInfo.rarity) {
      ClassRarity.common => 1.0,
      ClassRarity.rare => 1.12,
      ClassRarity.epic => 1.25,
      ClassRarity.mythic => 1.45,
    };
    final base = 26.0 + (weaponPlus - 1) * 7.5 + (primaryLevel - 1) * 6.0;
    final hybridBonus = hybrid != null ? 1.25 : 1.0;
    final reaperBonus = primaryClass == BaseClass.voidReaper ? (1.0 + kills * 0.01) : 1.0;
    return base * rarityMult * hybridBonus * reaperBonus;
  }

  double get computedMaxHp {
    final base = 240.0 + (armorLevel - 1) * 45.0;
    return primaryInfo.archetype == BaseClass.berserker ? base * 1.15 : base;
  }

  double get skillMultiplier =>
      1.0 + infusedSouls * 0.12 + (primaryLevel - 1) * 0.15;

  double get critChance =>
      (0.14 + reforgeCritBonus + (primaryInfo.archetype == BaseClass.archer ? 0.12 : 0))
          .clamp(0.10, 0.65);

  int get weaponUpgradeGoldCost => 50 + weaponPlus * 35;
  int get weaponUpgradeOreCost => 2 + (weaponPlus ~/ 3);
  int get armorUpgradeCost => 60 + (armorLevel - 1) * 45;

  void setPhase(GamePhase next) {
    phase = next;
    notifyListeners();
  }

  void openHubModal(int? tab) {
    activeHubModal = tab;
    notifyListeners();
  }

  void setTownPrompt(String? prompt) {
    if (activeTownPrompt != prompt) {
      activeTownPrompt = prompt;
      notifyListeners();
    }
  }

  void updateAvatar({
    int? bodyType,
    int? hairStyle,
    dynamic hairColor,
    dynamic eyeColor,
    bool? runePaint,
  }) {
    if (bodyType != null) avatar.bodyType = bodyType;
    if (hairStyle != null) avatar.hairStyle = hairStyle;
    if (hairColor != null) avatar.hairColor = hairColor;
    if (eyeColor != null) avatar.eyeColor = eyeColor;
    if (runePaint != null) avatar.runePaint = runePaint;
    notifyListeners();
  }

  void selectBiome(DungeonBiome biome) {
    selectedBiome = biome;
    notifyListeners();
  }

  void selectPrimaryClass(BaseClass cls) {
    if (!unlockedClasses.contains(cls)) return;
    primaryClass = cls;
    if (subClass == cls) subClass = null;
    notifyListeners();
  }

  void selectSubClass(BaseClass? cls) {
    if (cls != null && (!unlockedClasses.contains(cls) || cls == primaryClass)) {
      return;
    }
    subClass = cls;
    notifyListeners();
  }

  /// Bind a tradeable soul to account (Soulbound) to unlock it!
  void bindTradeableSoul(BaseClass cls) {
    final count = tradeableSouls[cls] ?? 0;
    if (count <= 0) return;
    if (count == 1) {
      tradeableSouls.remove(cls);
    } else {
      tradeableSouls[cls] = count - 1;
    }
    if (!unlockedClasses.contains(cls)) {
      unlockedClasses.add(cls);
    } else {
      classCrystals += 10;
    }
    notifyListeners();
  }

  /// Sell non-soulbound soul on Gölge Pazarı (10% tax sink!)
  int sellSoulOnMarket(BaseClass cls) {
    final count = tradeableSouls[cls] ?? 0;
    if (count <= 0) return 0;
    if (count == 1) {
      tradeableSouls.remove(cls);
    } else {
      tradeableSouls[cls] = count - 1;
    }
    final gross = switch (kBaseClasses[cls]!.rarity) {
      ClassRarity.common => 40,
      ClassRarity.rare => 120,
      ClassRarity.epic => 350,
      ClassRarity.mythic => 1000,
    };
    final net = (gross * 0.9).round(); // %10 Pazar Komisyonu
    diamonds += net;
    notifyListeners();
    return net;
  }

  BaseClass _rollSingle({bool forceRarePlus = false}) {
    epicPity++;
    mythicPity++;

    ClassRarity rarity;
    if (mythicPity >= 120) {
      rarity = ClassRarity.mythic;
      mythicPity = 0;
      epicPity = 0;
    } else if (epicPity >= 50) {
      rarity = ClassRarity.epic;
      epicPity = 0;
    } else {
      final roll = _rng.nextDouble();
      if (roll < 0.03) {
        rarity = ClassRarity.mythic;
        mythicPity = 0;
        epicPity = 0;
      } else if (roll < 0.15) {
        rarity = ClassRarity.epic;
        epicPity = 0;
      } else if (roll < 0.45 || forceRarePlus) {
        rarity = ClassRarity.rare;
      } else {
        rarity = ClassRarity.common;
      }
    }

    final candidates =
        BaseClass.values.where((c) => kBaseClasses[c]!.rarity == rarity).toList();
    final picked = candidates[_rng.nextInt(candidates.length)];

    if (unlockedClasses.contains(picked)) {
      // Duplicate -> Class Crystals + tradeable soul!
      final crystals = switch (rarity) {
        ClassRarity.common => 10,
        ClassRarity.rare => 25,
        ClassRarity.epic => 50,
        ClassRarity.mythic => 100,
      };
      classCrystals += crystals;
      tradeableSouls[picked] = (tradeableSouls[picked] ?? 0) + 1;
    } else {
      // Newly pulled soul starts tradeable (or can be bound immediately)
      unlockedClasses.add(picked);
      if (subClass == null && picked != primaryClass) {
        subClass = picked;
      }
    }
    return picked;
  }

  /// 1x Summon (100 Elmas)
  String summonOne() {
    if (diamonds < 100) return 'Yetersiz Elmas (100 gerekli)!';
    diamonds -= 100;
    final picked = _rollSingle();
    final info = kBaseClasses[picked]!;
    notifyListeners();
    return '${rarityLabel(info.rarity).toUpperCase()}: ${info.name}!';
  }

  /// 10x Summon (900 Elmas — en az 1 Nadir+ garanti)
  String summonTen() {
    if (diamonds < 900) return 'Yetersiz Elmas (900 gerekli)!';
    diamonds -= 900;
    final results = <ClassInfo>[];
    for (int i = 0; i < 10; i++) {
      final c = _rollSingle(forceRarePlus: i == 9);
      results.add(kBaseClasses[c]!);
    }
    results.sort((a, b) => b.rarity.index.compareTo(a.rarity.index));
    final best = results.first;
    notifyListeners();
    return '10\'lu Çekiliş En İyi: [${rarityLabel(best.rarity)}] ${best.name}!';
  }

  bool ascendPrimaryClass() {
    if (classCrystals < 10) return false;
    classCrystals -= 10;
    classLevels[primaryClass] = (classLevels[primaryClass] ?? 1) + 1;
    notifyListeners();
    return true;
  }

  bool upgradeWeaponPlus() {
    if (weaponPlus >= 15) return false;
    if (gold < weaponUpgradeGoldCost || ironOre < weaponUpgradeOreCost) {
      return false;
    }
    gold -= weaponUpgradeGoldCost;
    ironOre -= weaponUpgradeOreCost;
    weaponPlus++;
    notifyListeners();
    return true;
  }

  bool upgradeArmor() {
    if (gold < armorUpgradeCost) return false;
    gold -= armorUpgradeCost;
    armorLevel++;
    maxHp = computedMaxHp;
    hp = maxHp;
    notifyListeners();
    return true;
  }

  bool infuseSoul() {
    if (classCrystals < 10) return false;
    classCrystals -= 10;
    infusedSouls++;
    notifyListeners();
    return true;
  }

  void equipRune(ElementRune rune) {
    if (!unlockedRunes.contains(rune)) return;
    equippedRune = rune;
    notifyListeners();
  }

  void setArmorResonance(ArmorResonance res) {
    armorResonance = res;
    notifyListeners();
  }

  bool reforgeWeapon() {
    if (gold < 80) return false;
    gold -= 80;
    reforgeCritBonus = 0.04 + _rng.nextInt(12) * 0.015;
    notifyListeners();
    return true;
  }

  void resetForDungeonRun() {
    maxHp = computedMaxHp;
    hp = maxHp;
    shield = 0;
    floor = 1;
    activeBossName = null;
    bossHp = 0;
    bossMaxHp = 1;
    bossPhase = 1;
    bossShielded = false;
    activeInteractPrompt = null;
    dashCd.reset();
    skill1Cd.reset();
    skill2Cd.reset();
    skill3Cd.reset();
    phase = GamePhase.playing;
    notifyListeners();
  }

  void updateHp(double newHp) {
    hp = newHp.clamp(0.0, maxHp);
    notifyListeners();
  }

  void heal(double amount) {
    hp = (hp + amount).clamp(0.0, maxHp);
    notifyListeners();
  }

  void addShield(double amount) {
    shield = (shield + amount).clamp(0.0, maxHp * 0.6);
    notifyListeners();
  }

  void addRewards({
    int addGold = 0,
    int addDiamonds = 0,
    int addOre = 0,
    int addKills = 0,
    ElementRune? unlockRune,
  }) {
    gold += addGold;
    diamonds += addDiamonds;
    ironOre += addOre;
    kills += addKills;
    if (unlockRune != null) {
      unlockedRunes.add(unlockRune);
    }
    notifyListeners();
  }

  void setBoss(
    String? name,
    double currentHp,
    double maxBossHp, {
    int phase = 1,
    bool shielded = false,
  }) {
    activeBossName = name;
    bossHp = currentHp.clamp(0.0, maxBossHp);
    bossMaxHp = maxBossHp <= 0 ? 1 : maxBossHp;
    bossPhase = phase;
    bossShielded = shielded;
    notifyListeners();
  }

  void setInteractPrompt(String? prompt) {
    if (activeInteractPrompt != prompt) {
      activeInteractPrompt = prompt;
      notifyListeners();
    }
  }

  void tickCooldowns(double dt) {
    final cdMult = primaryClass == BaseClass.chronomancer ? 1.25 : 1.0;
    final step = dt * cdMult;
    final before = dashCd.remaining +
        skill1Cd.remaining +
        skill2Cd.remaining +
        skill3Cd.remaining;
    dashCd.tick(step);
    skill1Cd.tick(step);
    skill2Cd.tick(step);
    skill3Cd.tick(step);
    final after = dashCd.remaining +
        skill1Cd.remaining +
        skill2Cd.remaining +
        skill3Cd.remaining;
    if (before != after) {
      notifyListeners();
    }
  }

  void advanceStage() {
    stage++;
    phase = GamePhase.hub;
    notifyListeners();
  }
}
