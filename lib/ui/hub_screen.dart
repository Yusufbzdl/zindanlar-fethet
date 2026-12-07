import 'dart:math';
import 'package:flame/components.dart' show Vector2;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';
import '../game/iso/iso_dungeon_game.dart';
import '../game/iso/iso_town_map.dart';
import '../models/game_stats.dart';
import '../models/rpg_models.dart';
import 'ornate_frame.dart';

class HubScreen extends StatefulWidget {
  final IsoDungeonGame game;
  final GameStats stats;
  final VoidCallback onEnterDungeon;

  const HubScreen({
    super.key,
    required this.game,
    required this.stats,
    required this.onEnterDungeon,
  });

  @override
  State<HubScreen> createState() => _HubScreenState();
}

class _HubScreenState extends State<HubScreen>
    with SingleTickerProviderStateMixin {
  int _forgeTab = 0;
  String? _gachaMessage;
  String? _marketMessage;
  late final AnimationController _wheelCtrl;

  @override
  void initState() {
    super.initState();
    _wheelCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
  }

  @override
  void dispose() {
    _wheelCtrl.dispose();
    super.dispose();
  }

  void _spinWheelAndSummon(bool tenPull) {
    _wheelCtrl.forward(from: 0);
    final msg = tenPull ? widget.stats.summonTen() : widget.stats.summonOne();
    setState(() => _gachaMessage = msg);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.stats,
      builder: (context, _) {
        final stats = widget.stats;
        if (stats.phase != GamePhase.hub) return const SizedBox.shrink();

        final activeModal = stats.activeHubModal;

        return SafeArea(
          child: Stack(
            children: [
              // Live Isometric Town HUD (Always visible when walking in town)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildTopBar(stats),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _TownJoystick(
                          color: stats.primaryInfo.color,
                          onChanged: (v) => widget.game.hero.moveDir.setFrom(v),
                        ),
                        if (stats.activeTownPrompt != null)
                          GestureDetector(
                            onTap: () {
                              for (final l in widget.game.townLandmarks) {
                                if (l.gridPos.distanceTo(widget.game.hero.gridPos) <= 2.2) {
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
                            },
                            child: OrnatePanel(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                              glowColor: OrnateTheme.goldMid,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.touch_app_rounded, color: OrnateTheme.goldLight, size: 16),
                                  const SizedBox(width: 6),
                                  Text(stats.activeTownPrompt!, style: OrnateTheme.titleStyle(size: 11)),
                                ],
                              ),
                            ),
                          ),
                        Flexible(
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: _buildTownDock(stats),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Ornate Modal Overlay when a Town Landmark / Dock tab is opened
              if (activeModal != null)
                Container(
                  color: Colors.black.withValues(alpha: 0.72),
                  padding: const EdgeInsets.all(14),
                  child: OrnatePanel(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Text(
                              switch (activeModal) {
                                0 => 'AVATAR & RUH AURASI',
                                1 => 'KADER SUNAĞI • ÇARK & ÇİFT SINIF',
                                2 => 'FÜZYON ÖRSÜ • SİLAH & RÜN ATÖLYESİ',
                                3 => 'GÖLGE PAZARI • SINIF RUHU TİCARETİ',
                                _ => 'ZİNDAN PORTALI • BİYOM SEÇİMİ',
                              },
                              style: OrnateTheme.titleStyle(size: 15),
                            ),
                            const Spacer(),
                            IconButton(
                              onPressed: () => stats.openHubModal(null),
                              icon: const Icon(Icons.close_rounded, color: OrnateTheme.goldLight),
                            ),
                          ],
                        ),
                        const Divider(color: Color(0x44D4AF37)),
                        Expanded(
                          child: switch (activeModal) {
                            0 => _buildAvatarCreator(stats),
                            1 => _buildKaderSunagi(stats, stats.hybrid),
                            2 => _buildFuzyonOrsu(stats, stats.hybrid),
                            3 => _buildGolgePazari(stats),
                            _ => _buildZindanKapisi(stats, stats.hybrid),
                          },
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTopBar(GameStats stats) {
    return OrnatePanel(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      child: Row(
        children: [
          const Icon(Icons.castle_rounded, color: OrnateTheme.goldLight, size: 19),
          const SizedBox(width: 8),
          Text(
            'SHATTERED FATE • KADER SIĞINAĞI',
            style: OrnateTheme.titleStyle(size: 13),
          ),
          const Spacer(),
          Flexible(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _currencyChip(Icons.monetization_on, '${stats.gold}', Colors.amber),
                  const SizedBox(width: 8),
                  _currencyChip(Icons.diamond_rounded, '${stats.diamonds}', const Color(0xFF38BDF8)),
                  const SizedBox(width: 8),
                  _currencyChip(Icons.hardware_rounded, '${stats.ironOre} Cevher', Colors.grey.shade300),
                  const SizedBox(width: 8),
                  _currencyChip(Icons.auto_awesome, '${stats.classCrystals} Kristal', const Color(0xFFC084FC)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _currencyChip(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: OrnateTheme.goldMid.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 14),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildTownDock(GameStats stats) {
    return OrnatePanel(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _dockBtn(Icons.face_retouching_natural, 'Avatar', () => stats.openHubModal(0)),
          const SizedBox(width: 6),
          _dockBtn(Icons.auto_awesome_mosaic, 'Kader Sunağı', () => stats.openHubModal(1)),
          const SizedBox(width: 6),
          _dockBtn(Icons.handyman_rounded, 'Füzyon Örsü', () => stats.openHubModal(2)),
          const SizedBox(width: 6),
          _dockBtn(Icons.storefront_rounded, 'Pazar', () => stats.openHubModal(3)),
          const SizedBox(width: 6),
          _dockBtn(Icons.door_sliding_rounded, 'Biyom', () => stats.openHubModal(4)),
          const SizedBox(width: 10),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF991B1B),
              foregroundColor: OrnateTheme.goldLight,
              side: const BorderSide(color: OrnateTheme.goldMid, width: 1.5),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: widget.onEnterDungeon,
            icon: const Icon(Icons.play_arrow_rounded, size: 18),
            label: Text('ZİNDANA GİR', style: OrnateTheme.titleStyle(size: 11)),
          ),
        ],
      ),
    );
  }

  Widget _dockBtn(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: OrnateTheme.goldMid.withValues(alpha: 0.5)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: OrnateTheme.goldLight, size: 17),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Widget _buildAvatarCreator(GameStats stats) {
    final av = stats.avatar;
    const hairColors = [Color(0xFFE2E8F0), Color(0xFF1E293B), Color(0xFFEF4444), Color(0xFFA855F7), Color(0xFFF59E0B)];
    const eyeColors = [Color(0xFFFF2E55), Color(0xFF22D3EE), Color(0xFFC084FC), Color(0xFF4ADE80), Color(0xFFFBBF24)];

    return Row(
      children: [
        Expanded(
          flex: 2,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(stats.hybrid?.title ?? stats.primaryInfo.name, style: OrnateTheme.titleStyle(size: 16)),
              const SizedBox(height: 8),
              Expanded(
                child: kIsWeb
                    ? const ModelViewer(
                        src: 'assets/models/hero.glb',
                        alt: 'Shattered Fate 3D Ana Karakter',
                        autoRotate: true,
                        cameraControls: true,
                        backgroundColor: Colors.transparent,
                      )
                    : Image.asset('assets/images/hero_glb.png', fit: BoxFit.contain),
              ),
              const Text('3D .GLB Ana Karakter • Çift Renkli Ruh Aurası', style: TextStyle(color: Colors.white54, fontSize: 10)),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 3,
          child: ListView(
            children: [
              Text('FİZİKSEL ÖZELLEŞTİRME', style: OrnateTheme.titleStyle(size: 12)),
              const SizedBox(height: 10),
              Row(
                children: [
                  ChoiceChip(label: const Text('Atletik İskelet'), selected: av.bodyType == 0, onSelected: (_) => stats.updateAvatar(bodyType: 0)),
                  const SizedBox(width: 8),
                  ChoiceChip(label: const Text('Yapılı İskelet'), selected: av.bodyType == 1, onSelected: (_) => stats.updateAvatar(bodyType: 1)),
                ],
              ),
              const SizedBox(height: 10),
              const Text('Saç & Aura Rengi', style: TextStyle(color: Colors.white70, fontSize: 11)),
              const SizedBox(height: 6),
              Row(
                children: hairColors
                    .map((c) => GestureDetector(
                          onTap: () => stats.updateAvatar(hairColor: c),
                          child: Container(
                            margin: const EdgeInsets.only(right: 10),
                            width: 26,
                            height: 26,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: c,
                              border: Border.all(color: av.hairColor == c ? Colors.white : Colors.transparent, width: 2.5),
                            ),
                          ),
                        ))
                    .toList(),
              ),
              const SizedBox(height: 10),
              const Text('Parlayan Göz & Rün Boyası', style: TextStyle(color: Colors.white70, fontSize: 11)),
              const SizedBox(height: 6),
              Row(
                children: [
                  ...eyeColors.map((c) => GestureDetector(
                        onTap: () => stats.updateAvatar(eyeColor: c),
                        child: Container(
                          margin: const EdgeInsets.only(right: 10),
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: c,
                            border: Border.all(color: av.eyeColor == c ? Colors.white : Colors.transparent, width: 2.5),
                          ),
                        ),
                      )),
                  const Spacer(),
                  FilterChip(label: const Text('Rün Boyası'), selected: av.runePaint, onSelected: (v) => stats.updateAvatar(runePaint: v)),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildKaderSunagi(GameStats stats, HybridInfo? hybrid) {
    final sortedClasses = BaseClass.values.toList()
      ..sort((a, b) {
        final ua = stats.unlockedClasses.contains(a) ? 0 : 1;
        final ub = stats.unlockedClasses.contains(b) ? 0 : 1;
        if (ua != ub) return ua.compareTo(ub);
        return kBaseClasses[b]!.rarity.index.compareTo(kBaseClasses[a]!.rarity.index);
      });

    return Row(
      children: [
        Expanded(
          flex: 3,
          child: GridView.count(
            crossAxisCount: 2,
            childAspectRatio: 1.85,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            children: sortedClasses.map((cls) {
              final info = kBaseClasses[cls]!;
              final unlocked = stats.unlockedClasses.contains(cls);
              final isPrimary = stats.primaryClass == cls;
              final isSub = stats.subClass == cls;
              final rCol = rarityColor(info.rarity);

              return Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: unlocked ? info.color.withValues(alpha: isPrimary || isSub ? 0.22 : 0.08) : Colors.black.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(
                    color: isPrimary ? OrnateTheme.goldMid : (isSub ? Colors.amber : rCol.withValues(alpha: 0.35)),
                    width: isPrimary || isSub ? 2 : 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(info.icon, color: unlocked ? info.color : Colors.white24, size: 15),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            info.name,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: unlocked ? Colors.white : Colors.white38, fontWeight: FontWeight.bold, fontSize: 11),
                          ),
                        ),
                        _tag(rarityLabel(info.rarity), rCol),
                      ],
                    ),
                    if (unlocked)
                      Wrap(
                        spacing: 4,
                        children: [
                          _miniBtn(isPrimary ? 'ANA' : 'Ana Yap', isPrimary ? null : () => stats.selectPrimaryClass(cls), info.color),
                          _miniBtn(isSub ? 'Çıkar' : 'Alt Yap', isPrimary ? null : () => stats.selectSubClass(isSub ? null : cls), Colors.amber),
                        ],
                      )
                    else
                      const Text('Kader Çarkı ile aç', style: TextStyle(color: Colors.white24, fontSize: 9.5)),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 2,
          child: Column(
            children: [
              // Hybrid Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: OrnateTheme.goldMid),
                ),
                child: Row(
                  children: [
                    if (hybrid != null)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: Image.asset(_hybridPortraitPath(hybrid.title), width: 42, height: 50, fit: BoxFit.cover),
                        ),
                      ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            hybrid != null ? 'HİBRİT: ${hybrid.title.toUpperCase()}' : 'SINIF: ${stats.primaryInfo.name.toUpperCase()}',
                            style: OrnateTheme.titleStyle(size: 11, color: hybrid?.color ?? stats.primaryInfo.color),
                          ),
                          Text(
                            hybrid != null ? '${hybrid.weaponName} • ${hybrid.synergyName}' : stats.primaryInfo.passiveDesc,
                            style: const TextStyle(color: Colors.white70, fontSize: 9.5),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              // Spinning Golden Kader Çarkı (Class Summon Wheel)
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AnimatedBuilder(
                      animation: _wheelCtrl,
                      builder: (_, __) {
                        final angle = Curves.easeOutCubic.transform(_wheelCtrl.value) * pi * 6;
                        return Transform.rotate(
                          angle: angle,
                          child: CustomPaint(
                            size: const Size(86, 86),
                            painter: _KaderWheelPainter(),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Epic Pity: ${stats.epicPity}/50 • Mythic: ${stats.mythicPity}/120',
                      style: const TextStyle(color: Colors.white60, fontSize: 9.5),
                    ),
                    if (_gachaMessage != null)
                      Text(
                        _gachaMessage!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: OrnateTheme.goldLight, fontWeight: FontWeight.bold, fontSize: 10.5),
                      ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0284C7), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 8)),
                            onPressed: stats.diamonds >= 100 ? () => _spinWheelAndSummon(false) : null,
                            child: const Text('1x (100 💎)', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(backgroundColor: OrnateTheme.goldMid, foregroundColor: Colors.black, padding: const EdgeInsets.symmetric(vertical: 8)),
                            onPressed: stats.diamonds >= 900 ? () => _spinWheelAndSummon(true) : null,
                            child: const Text('10x (900 💎)', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFuzyonOrsu(GameStats stats, HybridInfo? hybrid) {
    return Column(
      children: [
        Row(
          children: [
            _forgeSubTab(0, 'A: Silah Füzyonu'),
            const SizedBox(width: 8),
            _forgeSubTab(1, 'B: Rün Soketi'),
            const SizedBox(width: 8),
            _forgeSubTab(2, 'C: Ruh Aşılama'),
            const SizedBox(width: 8),
            _forgeSubTab(3, 'D: 2+1 Zırh & Dövme'),
          ],
        ),
        const SizedBox(height: 10),
        Expanded(
          child: switch (_forgeTab) {
            0 => Column(
                children: [
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _fusionSlotCard(title: 'Temel Silah', subtitle: stats.primaryInfo.name, icon: stats.primaryInfo.icon, color: const Color(0xFF38BDF8)),
                        Container(width: 34, height: 3, color: OrnateTheme.arcanePurple),
                        _fusionSlotCard(title: hybrid?.weaponName ?? 'Gölge Silahı', subtitle: 'Seviye +${stats.weaponPlus} / 15', icon: Icons.auto_awesome_rounded, color: hybrid?.color ?? OrnateTheme.arcanePurple, isCenter: true),
                        Container(width: 34, height: 3, color: OrnateTheme.goldMid),
                        _fusionSlotCard(title: stats.subInfo?.name ?? 'Alt Sınıf Yok', subtitle: '${stats.ironOre} Cevher', icon: stats.subInfo?.icon ?? Icons.add_circle_outline, color: Colors.amber),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _gemSocket(ElementRune.fire, stats.equippedRune == ElementRune.fire, () => stats.equipRune(ElementRune.fire)),
                      const SizedBox(width: 8),
                      _gemSocket(ElementRune.ice, stats.equippedRune == ElementRune.ice, () {
                        if (stats.unlockedRunes.contains(ElementRune.ice)) stats.equipRune(ElementRune.ice);
                      }),
                      const SizedBox(width: 14),
                      Text('ATK ${stats.attackDamage.round()} (+8 ↑)  •  HP ${stats.computedMaxHp.round()}', style: const TextStyle(color: Color(0xFF4ADE80), fontSize: 11, fontWeight: FontWeight.bold)),
                      const Spacer(),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF16A34A), foregroundColor: Colors.white),
                        onPressed: stats.weaponPlus < 15 && stats.gold >= stats.weaponUpgradeGoldCost && stats.ironOre >= stats.weaponUpgradeOreCost ? stats.upgradeWeaponPlus : null,
                        child: Text(stats.weaponPlus >= 15 ? 'MAKS (+15)' : 'YÜKSELT (${stats.weaponUpgradeGoldCost}G)', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900)),
                      ),
                    ],
                  ),
                ],
              ),
            1 => Wrap(
                spacing: 10,
                runSpacing: 10,
                children: ElementRune.values.map((r) {
                  final unlocked = stats.unlockedRunes.contains(r);
                  final equipped = stats.equippedRune == r;
                  return ChoiceChip(
                    label: Text(unlocked ? elementRuneName(r) : '${elementRuneName(r)} (Kilitli)'),
                    selected: equipped,
                    onSelected: unlocked ? (_) => stats.equipRune(r) : null,
                  );
                }).toList(),
              ),
            2 => Center(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: OrnateTheme.arcanePurple, foregroundColor: Colors.white),
                  onPressed: stats.classCrystals >= 10 ? stats.infuseSoul : null,
                  child: Text('Ruh Aşıla (+${stats.infusedSouls} | 10 Kristal)'),
                ),
              ),
            _ => Row(
                children: [
                  Expanded(
                    child: ListView(
                      children: ArmorResonance.values.map((res) {
                        final sel = stats.armorResonance == res;
                        return ListTile(
                          dense: true,
                          leading: Icon(sel ? Icons.radio_button_checked : Icons.radio_button_off, color: sel ? OrnateTheme.goldMid : Colors.white38),
                          title: Text(armorResonanceName(res), style: const TextStyle(color: Colors.white, fontSize: 11)),
                          onTap: () => stats.setArmorResonance(res),
                        );
                      }).toList(),
                    ),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: OrnateTheme.goldMid, foregroundColor: Colors.black),
                    onPressed: stats.gold >= 80 ? stats.reforgeWeapon : null,
                    child: Text('Yeniden Döv (80G) • Kritik ${(stats.critChance * 100).round()}%'),
                  ),
                ],
              ),
          },
        ),
      ],
    );
  }

  Widget _buildGolgePazari(GameStats stats) {
    final items = stats.tradeableSouls.entries.where((e) => e.value > 0).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text('Mühürsüz Sınıf Ruhlarını Elmas\'a Sat (%10 Komisyon)', style: TextStyle(color: Colors.white70, fontSize: 11)),
            const Spacer(),
            if (_marketMessage != null) Text(_marketMessage!, style: const TextStyle(color: Color(0xFF4ADE80), fontSize: 11, fontWeight: FontWeight.bold)),
          ],
        ),
        const SizedBox(height: 10),
        if (items.isEmpty)
          const Expanded(
            child: Center(
              child: Text('Satılabilir Sınıf Ruhun yok. Kader Sunağı\'ndan tekrar sınıf çekerek buraya ekleyebilirsin!', style: TextStyle(color: Colors.white54, fontSize: 12)),
            ),
          )
        else
          Expanded(
            child: ListView.builder(
              itemCount: items.length,
              itemBuilder: (_, idx) {
                final entry = items[idx];
                final info = kBaseClasses[entry.key]!;
                return ListTile(
                  leading: Icon(info.icon, color: info.color),
                  title: Text('${info.name} (${entry.value}x)', style: const TextStyle(color: Colors.white, fontSize: 12)),
                  trailing: ElevatedButton(
                    onPressed: () {
                      final net = stats.sellSoulOnMarket(entry.key);
                      setState(() => _marketMessage = '+$net Elmas');
                    },
                    child: const Text('Sat'),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _buildZindanKapisi(GameStats stats, HybridInfo? hybrid) {
    return GridView.count(
      crossAxisCount: 2,
      childAspectRatio: 2.3,
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      children: DungeonBiome.values.map((b) {
        final info = kBiomes[b]!;
        final sel = stats.selectedBiome == b;
        return GestureDetector(
          onTap: () {
            stats.selectBiome(b);
            widget.onEnterDungeon();
          },
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: sel ? info.primaryColor.withValues(alpha: 0.2) : Colors.black.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: sel ? OrnateTheme.goldMid : Colors.white12, width: sel ? 2 : 1),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(info.name, style: OrnateTheme.titleStyle(size: 13, color: info.primaryColor)),
                Text('Boss: ${info.bossName}', style: const TextStyle(color: Colors.white, fontSize: 11)),
                Text(info.mechanicHint, style: const TextStyle(color: Colors.white60, fontSize: 9.5)),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _forgeSubTab(int idx, String label) {
    final sel = _forgeTab == idx;
    return GestureDetector(
      onTap: () => setState(() => _forgeTab = idx),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: sel ? OrnateTheme.goldMid : Colors.black.withValues(alpha: 0.4),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: OrnateTheme.goldMid.withValues(alpha: 0.5)),
        ),
        child: Text(label, style: TextStyle(color: sel ? Colors.black : Colors.white70, fontSize: 11, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _fusionSlotCard({required String title, required String subtitle, required IconData icon, required Color color, bool isCenter = false}) {
    return Container(
      width: isCenter ? 150 : 115,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: OrnateTheme.obsidianDark,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: isCenter ? OrnateTheme.goldMid : color.withValues(alpha: 0.7), width: isCenter ? 2.5 : 1.5),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: isCenter ? 32 : 24),
          const SizedBox(height: 4),
          Text(title, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 10.5)),
          Text(subtitle, style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _gemSocket(ElementRune rune, bool active, VoidCallback onTap) {
    final col = elementRuneColor(rune);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: OrnateTheme.obsidianDark,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: active ? OrnateTheme.goldMid : Colors.white24, width: 2),
        ),
        child: Icon(Icons.hexagon_rounded, color: active ? col : col.withValues(alpha: 0.4), size: 20),
      ),
    );
  }

  Widget _tag(String text, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(4), border: Border.all(color: color)),
        child: Text(text, style: TextStyle(color: color, fontSize: 8.5, fontWeight: FontWeight.w900)),
      );

  String _hybridPortraitPath(String title) {
    if (title.contains('Nişancı')) return 'assets/images/hybrid_archer.jpg';
    if (title.contains('Hiçlik')) return 'assets/images/hybrid_void.jpg';
    if (title.contains('Kan')) return 'assets/images/hybrid_blood.jpg';
    return 'assets/images/hybrid_chaos.jpg';
  }

  Widget _miniBtn(String label, VoidCallback? onTap, Color color) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
          decoration: BoxDecoration(color: onTap == null ? Colors.white10 : color.withValues(alpha: 0.25), borderRadius: BorderRadius.circular(5), border: Border.all(color: onTap == null ? Colors.white12 : color)),
          child: Text(label, style: TextStyle(color: onTap == null ? Colors.white24 : Colors.white, fontSize: 9.5, fontWeight: FontWeight.bold)),
        ),
      );
}

class _KaderWheelPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2;
    const colors = [Color(0xFF94A3B8), Color(0xFF38BDF8), Color(0xFFA855F7), Color(0xFFF59E0B)];
    for (int i = 0; i < 8; i++) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: r),
        i * pi / 4,
        pi / 4,
        true,
        Paint()..color = colors[i % 4].withValues(alpha: 0.75),
      );
    }
    canvas.drawCircle(center, r, Paint()..style = PaintingStyle.stroke..strokeWidth = 3..color = OrnateTheme.goldMid);
    canvas.drawCircle(center, 10, Paint()..color = OrnateTheme.obsidianDark);
  }

  @override
  bool shouldRepaint(covariant _KaderWheelPainter oldDelegate) => false;
}

class _TownJoystick extends StatefulWidget {
  final Color color;
  final ValueChanged<Vector2> onChanged;
  const _TownJoystick({required this.color, required this.onChanged});

  @override
  State<_TownJoystick> createState() => _TownJoystickState();
}

class _TownJoystickState extends State<_TownJoystick> {
  Offset _knob = Offset.zero;
  static const double _maxR = 30;

  void _update(Offset local) {
    final delta = local - const Offset(44, 44);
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
        width: 88,
        height: 88,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: OrnateTheme.obsidianDark.withValues(alpha: 0.55),
          border: Border.all(color: OrnateTheme.goldMid.withValues(alpha: 0.65), width: 2),
        ),
        child: Center(
          child: Transform.translate(
            offset: _knob,
            child: Container(
              width: 34,
              height: 34,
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
