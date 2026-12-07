import 'dart:math';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../../models/rpg_models.dart';
import '../components/effects.dart';
import 'iso_dungeon_game.dart';
import 'iso_math.dart';

enum IsoMobType { imp, knight, bossGolem }

class IsoProjectile extends PositionComponent
    with HasGameReference<IsoDungeonGame> {
  final Vector2 gridPos;
  final Vector2 gridVel;
  final double damage;
  final Color color;
  final bool fromPlayer;
  final ElementRune element;
  double _life = 2.0;

  IsoProjectile({
    required this.gridPos,
    required this.gridVel,
    required this.damage,
    required this.color,
    required this.fromPlayer,
    this.element = ElementRune.none,
  }) : super(priority: IsoMath.depthPriority(gridPos, bias: 40)) {
    position = IsoMath.gridToScreen(gridPos);
  }

  @override
  void update(double dt) {
    super.update(dt);
    _life -= dt;
    gridPos.add(gridVel * dt);
    position = IsoMath.gridToScreen(gridPos);
    priority = IsoMath.depthPriority(gridPos, bias: 40);

    if (fromPlayer) {
      for (final e in game.world.children.whereType<IsoEnemy>().toList()) {
        if (!e.isDead && e.gridPos.distanceTo(gridPos) < 0.85) {
          e.takeDamage(damage, isCrit: false, knockbackGrid: gridVel.normalized() * 0.6);
          if (element == ElementRune.poison) {
            e.applyPoison(damage * 0.25);
          } else if (element == ElementRune.ice) {
            e.applySlow();
          }
          removeFromParent();
          return;
        }
      }
      // Also allow hitting Mana Pillars!
      for (final p in game.interactables) {
        if (!p.resolved && p.gridPos.distanceTo(gridPos) < 0.9) {
          game.hitInteractable(p, damage);
          removeFromParent();
          return;
        }
      }
    } else {
      if (game.hero.gridPos.distanceTo(gridPos) < 0.75) {
        game.hero.takeDamage(damage);
        removeFromParent();
        return;
      }
    }

    if (_life <= 0 ||
        gridPos.x < 0 ||
        gridPos.x > game.cols ||
        gridPos.y < 0 ||
        gridPos.y > game.rows) {
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    canvas.drawCircle(
      Offset.zero,
      10,
      Paint()
        ..color = color.withValues(alpha: 0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    canvas.drawCircle(Offset.zero, 5, Paint()..color = Colors.white);
  }
}

class IsoEnemy extends PositionComponent
    with HasGameReference<IsoDungeonGame> {
  final IsoMobType type;
  final Vector2 gridPos;
  late double hp;
  late double maxHp;
  late double damage;
  late double speed;
  late double attackRange;
  bool isDead = false;

  int bossPhase = 1;
  double _stunTimer = 0;
  double _slowTimer = 0;
  double _poisonTimer = 0;
  double _poisonDps = 0;
  double _attackCooldown = 1.0;
  double _windupTimer = 0;
  bool _isWindingUp = false;
  double _hitFlash = 0;
  double _anim = 0;

  IsoEnemy({
    required this.type,
    required Vector2 startGrid,
    required int stage,
  })  : gridPos = startGrid.clone(),
        super(priority: IsoMath.depthPriority(startGrid)) {
    final scale = 1.0 + (stage - 1) * 0.35;
    switch (type) {
      case IsoMobType.imp:
        maxHp = 75 * scale;
        damage = 14 * scale;
        speed = 2.6;
        attackRange = 1.1;
        break;
      case IsoMobType.knight:
        maxHp = 160 * scale;
        damage = 22 * scale;
        speed = 1.75;
        attackRange = 1.35;
        break;
      case IsoMobType.bossGolem:
        maxHp = 850 * scale;
        damage = 32 * scale;
        speed = 1.45;
        attackRange = 2.0;
        break;
    }
    hp = maxHp;
    position = IsoMath.gridToScreen(gridPos);
  }

  @override
  void onMount() {
    super.onMount();
    if (type == IsoMobType.bossGolem) {
      game.stats.setBoss(
        game.stats.biomeInfo.bossName,
        hp,
        maxHp,
        phase: 1,
        shielded: game.hasActiveManaPillars,
      );
    }
  }

  void stun(double duration) {
    _stunTimer = max(_stunTimer, duration);
    _isWindingUp = false;
  }

  void applySlow() {
    _slowTimer = 2.5;
  }

  void applyPoison(double dps) {
    _poisonTimer = 4.0;
    _poisonDps = max(_poisonDps, dps);
  }

  void takeDamage(
    double amount, {
    required bool isCrit,
    Vector2? knockbackGrid,
  }) {
    if (isDead) return;

    double finalDmg = amount;
    if (type == IsoMobType.bossGolem &&
        bossPhase == 1 &&
        game.hasActiveManaPillars) {
      // Faz 1: Taş Kabuk (%80 hasar azaltma)
      finalDmg *= 0.2;
    }

    hp -= finalDmg;
    _hitFlash = 0.14;

    if (knockbackGrid != null && type != IsoMobType.bossGolem) {
      gridPos.add(knockbackGrid);
      gridPos.x = gridPos.x.clamp(0.5, game.cols - 1.5);
      gridPos.y = gridPos.y.clamp(0.5, game.rows - 1.5);
    }

    game.world.add(
      ImpactSparks(
        position: position + Vector2(0, -28),
        color: isCrit ? const Color(0xFFFFD166) : const Color(0xFFFF2E55),
        count: isCrit ? 12 : 7,
      ),
    );
    game.world.add(
      FloatingDamageText(
        position: position + Vector2(0, -52),
        text: isCrit ? '${finalDmg.round()}!' : '${finalDmg.round()}',
        isCrit: isCrit,
      ),
    );

    if (type == IsoMobType.bossGolem) {
      final ratio = hp / maxHp;
      bossPhase = ratio > 0.6 ? 1 : (ratio > 0.3 ? 2 : 3);
      game.stats.setBoss(
        '${game.stats.biomeInfo.bossName} • Faz $bossPhase',
        hp,
        maxHp,
        phase: bossPhase,
        shielded: bossPhase == 1 && game.hasActiveManaPillars,
      );
    }

    if (hp <= 0) {
      _die();
    }
  }

  void _die() {
    isDead = true;
    final isBoss = type == IsoMobType.bossGolem;
    game.world.add(
      ImpactSparks(
        position: position + Vector2(0, -30),
        color: isBoss ? const Color(0xFFFFD166) : const Color(0xFFA855F7),
        count: isBoss ? 36 : 14,
      ),
    );
    game.stats.addRewards(
      addGold: isBoss ? 180 : 24,
      addDiamonds: isBoss ? 100 : 0,
      addOre: isBoss ? 8 : 1,
      addKills: 1,
    );
    if (isBoss) {
      game.stats.setBoss(null, 0, 1);
      game.onBossDefeated();
    }
    removeFromParent();
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (isDead) return;
    _anim += dt;

    if (_hitFlash > 0) _hitFlash -= dt;
    if (_slowTimer > 0) _slowTimer -= dt;
    if (_poisonTimer > 0) {
      _poisonTimer -= dt;
      hp -= _poisonDps * dt;
      if (hp <= 0) {
        _die();
        return;
      }
    }

    if (_stunTimer > 0) {
      _stunTimer -= dt;
      return;
    }

    final toHero = game.hero.gridPos - gridPos;
    final dist = toHero.length;

    // Aggro radius
    if (dist > 8.5 && type != IsoMobType.bossGolem) return;

    if (_attackCooldown > 0) _attackCooldown -= dt;

    if (_isWindingUp) {
      _windupTimer -= dt;
      if (_windupTimer <= 0) {
        _isWindingUp = false;
        _executeAttack(toHero, dist);
      }
    } else {
      if (dist > attackRange) {
        final spd = speed * (_slowTimer > 0 ? 0.55 : 1.0);
        gridPos.add(toHero.normalized() * spd * dt);
      } else if (_attackCooldown <= 0) {
        _isWindingUp = true;
        _windupTimer = type == IsoMobType.bossGolem ? 0.65 : 0.4;
        _attackCooldown = type == IsoMobType.bossGolem
            ? (bossPhase == 3 ? 1.25 : 1.75)
            : 1.5;
      }
    }

    position = IsoMath.gridToScreen(gridPos);
    priority = IsoMath.depthPriority(gridPos, bias: 25);
  }

  void _executeAttack(Vector2 toHero, double dist) {
    if (type == IsoMobType.bossGolem) {
      // Faz 2 & 3 shockwave + magma orbs
      game.world.add(
        ShockwaveRing(
          position: position.clone(),
          color: bossPhase == 3
              ? const Color(0xFFFF4D4D)
              : const Color(0xFFFF2E55),
          maxRadius: bossPhase >= 2 ? 185 : 130,
        ),
      );
      game.triggerShake(8.0, 0.2);

      if (bossPhase >= 2) {
        for (int i = 0; i < (bossPhase == 3 ? 6 : 4); i++) {
          final ang = (pi * 2 / (bossPhase == 3 ? 6 : 4)) * i + _anim;
          game.world.add(
            IsoProjectile(
              gridPos: gridPos.clone(),
              gridVel: Vector2(cos(ang), sin(ang)) * 4.2,
              damage: damage * 0.7,
              color: const Color(0xFFFF4D4D),
              fromPlayer: false,
            ),
          );
        }
      }
      if (dist <= 2.4) {
        game.hero.takeDamage(damage);
      }
      return;
    }

    if (dist <= attackRange + 0.4) {
      game.hero.takeDamage(damage);
    }
  }

  @override
  void render(Canvas canvas) {
    final isBoss = type == IsoMobType.bossGolem;
    final bob = _stunTimer > 0 ? 0.0 : sin(_anim * 6) * 2.5;
    final shadowW = isBoss ? 84.0 : 34.0;

    // Ground contact shadow
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: shadowW, height: shadowW * 0.5),
      Paint()..color = Colors.black.withValues(alpha: 0.6),
    );

    // Attack windup telegraph ring
    if (_isWindingUp) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: shadowW * 1.45, height: shadowW * 0.72),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.8
          ..color = const Color(0xFFFF2E55).withValues(alpha: 0.85),
      );
    }

    final flash = _hitFlash > 0;
    if (isBoss) {
      _renderBossGolem(canvas, bob, flash);
    } else if (type == IsoMobType.knight) {
      _renderDarkKnight(canvas, bob, flash);
    } else {
      _renderShadowImp(canvas, bob, flash);
    }

    // Non-boss HP bar
    if (!isBoss && hp < maxHp) {
      final ratio = (hp / maxHp).clamp(0.0, 1.0);
      final barCol = type == IsoMobType.knight
          ? const Color(0xFFEF4444)
          : const Color(0xFFF59E0B);
      canvas.drawRect(
        const Rect.fromLTWH(-20, -64, 40, 4.5),
        Paint()..color = Colors.black87,
      );
      canvas.drawRect(
        Rect.fromLTWH(-20, -64, 40 * ratio, 4.5),
        Paint()..color = barCol,
      );
    }
  }

  void _renderShadowImp(Canvas canvas, double bob, bool flash) {
    final s = game.impSprite;
    if (s != null) {
      s.render(
        canvas,
        position: Vector2(-36, -68 + bob),
        size: Vector2(72, 72),
        overridePaint: flash
            ? (Paint()..colorFilter = const ColorFilter.mode(Colors.white, BlendMode.srcATop))
            : null,
      );
    }
  }

  void _renderDarkKnight(Canvas canvas, double bob, bool flash) {
    final s = game.knightSprite;
    if (s != null) {
      s.render(
        canvas,
        position: Vector2(-42, -80 + bob),
        size: Vector2(84, 84),
        overridePaint: flash
            ? (Paint()..colorFilter = const ColorFilter.mode(Colors.white, BlendMode.srcATop))
            : null,
      );
    }
  }

  void _renderBossGolem(Canvas canvas, double bob, bool flash) {
    // Taş Kabuk Shield Dome (Faz 1 while Mana Pillars active)
    if (bossPhase == 1 && game.hasActiveManaPillars) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(0, -58 + bob), width: 138, height: 148),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.0
          ..color = const Color(0xFF22D3EE).withValues(alpha: 0.7),
      );
      canvas.drawOval(
        Rect.fromCenter(center: Offset(0, -58 + bob), width: 134, height: 144),
        Paint()..color = const Color(0xFF22D3EE).withValues(alpha: 0.08),
      );
    }

    final bossSprite = game.bossGolemSprite;
    if (bossSprite != null) {
      bossSprite.render(
        canvas,
        position: Vector2(-78, -146 + bob),
        size: Vector2(156, 156),
        overridePaint: flash
            ? (Paint()..colorFilter = const ColorFilter.mode(Colors.white, BlendMode.srcATop))
            : null,
      );
    }
  }
}
