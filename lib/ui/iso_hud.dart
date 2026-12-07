import 'dart:math';
import 'package:flame/components.dart' show Vector2;
import 'package:flutter/material.dart';
import '../game/iso/iso_dungeon_game.dart';
import '../game/iso/iso_enemy.dart';
import '../models/game_stats.dart';
import 'ornate_frame.dart';

class IsoHud extends StatelessWidget {
  final IsoDungeonGame game;
  final GameStats stats;

  const IsoHud({super.key, required this.game, required this.stats});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: stats,
      builder: (context, _) {
        if (stats.phase == GamePhase.hub) return const SizedBox.shrink();

        if (stats.phase != GamePhase.playing) {
          return _DungeonEndOverlay(game: game, stats: stats);
        }

        final primary = stats.primaryInfo;
        final hybrid = stats.hybrid;

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // TOP ROW: Portrait + Quest Tracker | Segmented Boss Bar | Mini-Map + Pause
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _HeroPortraitPanel(stats: stats),
                        const SizedBox(height: 6),
                        _QuestTrackerBox(stats: stats),
                      ],
                    ),
                    const Spacer(),
                    if (stats.activeBossName != null) _SegmentedBossBar(stats: stats),
                    const Spacer(),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _MiniMapWidget(game: game),
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: game.pauseGame,
                          child: Container(
                            padding: const EdgeInsets.all(9),
                            decoration: BoxDecoration(
                              color: OrnateTheme.obsidianDark.withValues(alpha: 0.9),
                              shape: BoxShape.circle,
                              border: Border.all(color: OrnateTheme.goldMid, width: 1.8),
                            ),
                            child: const Icon(Icons.pause_rounded, color: OrnateTheme.goldLight, size: 18),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

                // BOTTOM ROW: Wave-Sloshing Orbs + Shield + Joystick | Potion Belt + XP Bar | Gold Action Cluster
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        _AnimatedWaveOrb(
                          label: 'CAN',
                          value: (stats.hp / stats.maxHp).clamp(0.0, 1.0),
                          color: const Color(0xFFB91C1C),
                          highlight: const Color(0xFFFF4D4D),
                          size: 76,
                        ),
                        Transform.translate(
                          offset: const Offset(0, -14),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                            decoration: BoxDecoration(
                              color: OrnateTheme.obsidianDark,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: OrnateTheme.goldMid, width: 1.5),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.shield_rounded, color: Color(0xFF38BDF8), size: 14),
                                Text(
                                  '${stats.shield.round()}',
                                  style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w900),
                                ),
                              ],
                            ),
                          ),
                        ),
                        _AnimatedWaveOrb(
                          label: 'MANA',
                          value: 0.88,
                          color: const Color(0xFF0369A1),
                          highlight: const Color(0xFF38BDF8),
                          size: 64,
                        ),
                        const SizedBox(width: 10),
                        _IsoJoystick(
                          color: hybrid?.color ?? primary.color,
                          onChanged: (vec) => game.hero.moveDir.setFrom(vec),
                        ),
                      ],
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (stats.activeInteractPrompt != null)
                          GestureDetector(
                            onTap: game.hero.triggerInteract,
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: OrnatePanel(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                glowColor: OrnateTheme.goldMid,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.touch_app_rounded, color: OrnateTheme.goldLight, size: 16),
                                    const SizedBox(width: 5),
                                    Text(
                                      stats.activeInteractPrompt!,
                                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        _PotionAndXpBelt(
                          xpProgress: ((stats.kills % 10) / 10.0).clamp(0.1, 1.0),
                          onHealPotion: () => stats.heal(stats.maxHp * 0.35),
                          onShieldPotion: () => stats.addShield(stats.maxHp * 0.25),
                        ),
                      ],
                    ),
                    _GoldActionCluster(game: game, stats: stats),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _HeroPortraitPanel extends StatelessWidget {
  final GameStats stats;
  const _HeroPortraitPanel({required this.stats});

  @override
  Widget build(BuildContext context) {
    final title = stats.hybrid?.title ?? stats.primaryInfo.name;
    final col = stats.hybrid?.color ?? stats.primaryInfo.color;
    final hpRatio = (stats.hp / stats.maxHp).clamp(0.0, 1.0);

    return OrnatePanel(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      glowColor: col,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF1E142D),
              border: Border.all(color: OrnateTheme.goldMid, width: 2),
            ),
            child: Icon(stats.primaryInfo.icon, color: col, size: 20),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    title.toUpperCase(),
                    style: OrnateTheme.titleStyle(size: 11, letterSpacing: 0.8),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Sv.${stats.primaryLevel} • Kat ${stats.stage}',
                    style: const TextStyle(color: Colors.white60, fontSize: 9.5),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              SizedBox(
                width: 145,
                height: 8,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: hpRatio,
                    backgroundColor: const Color(0xFF26121A),
                    valueColor: const AlwaysStoppedAnimation(Color(0xFFEF4444)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuestTrackerBox extends StatelessWidget {
  final GameStats stats;
  const _QuestTrackerBox({required this.stats});

  @override
  Widget build(BuildContext context) {
    return OrnatePanel(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      child: SizedBox(
        width: 195,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.explore_rounded, color: OrnateTheme.goldMid, size: 12),
                const SizedBox(width: 4),
                Text('GÖREV TAKİBİ', style: OrnateTheme.titleStyle(size: 9.5, letterSpacing: 0.8)),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              stats.bossShielded
                  ? '4 Mana Sütununu kırarak Boss kalkanını indir!'
                  : stats.biomeInfo.mechanicHint,
              style: const TextStyle(color: Colors.white70, fontSize: 9.5),
            ),
          ],
        ),
      ),
    );
  }
}

