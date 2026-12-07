import 'dart:math';
import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../models/game_stats.dart';
import '../../models/rpg_models.dart';
import '../components/effects.dart';
import 'iso_dungeon_map.dart';
import 'iso_enemy.dart';
import 'iso_hero.dart';
import 'iso_math.dart';
import 'iso_town_map.dart';

class IsoDungeonGame extends FlameGame with KeyboardEvents {
  final GameStats stats;
  final int cols = 18;
  final int rows = 14;

  late IsoHero hero;
  final List<IsoInteractable> interactables = [];
  IsoEnemy? boss;
  final Random _rng = Random();

  double _shakeIntensity = 0;
  double _shakeTimer = 0;

  IsoDungeonGame({required this.stats})
      : super(
          camera: CameraComponent.withFixedResolution(
            width: 1280,
            height: 720,
          ),
        );

  bool get hasActiveManaPillars => interactables.any(
        (i) => i.kind == InteractableKind.manaPillar && !i.resolved,
      );

  IsoDungeonFloor? _floor;
  IsoTownFloor? _townFloor;
  final List<IsoTownLandmark> townLandmarks = [];
  final Map<BaseClass, Sprite> heroSprites = {};
  Sprite? glbHeroSprite;
  Sprite? bossGolemSprite;
  Sprite? impSprite;
  Sprite? knightSprite;
  Sprite? pillarSprite;
  Sprite? chestSprite;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    await images.loadAll([
      'hero_glb.png',
      'hero_berserker.png',
      'hero_archer.png',
      'hero_assassin.png',
      'hero_mage.png',
      'boss_golem.png',
      'enemy_imp.png',
      'enemy_knight.png',
      'obj_pillar.png',
      'obj_chest.png',
    ]);
    glbHeroSprite = Sprite(images.fromCache('hero_glb.png'));
    heroSprites[BaseClass.berserker] = Sprite(images.fromCache('hero_berserker.png'));
    heroSprites[BaseClass.archer] = Sprite(images.fromCache('hero_archer.png'));
    heroSprites[BaseClass.assassin] = Sprite(images.fromCache('hero_assassin.png'));
    heroSprites[BaseClass.mage] = Sprite(images.fromCache('hero_mage.png'));
    bossGolemSprite = Sprite(images.fromCache('boss_golem.png'));
    impSprite = Sprite(images.fromCache('enemy_imp.png'));
    knightSprite = Sprite(images.fromCache('enemy_knight.png'));
    pillarSprite = Sprite(images.fromCache('obj_pillar.png'));
    chestSprite = Sprite(images.fromCache('obj_chest.png'));

