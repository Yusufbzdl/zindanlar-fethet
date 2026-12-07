import 'dart:math';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../../models/rpg_models.dart';
import '../components/effects.dart';
import 'iso_dungeon_game.dart';
import 'iso_dungeon_map.dart';
import 'iso_enemy.dart';
import 'iso_math.dart';

class IsoHero extends PositionComponent
    with HasGameReference<IsoDungeonGame> {
  final Vector2 gridPos = Vector2(2.5, 8.0);
  Vector2 moveDir = Vector2.zero(); // 360° joystick/keyboard
  Vector2 facingGrid = Vector2(1, 0);

  double _dashTimer = 0;
  double _invulnTimer = 0;
  double _attackCd = 0;
  double _whirlwindTimer = 0;
  double _stealthTimer = 0;
  double _anim = 0;
  final Random _rng = Random();

  IsoHero() : super(priority: 500);

  void resetToStart() {
    gridPos.setValues(2.5, 8.0);
    moveDir.setZero();
    facingGrid.setValues(1, 0);
    _dashTimer = 0;
    _invulnTimer = 0;
    _whirlwindTimer = 0;
    _stealthTimer = 0;
    position = IsoMath.gridToScreen(gridPos);
    priority = IsoMath.depthPriority(gridPos, bias: 30);
  }

  Vector2 _aimDirection() {
    IsoEnemy? nearest;
    double best = 7.0;
    for (final e in game.world.children.whereType<IsoEnemy>()) {
      if (e.isDead) continue;
      final d = e.gridPos.distanceTo(gridPos);
      if (d < best) {
        best = d;
        nearest = e;
      }
    }
    if (nearest != null) {
      final dir = nearest.gridPos - gridPos;
      if (dir.length2 > 0.001) return dir.normalized();
    }
    return facingGrid.length2 > 0.001 ? facingGrid.normalized() : Vector2(1, 0);
  }

  Color get _weaponColor {
    if (game.stats.equippedRune != ElementRune.none) {
      return elementRuneColor(game.stats.equippedRune);
    }
    return game.stats.hybrid?.color ?? game.stats.primaryInfo.color;
  }

  void triggerAttack() {
    if (_attackCd > 0) return;
    final arch = game.stats.primaryInfo.archetype;
    _attackCd = arch == BaseClass.assassin ? 0.22 : 0.28;

    final dir = _aimDirection();
    final isStealthed = _stealthTimer > 0;
    if (isStealthed) _stealthTimer = 0;

    final mult = isStealthed ? 2.5 : 1.0;

    if (arch == BaseClass.archer || arch == BaseClass.mage) {
      // Ranged projectile
      game.world.add(
        IsoProjectile(
          gridPos: gridPos.clone(),
          gridVel: dir * 7.8,
          damage: _calcDamage(mult),
          color: _weaponColor,
          fromPlayer: true,
          element: game.stats.equippedRune,
        ),
      );
      return;
    }

    // Melee AoE cone / arc
    game.world.add(
      SlashArcEffect(
        position: position + Vector2(0, -24),
        facing: (dir.x - dir.y) >= 0 ? 1 : -1,
        radius: 68,
        color: _weaponColor,
      ),
    );
    _hitNearbyEnemies(range: 2.1, mult: mult);
    _hitNearbyPillars(range: 2.1, dmg: _calcDamage(mult));
  }

  void triggerDash() {
    if (!game.stats.dashCd.isReady) return;
    game.stats.dashCd.trigger();
    _dashTimer = 0.20;
    _invulnTimer = 0.30;

    if (game.stats.armorResonance == ArmorResonance.mistWeave) {
      _stealthTimer = 1.5;
    }
    game.world.add(
      ShockwaveRing(
        position: position.clone(),
        color: _weaponColor,
        maxRadius: 56,
        duration: 0.22,
      ),
    );
  }

  void triggerSkill1() {
    if (!game.stats.skill1Cd.isReady) return;
    game.stats.skill1Cd.trigger();
    final dir = _aimDirection();
    final skillMult = 1.9 * game.stats.skillMultiplier;

    switch (game.stats.primaryInfo.archetype) {
      case BaseClass.archer: // Delici Ok
        for (int i = 0; i < 3; i++) {
          game.world.add(
            IsoProjectile(
              gridPos: gridPos.clone(),
              gridVel: dir * (8.5 + i * 0.8),
              damage: _calcDamage(skillMult),
              color: const Color(0xFF10B981),
              fromPlayer: true,
              element: game.stats.hasClassAbility(BaseClass.assassin)
                  ? ElementRune.poison
                  : game.stats.equippedRune,
            ),
          );
        }
        break;
      case BaseClass.assassin: // Zehirli Hançer
        game.world.add(
          IsoProjectile(
            gridPos: gridPos.clone(),
            gridVel: dir * 9.0,
            damage: _calcDamage(skillMult),
            color: const Color(0xFFA855F7),
            fromPlayer: true,
            element: ElementRune.poison,
          ),
        );
        break;
      case BaseClass.mage: // Buz Mızrağı
        game.world.add(
          IsoProjectile(
            gridPos: gridPos.clone(),
            gridVel: dir * 7.5,
            damage: _calcDamage(skillMult),
            color: const Color(0xFF38BDF8),
            fromPlayer: true,
            element: ElementRune.ice,
          ),
        );
        break;
      case BaseClass.berserker: // Deprem Darbesi
      default:
        game.world.add(
          ShockwaveRing(
            position: position.clone(),
            color: const Color(0xFFFF2E55),
            maxRadius: 155,
          ),
        );
        game.triggerShake(7, 0.18);
        _hitNearbyEnemies(range: 2.8, mult: skillMult);
        _hitNearbyPillars(range: 2.8, dmg: _calcDamage(skillMult));
        break;
    }
  }

  void triggerSkill2() {
    if (!game.stats.skill2Cd.isReady) return;
    game.stats.skill2Cd.trigger();
    final skillMult = 2.2 * game.stats.skillMultiplier;

    if (game.stats.primaryInfo.archetype == BaseClass.assassin) {
      // Gölge Adımı: Blink forward + Hiçlik Büyücüsü meteor synergy
      final dir = _aimDirection();
      gridPos.add(dir * 2.5);
      gridPos.x = gridPos.x.clamp(0.5, game.cols - 1.5);
      gridPos.y = gridPos.y.clamp(0.5, game.rows - 1.5);
      _invulnTimer = 0.8;
      if (game.stats.hasClassAbility(BaseClass.mage)) {
        game.world.add(
          ShockwaveRing(
            position: IsoMath.gridToScreen(gridPos),
            color: const Color(0xFFC084FC),
            maxRadius: 170,
          ),
        );
        _hitNearbyEnemies(range: 3.0, mult: skillMult);
      }
    } else {
      // AoE Trap / Chain Lightning / Blood Roar
      game.world.add(
        ShockwaveRing(
          position: position.clone(),
          color: _weaponColor,
          maxRadius: 165,
        ),
      );
      if (game.stats.primaryInfo.archetype == BaseClass.berserker) {
        game.stats.addShield(game.stats.maxHp * 0.18);
      }
      _hitNearbyEnemies(range: 3.1, mult: skillMult);
    }
  }

  void triggerSkill3() {
    if (!game.stats.skill3Cd.isReady) return;
    game.stats.skill3Cd.trigger();
    final ultiMult = 3.2 * game.stats.skillMultiplier;

    game.triggerShake(10, 0.28);
    game.world.add(
      ShockwaveRing(
        position: position.clone(),
        color: _weaponColor,
        maxRadius: 230,
        duration: 0.45,
      ),
    );

    // Mythic Class Ultis
    if (game.stats.primaryClass == BaseClass.chronomancer) {
      // Zaman Kilidi: 4 sn tüm düşmanları dondur
      for (final e in game.world.children.whereType<IsoEnemy>()) {
        if (!e.isDead) e.stun(4.0);
      }
      for (final p in game.world.children.whereType<IsoProjectile>().toList()) {
        if (!p.fromPlayer) p.removeFromParent();
      }
      _hitNearbyEnemies(range: 4.5, mult: ultiMult * 0.7);
      return;
    }
    if (game.stats.primaryClass == BaseClass.dragonRider) {
      // Ejderha Dönüşümü: Ateş püskürtme halkası
      _invulnTimer = 2.0;
      for (int i = 0; i < 10; i++) {
        final ang = (pi * 2 / 10) * i;
        game.world.add(
          IsoProjectile(
            gridPos: gridPos.clone(),
            gridVel: Vector2(cos(ang), sin(ang)) * 7.2,
            damage: _calcDamage(ultiMult * 0.65),
            color: const Color(0xFFF97316),
            fromPlayer: true,
            element: ElementRune.fire,
          ),
        );
      }
      return;
    }
    if (game.stats.primaryClass == BaseClass.voidReaper) {
      // Ruh Hasadı: %25 altı düşmanları infaz et
      for (final e in game.world.children.whereType<IsoEnemy>().toList()) {
        if (!e.isDead && e.gridPos.distanceTo(gridPos) <= 4.5) {
          if (e.hp <= e.maxHp * 0.25 && e.type != IsoMobType.bossGolem) {
            e.takeDamage(e.hp + 999, isCrit: true);
          } else {
            e.takeDamage(_calcDamage(ultiMult), isCrit: true);
          }
        }
      }
      return;
    }

    final arch = game.stats.primaryInfo.archetype;
    if (arch == BaseClass.berserker) {
      _whirlwindTimer = 2.4;
      _invulnTimer = 1.2;
    } else if (arch == BaseClass.archer) {
      // Yıldız Yağmuru (+ Rün Nişancısı elemental volley)
      for (int i = 0; i < 8; i++) {
        final ang = (pi * 2 / 8) * i;
        game.world.add(
          IsoProjectile(
            gridPos: gridPos.clone(),
            gridVel: Vector2(cos(ang), sin(ang)) * 6.8,
            damage: _calcDamage(ultiMult * 0.55),
            color: game.stats.hasClassAbility(BaseClass.mage)
                ? const Color(0xFF22D3EE)
                : const Color(0xFF10B981),
            fromPlayer: true,
            element: game.stats.hasClassAbility(BaseClass.mage)
                ? ElementRune.ice
                : game.stats.equippedRune,
          ),
        );
      }
    } else {
      _hitNearbyEnemies(range: 3.8, mult: ultiMult);
      _hitNearbyPillars(range: 3.8, dmg: _calcDamage(ultiMult));
      if (game.stats.hasClassAbility(BaseClass.berserker)) {
        game.stats.heal(game.stats.maxHp * 0.2);
      }
    }
  }

  void triggerInteract() {
    for (final obj in game.interactables) {
      if (obj.resolved) continue;
      if (obj.gridPos.distanceTo(gridPos) <= 2.3) {
        final req = obj.requiredClass;
        if (req == null || game.stats.hasClassAbility(req)) {
          game.resolveInteractable(obj);
          return;
        }
      }
    }
  }

  double _calcDamage(double mult) {
    final isCrit = _rng.nextDouble() < game.stats.critChance;
    return game.stats.attackDamage * mult * (isCrit ? 1.75 : 1.0);
  }

  void _hitNearbyEnemies({required double range, required double mult}) {
    for (final e in game.world.children.whereType<IsoEnemy>().toList()) {
      if (e.isDead) continue;
      if (e.gridPos.distanceTo(gridPos) <= range) {
        final isCrit = _rng.nextDouble() < game.stats.critChance;
        final dmg = game.stats.attackDamage * mult * (isCrit ? 1.75 : 1.0);
        final kb = (e.gridPos - gridPos).normalized() * 0.55;
        e.takeDamage(dmg, isCrit: isCrit, knockbackGrid: kb);

        // Berserker / Kan Biçici lifesteal
        if (game.stats.hasClassAbility(BaseClass.berserker)) {
          game.stats.heal(dmg * 0.08);
        }
      }
    }
  }

  void _hitNearbyPillars({required double range, required double dmg}) {
    for (final p in game.interactables) {
      if (!p.resolved &&
          p.kind == InteractableKind.manaPillar &&
          p.gridPos.distanceTo(gridPos) <= range) {
        game.hitInteractable(p, dmg);
      }
    }
  }

  void takeDamage(double amount) {
    if (_invulnTimer > 0 || game.stats.hp <= 0) return;
    _invulnTimer = 0.45;
    double rem = amount;
    if (game.stats.shield > 0) {
      final absorbed = min(game.stats.shield, rem);
      game.stats.shield -= absorbed;
      rem -= absorbed;
    }
    if (rem > 0) {
      game.stats.updateHp(game.stats.hp - rem);
      game.world.add(
        FloatingDamageText(
          position: position + Vector2(0, -56),
          text: '-${rem.round()}',
          color: const Color(0xFFFF4D6D),
        ),
      );
    }
    if (game.stats.hp <= 0) {
      game.onHeroDefeated();
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    _anim += dt;
    if (_attackCd > 0) _attackCd -= dt;
    if (_invulnTimer > 0) _invulnTimer -= dt;
    if (_stealthTimer > 0) _stealthTimer -= dt;

    if (_whirlwindTimer > 0) {
      _whirlwindTimer -= dt;
      if ((_anim * 10).floor() != ((_anim - dt) * 10).floor()) {
        _hitNearbyEnemies(range: 2.5, mult: 0.75 * game.stats.skillMultiplier);
        if (game.stats.hasClassAbility(BaseClass.mage)) {
          final ang = _anim * 5;
          game.world.add(
            IsoProjectile(
              gridPos: gridPos.clone(),
              gridVel: Vector2(cos(ang), sin(ang)) * 6.5,
              damage: _calcDamage(0.9),
              color: const Color(0xFF38BDF8),
              fromPlayer: true,
            ),
          );
        }
      }
    }

    if (_dashTimer > 0) {
      _dashTimer -= dt;
      gridPos.add(facingGrid.normalized() * 11.0 * dt);
    } else if (moveDir.length2 > 0.02) {
      // Convert screen joystick (x, y) into isometric grid direction!
      final isoDx = moveDir.x + moveDir.y;
      final isoDy = moveDir.y - moveDir.x;
      final dir = Vector2(isoDx, isoDy).normalized();
      facingGrid.setFrom(dir);
      gridPos.add(dir * 4.4 * dt);
    }

    gridPos.x = gridPos.x.clamp(0.4, game.cols - 1.4);
    gridPos.y = gridPos.y.clamp(0.4, game.rows - 1.4);

    position = IsoMath.gridToScreen(gridPos);
    priority = IsoMath.depthPriority(gridPos, bias: 30);

    // Check interactable proximity
    String? prompt;
    for (final obj in game.interactables) {
      if (obj.resolved) continue;
      if (obj.gridPos.distanceTo(gridPos) <= 2.3) {
        final req = obj.requiredClass;
        if (req == null || game.stats.hasClassAbility(req)) {
          prompt = obj.label;
        } else {
          prompt = '${obj.label} (Sınıf Gerekli)';
        }
        break;
      }
    }
    game.stats.setInteractPrompt(prompt);
  }

  @override
  void render(Canvas canvas) {
    final color = _weaponColor;
    final alpha = _stealthTimer > 0 ? 0.42 : 1.0;
    final moving = moveDir.length2 > 0.04;
    final bob = moving ? sin(_anim * 14) * 3.0 : sin(_anim * 3.5) * 1.5;
    final tilt = moving ? sin(_anim * 14) * 0.04 : 0.0;
    final screenFacing = (facingGrid.x - facingGrid.y) >= 0 ? 1.0 : -1.0;

    final av = game.stats.avatar;
    final arch = game.stats.primaryInfo.archetype;
    final sprite = game.glbHeroSprite ?? game.heroSprites[arch];

    // Ground contact shadow
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 46, height: 22),
      Paint()..color = Colors.black.withValues(alpha: 0.6),
    );

    // Dual-Color Ruh Aurası
    final subColor = game.stats.subInfo?.color;
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 58, height: 29),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..color = color.withValues(alpha: 0.78),
    );
    if (subColor != null) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: 66, height: 33),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = subColor.withValues(alpha: 0.65),
      );
    }

    canvas.save();
    if (screenFacing < 0) canvas.scale(-1, 1);
    canvas.rotate(tilt);

    if (sprite != null) {
      final scaleW = av.bodyType == 1 ? 94.0 : 84.0;
      const scaleH = 92.0;
      sprite.render(
        canvas,
        position: Vector2(-scaleW / 2, -scaleH + 6 + bob),
        size: Vector2(scaleW, scaleH),
        overridePaint: alpha < 1.0
            ? (Paint()..color = Colors.white.withValues(alpha: alpha))
            : null,
      );
    }

    canvas.restore();
  }
}