class _SegmentedBossBar extends StatelessWidget {
  final GameStats stats;
  const _SegmentedBossBar({required this.stats});

  @override
  Widget build(BuildContext context) {
    final ratio = (stats.bossHp / stats.bossMaxHp).clamp(0.0, 1.0);
    return OrnatePanel(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      glowColor: stats.bossShielded ? const Color(0xFF22D3EE) : const Color(0xFFFF2E55),
      child: SizedBox(
        width: 295,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              (stats.activeBossName ?? '').toUpperCase(),
              style: OrnateTheme.titleStyle(size: 11.5, letterSpacing: 1.1),
            ),
            const SizedBox(height: 4),
            SizedBox(
              height: 11,
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: ratio,
                      minHeight: 11,
                      backgroundColor: const Color(0xFF261018),
                      valueColor: AlwaysStoppedAnimation(
                        stats.bossShielded ? const Color(0xFF22D3EE) : const Color(0xFFEF4444),
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: Row(
                      children: [
                        const Spacer(flex: 3),
                        Container(width: 2, color: Colors.black87),
                        const Spacer(flex: 3),
                        Container(width: 2, color: Colors.black87),
                        const Spacer(flex: 4),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (stats.bossShielded)
              const Padding(
                padding: EdgeInsets.only(top: 2),
                child: Text(
                  'TAŞ KABUK (%80 DİRENÇ)',
                  style: TextStyle(color: Color(0xFF22D3EE), fontSize: 9, fontWeight: FontWeight.bold),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MiniMapWidget extends StatelessWidget {
  final IsoDungeonGame game;
  const _MiniMapWidget({required this.game});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 78,
      height: 78,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: OrnateTheme.obsidianDark.withValues(alpha: 0.9),
        border: Border.all(color: OrnateTheme.goldMid, width: 2.5),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.7), blurRadius: 8),
        ],
      ),
      child: ClipOval(
        child: CustomPaint(
          painter: _MiniMapPainter(game: game),
        ),
      ),
    );
  }
}

class _MiniMapPainter extends CustomPainter {
  final IsoDungeonGame game;
  _MiniMapPainter({required this.game});

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / game.cols;
    final sy = size.height / game.rows;

    canvas.drawRect(
      Rect.fromLTWH(4, 4, size.width - 8, size.height - 8),
      Paint()..color = const Color(0xFF1F1630),
    );

    for (final e in game.world.children.whereType<IsoEnemy>()) {
      if (e.isDead) continue;
      final isBoss = e.type == IsoMobType.bossGolem;
      canvas.drawCircle(
        Offset(e.gridPos.x * sx, e.gridPos.y * sy),
        isBoss ? 4.5 : 2.2,
        Paint()..color = isBoss ? const Color(0xFFFF2E55) : const Color(0xFFF59E0B),
      );
    }

    canvas.drawCircle(
      Offset(game.hero.gridPos.x * sx, game.hero.gridPos.y * sy),
      3.5,
      Paint()..color = const Color(0xFF22D3EE),
    );
  }

  @override
  bool shouldRepaint(covariant _MiniMapPainter oldDelegate) => true;
}

class _AnimatedWaveOrb extends StatefulWidget {
  final String label;
  final double value;
  final Color color;
  final Color highlight;
  final double size;

  const _AnimatedWaveOrb({
    required this.label,
    required this.value,
    required this.color,
    required this.highlight,
    required this.size,
  });

  @override
  State<_AnimatedWaveOrb> createState() => _AnimatedWaveOrbState();
}

class _AnimatedWaveOrbState extends State<_AnimatedWaveOrb>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: OrnateTheme.obsidianDark,
        border: Border.all(color: OrnateTheme.goldMid, width: 2.8),
        boxShadow: [
          BoxShadow(color: widget.color.withValues(alpha: 0.45), blurRadius: 12),
        ],
      ),
      child: ClipOval(
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (_, __) {
            return CustomPaint(
              painter: _WaveLiquidPainter(
                progress: widget.value,
                phase: _ctrl.value * pi * 2,
                color: widget.color,
                highlight: widget.highlight,
              ),
              child: Center(
                child: Text(
                  widget.label,
                  style: OrnateTheme.titleStyle(size: 10, color: Colors.white),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _WaveLiquidPainter extends CustomPainter {
  final double progress;
  final double phase;
  final Color color;
  final Color highlight;

  _WaveLiquidPainter({
    required this.progress,
    required this.phase,
    required this.color,
    required this.highlight,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final waterLevel = size.height * (1.0 - progress.clamp(0.05, 0.98));
    final path = Path()..moveTo(0, size.height);
    for (double x = 0; x <= size.width; x += 2) {
      final y = waterLevel + sin((x / size.width) * pi * 2 + phase) * 3.5;
      path.lineTo(x, y);
    }
    path.lineTo(size.width, size.height);
    path.close();

    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [highlight, color],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
    );
  }

  @override
  bool shouldRepaint(covariant _WaveLiquidPainter oldDelegate) => true;
}

class _PotionAndXpBelt extends StatelessWidget {
  final double xpProgress;
  final VoidCallback onHealPotion;
  final VoidCallback onShieldPotion;
  const _PotionAndXpBelt({
    required this.xpProgress,
    required this.onHealPotion,
    required this.onShieldPotion,
  });

  @override
  Widget build(BuildContext context) {
    return OrnatePanel(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _beltSlot(Icons.local_drink_rounded, const Color(0xFFEF4444), 'Can İksiri', onHealPotion),
              const SizedBox(width: 8),
              _beltSlot(Icons.shield_rounded, const Color(0xFF38BDF8), 'Rün Kalkanı', onShieldPotion),
              const SizedBox(width: 8),
              _beltSlot(Icons.menu_book_rounded, OrnateTheme.goldLight, 'Kadim Parşömen', onHealPotion),
            ],
          ),
          const SizedBox(height: 5),
          SizedBox(
            width: 126,
            height: 5,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: xpProgress,
                backgroundColor: Colors.black87,
                valueColor: const AlwaysStoppedAnimation(OrnateTheme.goldMid),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _beltSlot(IconData icon, Color color, String tip, VoidCallback onTap) {
    return Tooltip(
      message: tip,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: OrnateTheme.goldMid.withValues(alpha: 0.75)),
          ),
          child: Icon(icon, color: color, size: 17),
        ),
      ),
    );
  }
}

class _IsoJoystick extends StatefulWidget {
  final Color color;
  final ValueChanged<Vector2> onChanged;
  const _IsoJoystick({required this.color, required this.onChanged});

  @override
  State<_IsoJoystick> createState() => _IsoJoystickState();
}

class _IsoJoystickState extends State<_IsoJoystick> {
  Offset _knob = Offset.zero;
  static const double _maxR = 32;

  void _update(Offset local) {
    final delta = local - const Offset(48, 48);
    final dist = delta.distance;
    final clamped = dist > _maxR ? delta * (_maxR / dist) : delta;
    setState(() => _knob = clamped);
    widget.onChanged(Vector2(clamped.dx / _maxR, clamped.dy / _maxR));
  }

  void _reset() {
    setState(() => _knob = Offset.zero);
    widget.onChanged(Vector2.zero());
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onPanStart: (d) => _update(d.localPosition),
      onPanUpdate: (d) => _update(d.localPosition),
      onPanEnd: (_) => _reset(),
      onPanCancel: _reset,
      child: Container(
        width: 96,
        height: 96,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: OrnateTheme.obsidianDark.withValues(alpha: 0.55),
          border: Border.all(color: OrnateTheme.goldMid.withValues(alpha: 0.65), width: 2),
        ),
        child: Center(
          child: Transform.translate(
            offset: _knob,
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: widget.color.withValues(alpha: 0.8),
                border: Border.all(color: OrnateTheme.goldLight, width: 1.5),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GoldActionCluster extends StatelessWidget {
  final IsoDungeonGame game;
  final GameStats stats;
  const _GoldActionCluster({required this.game, required this.stats});

  @override
  Widget build(BuildContext context) {
    final info = stats.primaryInfo;
    final col = stats.hybrid?.color ?? info.color;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _cdBtn(info.skill1Name, Icons.bolt_rounded, col, stats.skill1Cd, game.hero.triggerSkill1),
            const SizedBox(width: 8),
            _cdBtn(info.skill2Name, Icons.auto_awesome, col, stats.skill2Cd, game.hero.triggerSkill2),
            const SizedBox(width: 8),
            _cdBtn(info.ultiName, Icons.whatshot_rounded, const Color(0xFFEC4899), stats.skill3Cd, game.hero.triggerSkill3),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            _cdBtn('DASH', Icons.fast_forward_rounded, const Color(0xFF38BDF8), stats.dashCd, game.hero.triggerDash, size: 52),
            const SizedBox(width: 10),
            GestureDetector(
              onTapDown: (_) => game.hero.triggerAttack(),
              child: Container(
                width: 74,
                height: 74,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const RadialGradient(
                    colors: [Color(0xFFB45309), Color(0xFF451A03)],
                  ),
                  border: Border.all(color: OrnateTheme.goldLight, width: 2.8),
                  boxShadow: [
                    BoxShadow(color: OrnateTheme.goldMid.withValues(alpha: 0.5), blurRadius: 14),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.colorize_rounded, color: OrnateTheme.goldLight, size: 28),
                    Text('SALDIR', style: OrnateTheme.titleStyle(size: 9, color: Colors.white)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _cdBtn(
    String label,
    IconData icon,
    Color color,
    SkillCooldown cd,
    VoidCallback onTap, {
    double size = 48,
  }) {
    final ready = cd.isReady;
    return GestureDetector(
      onTapDown: (_) {
        if (ready) onTap();
      },
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: ready ? OrnateTheme.obsidianMid : Colors.black.withValues(alpha: 0.8),
          border: Border.all(color: ready ? OrnateTheme.goldMid : Colors.white24, width: 2),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: ready ? color : Colors.white38, size: 18),
                Text(
                  label.split(' ').first,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: ready ? Colors.white : Colors.white38, fontSize: 8, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            if (!ready) ...[
              SizedBox(
                width: size - 4,
                height: size - 4,
                child: CircularProgressIndicator(
                  value: cd.progress,
                  strokeWidth: 3,
                  valueColor: const AlwaysStoppedAnimation(OrnateTheme.goldMid),
                  backgroundColor: Colors.black54,
                ),
              ),
              Text(
                cd.remaining.toStringAsFixed(1),
                style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DungeonEndOverlay extends StatelessWidget {
  final IsoDungeonGame game;
  final GameStats stats;
  const _DungeonEndOverlay({required this.game, required this.stats});

  @override
  Widget build(BuildContext context) {
    final isVictory = stats.phase == GamePhase.victory;
    final isPaused = stats.phase == GamePhase.paused;
    final title = isPaused
        ? 'ZİNDAN DURAKLATILDI'
        : (isVictory ? '${stats.biomeInfo.bossName.toUpperCase()} YENİLDİ!' : 'GÖLGE DÜŞTÜ');
    final color = isPaused
        ? const Color(0xFF8B5CF6)
        : (isVictory ? const Color(0xFF10B981) : const Color(0xFFFF2E55));

    return Container(
      color: Colors.black.withValues(alpha: 0.78),
      child: Center(
        child: OrnatePanel(
          glowColor: color,
          padding: const EdgeInsets.all(22),
          child: SizedBox(
            width: 390,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(title, textAlign: TextAlign.center, style: OrnateTheme.titleStyle(size: 18, color: color)),
                const SizedBox(height: 10),
                Text(
                  isVictory
                      ? 'S-Rank Ödülü: +100 Kader Elması, Altın ve Cevher kazanıldı!'
                      : 'Kader Sığınağı\'na dönüp Füzyon Örsü\'nde güçlenebilirsin.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (isPaused)
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: color, foregroundColor: Colors.white),
                        onPressed: game.resumeGame,
                        child: const Text('DEVAM ET'),
                      ),
                    if (isPaused) const SizedBox(width: 12),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isVictory ? const Color(0xFF10B981) : const Color(0xFF7C3AED),
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () => game.returnToHub(advance: isVictory),
                      child: Text(isVictory ? 'SIĞINAĞA DÖN (KAT ${stats.stage + 1})' : 'KADER SIĞINAĞI\'NA DÖN'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