    hero = IsoHero();
    world.add(hero);
    _enterTown();
  }

  void _enterTown() {
    _clearEntities();
    _floor?.removeFromParent();
    _floor = null;
    _townFloor?.removeFromParent();
    _townFloor = IsoTownFloor(cols: 14, rows: 14);
    world.add(_townFloor!);

    final landmarks = [
      IsoTownLandmark(kind: TownLandmarkKind.altar, gridPos: Vector2(7.0, 7.0)),
      IsoTownLandmark(kind: TownLandmarkKind.forge, gridPos: Vector2(10.5, 9.5)),
      IsoTownLandmark(kind: TownLandmarkKind.market, gridPos: Vector2(3.5, 8.0)),
      IsoTownLandmark(kind: TownLandmarkKind.portal, gridPos: Vector2(7.0, 2.2)),
    ];
    for (final l in landmarks) {
      townLandmarks.add(l);
      world.add(l);
    }

    hero.gridPos.setValues(7.0, 9.5);
    hero.position = IsoMath.gridToScreen(hero.gridPos);
    camera.viewfinder.position = IsoMath.gridToScreen(hero.gridPos);
    stats.setPhase(GamePhase.hub);
    paused = false;
  }

  void enterDungeon() {
    _clearEntities();
    _townFloor?.removeFromParent();
    _townFloor = null;
    for (final l in townLandmarks) {
      l.removeFromParent();
    }
    townLandmarks.clear();
    stats.openHubModal(null);

    _floor?.removeFromParent();
    _floor = IsoDungeonFloor(cols: cols, rows: rows, biome: stats.biomeInfo);
    world.add(_floor!);
    stats.resetForDungeonRun();
    hero.resetToStart();
    _populateDungeon();
    camera.viewfinder.position = IsoMath.gridToScreen(hero.gridPos);
    paused = false;
  }

  void _clearEntities() {
    for (final e in world.children.whereType<IsoEnemy>().toList()) {
      e.removeFromParent();
    }
    for (final p in world.children.whereType<IsoProjectile>().toList()) {
      p.removeFromParent();
    }
    for (final i in interactables) {
      i.removeFromParent();
    }
    interactables.clear();
    boss = null;
  }

  void _populateDungeon() {
    // 1. Class-specific modular dungeon rooms
    final classNodes = [
      IsoInteractable(kind: InteractableKind.crackedWall, gridPos: Vector2(5.5, 2.5)),
      IsoInteractable(kind: InteractableKind.runeBridge, gridPos: Vector2(8.5, 2.5)),
      IsoInteractable(kind: InteractableKind.trapMechanism, gridPos: Vector2(5.5, 11.5)),
      IsoInteractable(kind: InteractableKind.lockedVault, gridPos: Vector2(8.5, 11.5)),
    ];
    for (final n in classNodes) {
      interactables.add(n);
      world.add(n);
    }

    // 2. Boss Arena 4 Mana Pillars (Faz 1 mechanic)
    final pillarCoords = [
      Vector2(12.0, 5.0),
      Vector2(16.0, 5.0),
      Vector2(12.0, 10.0),
      Vector2(16.0, 10.0),
    ];
    for (final c in pillarCoords) {
      final p = IsoInteractable(kind: InteractableKind.manaPillar, gridPos: c);
      interactables.add(p);
      world.add(p);
    }

    // 3. Corridor Mobs
    final mobSpawns = [
      (IsoMobType.imp, Vector2(6.0, 7.0)),
      (IsoMobType.imp, Vector2(6.5, 9.0)),
      (IsoMobType.knight, Vector2(9.0, 6.5)),
      (IsoMobType.knight, Vector2(9.5, 9.5)),
      (IsoMobType.imp, Vector2(7.0, 3.5)),
    ];
    for (final m in mobSpawns) {
      world.add(
        IsoEnemy(type: m.$1, startGrid: m.$2, stage: stats.stage),
      );
    }

    // 4. Kadim Rün Golemi (Khaz-Modan) Boss
    boss = IsoEnemy(
      type: IsoMobType.bossGolem,
      startGrid: Vector2(14.5, 7.5),
      stage: stats.stage,
    );
    world.add(boss!);
  }

  void hitInteractable(IsoInteractable obj, double dmg) {
    if (obj.resolved) return;
    obj.hp -= dmg;
    if (obj.hp <= 0) {
      resolveInteractable(obj);
    }
  }

  void resolveInteractable(IsoInteractable obj) {
    if (obj.resolved) return;
    obj.resolved = true;
    obj.removeFromParent();

    world.add(
      ShockwaveRing(
        position: obj.position.clone(),
        color: obj.color,
        maxRadius: 95,
      ),
    );

    if (obj.kind == InteractableKind.manaPillar) {
      if (!hasActiveManaPillars && boss != null && !boss!.isDead) {
        boss!.stun(3.5);
        stats.setBoss(
          'Kadim Rün Golemi • KALKAN KIRILDI!',
          boss!.hp,
          boss!.maxHp,
          phase: boss!.bossPhase,
          shielded: false,
        );
        world.add(
          FloatingDamageText(
            position: boss!.position + Vector2(0, -90),
            text: 'SERSEMLEDİ!',
            isCrit: true,
          ),
        );
      }
      return;
    }

    // Class-specific secret room rewards!
    final runeReward = obj.kind == InteractableKind.runeBridge
        ? ElementRune.values[1 + _rng.nextInt(4)]
        : null;
    stats.addRewards(
      addGold: 75,
      addDiamonds: 15,
      addOre: 4,
      unlockRune: runeReward,
    );
    world.add(
      FloatingDamageText(
        position: obj.position + Vector2(0, -45),
        text: '+75G +15 Elmas!',
        color: Colors.amber,
      ),
    );
  }

  void onBossDefeated() {
    stats.addRewards(addDiamonds: 40, addOre: 6);
    paused = true;
    stats.setPhase(GamePhase.victory);
  }

  void onHeroDefeated() {
    paused = true;
    stats.setPhase(GamePhase.defeat);
  }

  void pauseGame() {
    paused = true;
    stats.setPhase(GamePhase.paused);
  }

  void resumeGame() {
    paused = false;
    stats.setPhase(GamePhase.playing);
  }

  void returnToHub({bool advance = false}) {
    if (advance) {
      stats.advanceStage();
    }
    _enterTown();
  }

  void triggerShake(double intensity, double duration) {
    _shakeIntensity = max(_shakeIntensity, intensity);
    _shakeTimer = max(_shakeTimer, duration);
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (stats.phase == GamePhase.hub) {
      String? townPrompt;
      for (final l in townLandmarks) {
        if (l.gridPos.distanceTo(hero.gridPos) <= 2.2) {
          townPrompt = l.title;
          break;
        }
      }
      stats.setTownPrompt(townPrompt);
      final target = IsoMath.gridToScreen(hero.gridPos);
      final current = camera.viewfinder.position;
      camera.viewfinder.position = Vector2(
        current.x + (target.x - current.x) * (1 - exp(-8 * dt)),
        current.y + (target.y - current.y) * (1 - exp(-8 * dt)),
      );
      return;
    }
    if (stats.phase != GamePhase.playing) return;
    stats.tickCooldowns(dt);

    final target = IsoMath.gridToScreen(hero.gridPos);
    final current = camera.viewfinder.position;
    double cx = current.x + (target.x - current.x) * (1 - exp(-8 * dt));
    double cy = current.y + (target.y - current.y) * (1 - exp(-8 * dt));

    if (_shakeTimer > 0) {
      _shakeTimer -= dt;
      cx += (_rng.nextDouble() * 2 - 1) * _shakeIntensity;
      cy += (_rng.nextDouble() * 2 - 1) * _shakeIntensity;
      if (_shakeTimer <= 0) _shakeIntensity = 0;
    }
    camera.viewfinder.position = Vector2(cx, cy);
  }

  @override
  KeyEventResult onKeyEvent(
    KeyEvent event,
    Set<LogicalKeyboardKey> keysPressed,
  ) {
    if (stats.phase != GamePhase.playing && stats.phase != GamePhase.hub) {
      return KeyEventResult.ignored;
    }

    final left = keysPressed.contains(LogicalKeyboardKey.keyA) ||
        keysPressed.contains(LogicalKeyboardKey.arrowLeft);
    final right = keysPressed.contains(LogicalKeyboardKey.keyD) ||
        keysPressed.contains(LogicalKeyboardKey.arrowRight);
    final up = keysPressed.contains(LogicalKeyboardKey.keyW) ||
        keysPressed.contains(LogicalKeyboardKey.arrowUp);
    final down = keysPressed.contains(LogicalKeyboardKey.keyS) ||
        keysPressed.contains(LogicalKeyboardKey.arrowDown);

    hero.moveDir.setValues(
      (right ? 1.0 : 0.0) - (left ? 1.0 : 0.0),
      (down ? 1.0 : 0.0) - (up ? 1.0 : 0.0),
    );

    if (event is KeyDownEvent) {
      if (stats.phase == GamePhase.hub) {
        if (event.logicalKey == LogicalKeyboardKey.keyE) {
          for (final l in townLandmarks) {
            if (l.gridPos.distanceTo(hero.gridPos) <= 2.2) {
              final tab = switch (l.kind) {
                TownLandmarkKind.altar => 1,
                TownLandmarkKind.forge => 2,
                TownLandmarkKind.market => 3,
                TownLandmarkKind.portal => 4,
              };
              stats.openHubModal(tab);
              break;
            }
          }
        }
        return KeyEventResult.handled;
      }
      if (event.logicalKey == LogicalKeyboardKey.keyJ ||
          event.logicalKey == LogicalKeyboardKey.space) {
        hero.triggerAttack();
      } else if (event.logicalKey == LogicalKeyboardKey.keyK) {
        hero.triggerDash();
      } else if (event.logicalKey == LogicalKeyboardKey.keyE) {
        hero.triggerInteract();
      } else if (event.logicalKey == LogicalKeyboardKey.digit1) {
        hero.triggerSkill1();
      } else if (event.logicalKey == LogicalKeyboardKey.digit2) {
        hero.triggerSkill2();
      } else if (event.logicalKey == LogicalKeyboardKey.digit3) {
        hero.triggerSkill3();
      }
    }
    return KeyEventResult.handled;
  }
}
