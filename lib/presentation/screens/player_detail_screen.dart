import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../data/models/feature_contribution.dart';
import '../../data/models/player.dart';
import '../../data/models/player_feature.dart';
import '../../data/models/scouting_result.dart';
import '../../data/repositories/scouting_repository.dart';
import '../../state/compare_provider.dart';
import '../../state/player_provider.dart';
import '../../state/shortlist_provider.dart';
import '../widgets/chips.dart';
import '../widgets/match_score_badge.dart';
import '../widgets/pill_button.dart';
import '../widgets/player_avatar.dart';
import '../widgets/radar_chart.dart';
import '../widgets/scout_card.dart';
import '../widgets/section_header.dart';
import '../widgets/shap_contribution_chart.dart';
import 'best_fit_screen.dart';
import 'player_insight_screen.dart';
import 'player_picker_screen.dart';

/// Halaman detail pemain (Player Dossier).
class PlayerDetailScreen extends StatelessWidget {
  const PlayerDetailScreen({
    super.key,
    required this.player,
    this.result,
    this.repository,
  });

  final Player player;

  /// Hasil pencarian (opsional) yang membawa penjelasan SHAP.
  final ScoutingResult? result;

  /// Opsional agar grafik SHAP mudah diuji dengan layanan tiruan.
  final ScoutingRepository? repository;

  @override
  Widget build(BuildContext context) {
    final shortlist = context.watch<ShortlistProvider>();
    final isShortlisted = shortlist.contains(player.id);

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text('Player Dossier', style: AppTypography.headlineMd()),
        actions: const [
          CircleIconButton(icon: Icons.ios_share, size: 38, showBorder: false),
          SizedBox(width: AppSpacing.sm),
          CircleIconButton(icon: Icons.more_horiz, size: 38, showBorder: false),
          SizedBox(width: AppSpacing.md),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.margin,
          0,
          AppSpacing.margin,
          AppSpacing.lg,
        ),
        children: [
          _DossierHero(player: player),
          const SizedBox(height: AppSpacing.md),
          _ValuationCard(player: player),
          const SizedBox(height: AppSpacing.md),
          _ProfileRadarCard(player: player),
          const SizedBox(height: AppSpacing.md),
          _InsightEntryCard(player: player),
          const SizedBox(height: AppSpacing.md),
          _BestFitEntryCard(player: player),
          const SizedBox(height: AppSpacing.md),
          _SeasonStatsCard(player: player),
          _WhyPlayerSection(
            player: player,
            result: result,
            repository: repository,
          ),
          const SizedBox(height: AppSpacing.md),
          _AiDossierCard(player: player),
          const SizedBox(height: AppSpacing.lg),
          _SimilarSection(player: player),
        ],
      ),
      bottomNavigationBar: Container(
        color: AppColors.canvas,
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.margin,
          AppSpacing.sm,
          AppSpacing.margin,
          AppSpacing.md,
        ),
        child: SafeArea(
          top: false,
          child: Row(
            children: [
              Expanded(
                child: Material(
                  color: AppColors.forest,
                  borderRadius: AppRadius.pillBorder,
                  child: InkWell(
                    onTap: () => shortlist.toggle(player),
                    borderRadius: AppRadius.pillBorder,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            isShortlisted
                                ? Icons.bookmark
                                : Icons.bookmark_border,
                            size: 19,
                            color: AppColors.lime,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Flexible(
                            child: Text(
                              isShortlisted
                                  ? 'Tersimpan di Shortlist'
                                  : 'Add to Shortlist',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.titleMd(
                                color: AppColors.lime,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              CircleIconButton(
                icon: Icons.favorite_border,
                size: 52,
                onPressed: () {
                  context.read<CompareProvider>().add(player);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('${player.name} ditambahkan ke Compare'),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DossierHero extends StatelessWidget {
  const _DossierHero({required this.player});

  final Player player;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.forest,
        borderRadius: AppRadius.cardBorder,
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        children: [
          PlayerAvatar(player: player, size: 84, showVerified: true),
          const SizedBox(height: AppSpacing.md),
          Text(
            player.name,
            textAlign: TextAlign.center,
            style: AppTypography.displayLg(
              color: AppColors.onForest,
            ).copyWith(fontSize: 32, height: 1.1),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  '${player.club} · ${player.league}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodyMd(color: AppColors.onForestMuted),
                ),
              ),
              if (player.positionShort.isNotEmpty) ...[
                const SizedBox(width: AppSpacing.sm),
                MetricBadge(label: player.position),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              _HeroChip(label: 'Umur ${player.age}'),
              if (player.nationality.isNotEmpty)
                _HeroChip(label: player.nationality),
              _HeroChip(label: 'Foot: ${player.foot}'),
              if (player.height > 0)
                _HeroChip(label: 'Tinggi ${player.height}cm'),
              if (player.contractUntil.isNotEmpty)
                _HeroChip(label: 'Kontrak ${player.contractUntil}'),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroChip extends StatelessWidget {
  const _HeroChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.onForest.withValues(alpha: 0.12),
        borderRadius: AppRadius.pillBorder,
      ),
      child: Text(
        label,
        style: AppTypography.labelMd(color: AppColors.onForest),
      ),
    );
  }
}

class _ValuationCard extends StatelessWidget {
  const _ValuationCard({required this.player});

  final Player player;

  @override
  Widget build(BuildContext context) {
    return ScoutCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const OverlineLabel('Estimated Valuation'),
                const SizedBox(height: 4),
                Text(
                  player.marketValueLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.statXl(),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.lime,
                    borderRadius: AppRadius.pillBorder,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.trending_up,
                        size: 13,
                        color: AppColors.onAccent,
                      ),
                      const SizedBox(width: 3),
                      Flexible(
                        child: Text(
                          '${player.trendLabel} in 12m',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.labelMd(
                            color: AppColors.onAccent,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'World Rank #1 (U21)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodySm(color: AppColors.sageSoft),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileRadarCard extends StatelessWidget {
  const _ProfileRadarCard({required this.player});

  final Player player;

  @override
  Widget build(BuildContext context) {
    return ScoutCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Player Profile', style: AppTypography.headlineMd()),
                    Text(
                      'Percentile vs Top 5 League ${player.position}',
                      style: AppTypography.bodySm(color: AppColors.sageSoft),
                    ),
                  ],
                ),
              ),
              Column(
                children: [
                  const OverlineLabel('Tier'),
                  Text('S', style: AppTypography.statMd()),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Center(
            child: RadarChart(
              axisLabels: player.radarLabels,
              size: 280,
              interactive: true,
              series: [
                RadarSeries(
                  label: player.name,
                  values: player.radarValues,
                  fillColor: AppColors.playerAFill,
                  strokeColor: AppColors.playerA,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Material(
            color: AppColors.surfaceLow,
            borderRadius: AppRadius.pillBorder,
            child: InkWell(
              onTap: () => _compare(context, player),
              borderRadius: AppRadius.pillBorder,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 13),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.compare_arrows,
                      size: 18,
                      color: AppColors.accentInk,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Flexible(
                      child: Text(
                        'Compare with another player',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.labelLg(
                          color: AppColors.accentInk,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _compare(BuildContext context, Player player) async {
    final compare = context.read<CompareProvider>();
    compare.add(player);
    final other = await Navigator.of(context).push<Player>(
      MaterialPageRoute(
        builder: (_) => const PlayerPickerScreen(
          title: 'Bandingkan Dengan',
          subtitle: 'Pilih pemain pembanding',
        ),
      ),
    );
    if (other != null) compare.add(other);
  }
}

class _InsightEntryCard extends StatelessWidget {
  const _InsightEntryCard({required this.player});

  final Player player;

  @override
  Widget build(BuildContext context) {
    return ScoutCard(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => PlayerInsightScreen(player: player)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.forest,
              borderRadius: AppRadius.controlBorder,
            ),
            child: Icon(
              Icons.psychology_outlined,
              size: 23,
              color: AppColors.lime,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Kenapa nilai pasarnya segini', style: AppTypography.titleLg()),
                const SizedBox(height: 2),
                Text(
                  'Kelebihan, kekurangan, dan konteks nilai pasar',
                  style: AppTypography.bodySm(color: AppColors.sageSoft),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right, size: 22, color: AppColors.sageSoft),
        ],
      ),
    );
  }
}

class _BestFitEntryCard extends StatelessWidget {
  const _BestFitEntryCard({required this.player});

  final Player player;

  @override
  Widget build(BuildContext context) {
    return ScoutCard(
      onTap: () => Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => BestFitScreen(player: player))),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.forest,
              borderRadius: AppRadius.controlBorder,
            ),
            child: Icon(
              Icons.swap_horiz_rounded,
              size: 23,
              color: AppColors.lime,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Cari Pengganti (Best Fit)',
                  style: AppTypography.titleLg(),
                ),
                const SizedBox(height: 2),
                Text(
                  'Kandidat yang menutup kekurangan tanpa membuang kelebihan',
                  style: AppTypography.bodySm(color: AppColors.sageSoft),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right, size: 22, color: AppColors.sageSoft),
        ],
      ),
    );
  }
}

class _SeasonStatsCard extends StatelessWidget {
  const _SeasonStatsCard({required this.player});

  final Player player;

  @override
  Widget build(BuildContext context) {
    final m = player.metrics;
    final tiles = <(String, String, String)>[
      ('Goals', m.goals.toStringAsFixed(2), _topLabel(PlayerFeature.npgP90)),
      (
        'Assists',
        m.assists.toStringAsFixed(2),
        _topLabel(PlayerFeature.astP90),
      ),
      ('Shots', m.shots.toStringAsFixed(2), _topLabel(PlayerFeature.shP90)),
      (
        'On Target',
        m.onTarget.toStringAsFixed(2),
        _topLabel(PlayerFeature.sotP90),
      ),
    ];

    return ScoutCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            title: 'Season Stats',
            trailing: OverlineLabel('Per 90 Mins'),
          ),
          const SizedBox(height: AppSpacing.md),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: AppSpacing.sm,
            crossAxisSpacing: AppSpacing.sm,
            childAspectRatio: 1.45,
            children: [
              for (final tile in tiles)
                _StatTile(label: tile.$1, value: tile.$2, badge: tile.$3),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: 12,
            ),
            decoration: BoxDecoration(
              color: AppColors.surfaceLow,
              borderRadius: AppRadius.controlBorder,
            ),
            child: Row(
              children: [
                Icon(Icons.schedule, size: 17, color: AppColors.sage),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: 'Minutes Played: ',
                          style: AppTypography.bodySm(),
                        ),
                        TextSpan(
                          text: '${player.minutesPlayed} min',
                          style: AppTypography.titleMd().copyWith(fontSize: 14),
                        ),
                      ],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (player.matches > 0) ...[
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    '${player.matches} matches',
                    style: AppTypography.titleMd().copyWith(fontSize: 14),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Label "Top N%" dari persentil asli. Persentil tinggi berarti peringkat
  /// atas, jadi N = 100 - persentil. Bila data persentil tidak tersedia,
  /// tampilkan tanda hubung agar tidak mengarang angka.
  String _topLabel(PlayerFeature feature) {
    if (!player.percentiles.containsKey(feature)) return '—';
    final percentile = player.percentile(feature).clamp(0, 100).toDouble();
    final top = (100 - percentile).round().clamp(1, 100);
    return 'Top $top%';
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.badge,
  });

  final String label;
  final String value;
  final String badge;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceLow,
        borderRadius: AppRadius.controlBorder,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.bodySm(color: AppColors.sageSoft),
          ),
          Text(value, style: AppTypography.statMd()),
          MetricBadge(label: badge),
        ],
      ),
    );
  }
}

class _AiDossierCard extends StatelessWidget {
  const _AiDossierCard({required this.player});

  final Player player;

  @override
  Widget build(BuildContext context) {
    final strengths = _strengths(player);
    final weaknesses = _weaknesses(player);
    final recommended = _isRecommended(player);
    final verdict = recommended
        ? 'Layak direkrut'
        : 'Perlu dipertimbangkan lagi';
    final verdictBackground = recommended
        ? AppColors.lime
        : AppColors.surfaceLow;
    final verdictForeground = recommended ? AppColors.onAccent : AppColors.ink;

    return ScoutCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.auto_awesome, size: 18, color: AppColors.accentInk),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Catatan Scout',
                  style: AppTypography.headlineMd(),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          const _DossierSectionLabel('Gaya main'),
          const SizedBox(height: 4),
          Text(
            _playingStyle(player),
            style: AppTypography.bodySm(color: AppColors.sage),
          ),
          const SizedBox(height: AppSpacing.md),
          const _DossierSectionLabel('Kelebihan'),
          const SizedBox(height: 6),
          for (final item in strengths)
            _BulletRow(text: item, icon: Icons.trending_up),
          const SizedBox(height: AppSpacing.md),
          const _DossierSectionLabel('Yang perlu dilatih'),
          const SizedBox(height: 6),
          for (final item in weaknesses)
            _BulletRow(text: item, icon: Icons.construction_outlined),
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: verdictBackground,
              borderRadius: AppRadius.controlBorder,
            ),
            child: Row(
              children: [
                Icon(
                  recommended ? Icons.verified_outlined : Icons.help_outline,
                  size: 18,
                  color: verdictForeground,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    verdict,
                    style: AppTypography.labelLg(color: verdictForeground),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static bool _isRecommended(Player player) => player.overall >= 60;

  static String _playingStyle(Player player) {
    final top = _topFeature(player);
    return '${_subject(player)}. '
        'Paling kuat ${_topClause(top)}. '
        '${_tacticSentence(player)}';
  }

  static String _subject(Player player) {
    final base = _positionName(player);
    final lower = base.toLowerCase();
    if (lower.contains('kanan') || lower.contains('kiri')) return base;

    final foot = _footName(player.foot);
    if (foot.isEmpty) return base;
    if (foot == 'dua kaki') return '$base dengan dua kaki';
    if (_positionGroup(player) == 'FW') return '$base $foot';
    return '$base berkaki $foot';
  }

  static String _positionGroup(Player player) {
    if (player.positionGroup.isNotEmpty) return player.positionGroup;
    return switch (player.archetype) {
      'GK' => 'GK',
      'CB' || 'FB' => 'DF',
      'DM' || 'CM' || 'AM' => 'MF',
      _ => 'FW',
    };
  }

  static String _positionName(Player player) {
    final raw = player.position.trim();
    final p = raw.toLowerCase();
    if (p.contains('goalkeeper') || p == 'keeper' || p == 'gk') {
      return 'Kiper';
    }
    if (p.contains('right winger') || p == 'rw') return 'Sayap kanan';
    if (p.contains('left winger') || p == 'lw') return 'Sayap kiri';
    if (p.contains('right wing-back') || p.contains('right back')) {
      return 'Bek kanan';
    }
    if (p.contains('left wing-back') || p.contains('left back')) {
      return 'Bek kiri';
    }
    if (p.contains('centre-back') ||
        p.contains('centre back') ||
        p.contains('center-back') ||
        p.contains('center back')) {
      return 'Bek tengah';
    }
    if (p.contains('defensive midfielder') || p == 'dm') {
      return 'Gelandang bertahan';
    }
    if (p.contains('attacking midfielder') || p == 'am') {
      return 'Gelandang serang';
    }
    if (p.contains('midfielder') || p == 'cm') return 'Gelandang tengah';
    if (p.contains('striker') || p.contains('forward') || p == 'st') {
      return 'Striker';
    }
    if (p.contains('winger') || p == 'w') return 'Pemain sayap';
    if (raw.isNotEmpty && raw != '-') return raw;

    return switch (player.archetype) {
      'GK' => 'Kiper',
      'CB' => 'Bek tengah',
      'FB' => 'Bek sayap',
      'DM' => 'Gelandang bertahan',
      'CM' => 'Gelandang tengah',
      'AM' => 'Gelandang serang',
      'W' => 'Pemain sayap',
      _ => 'Pemain',
    };
  }

  static String _footName(String foot) {
    return switch (foot.trim().toLowerCase()) {
      'right' => 'kanan',
      'left' => 'kiri',
      'both' => 'dua kaki',
      _ => '',
    };
  }

  static String _tacticSentence(Player player) {
    return switch (_positionGroup(player)) {
      'GK' => 'Cocok untuk tim yang membangun serangan dari belakang.',
      'DF' =>
        'Cocok untuk tim yang rapat di belakang dan cepat memulai serangan.',
      'MF' => 'Cocok untuk tim yang main cepat dan menguasai tengah.',
      _ => 'Cocok untuk tim yang main cepat dan menyerang lewat sayap.',
    };
  }

  static PlayerFeature _topFeature(Player player) {
    var best = player.radarAxes.first;
    for (final feature in player.radarAxes) {
      if (player.radarValue(feature) > player.radarValue(best)) best = feature;
    }
    return best;
  }

  static List<String> _strengths(Player player) {
    final sorted = [...player.radarAxes]
      ..sort((a, b) => player.radarValue(b).compareTo(player.radarValue(a)));
    return sorted.take(3).map(_strengthSentence).toList();
  }

  static List<String> _weaknesses(Player player) {
    final sorted = [...player.radarAxes]
      ..sort((a, b) => player.radarValue(a).compareTo(player.radarValue(b)));
    return sorted.take(2).map(_weaknessSentence).toList();
  }

  static String _topClause(PlayerFeature feature) {
    return switch (feature) {
      PlayerFeature.npgP90 => 'mencetak gol dari dalam kotak tanpa penalti',
      PlayerFeature.astP90 => 'memberi umpan terakhir untuk rekan setim',
      PlayerFeature.shP90 => 'melepas tembakan ke arah gawang',
      PlayerFeature.sotP90 => 'mengarahkan tembakan tepat sasaran',
      PlayerFeature.crsP90 => 'mengirim umpan silang dari sisi lapangan',
      PlayerFeature.intP90 => 'memotong umpan lawan di tengah',
      PlayerFeature.tklwP90 => 'merebut bola dengan tekel bersih',
      PlayerFeature.flsP90 => 'bermain disiplin tanpa banyak melanggar',
      PlayerFeature.fldP90 => 'menggiring bola sampai dilanggar lawan',
      PlayerFeature.offP90 => 'menjaga garis agar tidak terjebak offside',
      PlayerFeature.savePct => 'menyelamatkan tembakan ke gawang',
      PlayerFeature.gaP90 => 'menjaga gawang agar tidak kebobolan',
      PlayerFeature.csPct => 'menjaga gawang tetap tanpa kebobolan',
      PlayerFeature.savesP90 => 'melakukan penyelamatan di bawah mistar',
      PlayerFeature.sotaP90 => 'menghadapi tembakan lawan dengan tenang',
    };
  }

  static String _strengthSentence(PlayerFeature feature) {
    return switch (feature) {
      PlayerFeature.npgP90 =>
        'Rajin mencetak gol dari dalam kotak tanpa penalti.',
      PlayerFeature.astP90 => 'Rajin memberi umpan terakhir untuk rekan setim.',
      PlayerFeature.shP90 => 'Rajin menembak ke arah gawang.',
      PlayerFeature.sotP90 => 'Tembakannya sering tepat sasaran.',
      PlayerFeature.crsP90 => 'Rajin mengirim umpan silang dari sisi lapangan.',
      PlayerFeature.intP90 => 'Rajin memotong umpan lawan di tengah.',
      PlayerFeature.tklwP90 => 'Rajin merebut bola dengan tekel bersih.',
      PlayerFeature.flsP90 => 'Bermain disiplin dan jarang melanggar lawan.',
      PlayerFeature.fldP90 => 'Sering mendapat pelanggaran saat membawa bola.',
      PlayerFeature.offP90 =>
        'Pandai menjaga garis agar tidak terjebak offside.',
      PlayerFeature.savePct => 'Rajin menyelamatkan tembakan ke gawang.',
      PlayerFeature.gaP90 => 'Gawangnya jarang kebobolan.',
      PlayerFeature.csPct => 'Sering menyelesaikan laga tanpa kebobolan.',
      PlayerFeature.savesP90 => 'Rajin melakukan penyelamatan di bawah mistar.',
      PlayerFeature.sotaP90 => 'Tetap tenang saat menghadapi tembakan lawan.',
    };
  }

  static String _weaknessSentence(PlayerFeature feature) {
    return switch (feature) {
      PlayerFeature.npgP90 =>
        'Masih jarang mencetak gol, perlu lebih sering masuk kotak.',
      PlayerFeature.astP90 =>
        'Jarang memberi assist, perlu lebih aktif membuka ruang.',
      PlayerFeature.shP90 =>
        'Kurang rajin menembak, perlu lebih berani melepas tembakan.',
      PlayerFeature.sotP90 =>
        'Tembakan belum tepat sasaran, perlu latihan akurasi.',
      PlayerFeature.crsP90 =>
        'Umpan silang masih jarang, perlu dilatih dari sisi lapangan.',
      PlayerFeature.intP90 =>
        'Jarang memotong umpan, perlu lebih cepat membaca arah bola.',
      PlayerFeature.tklwP90 =>
        'Tekel belum banyak berhasil, perlu latihan merebut bola.',
      PlayerFeature.flsP90 =>
        'Terlalu sering melanggar, perlu lebih tenang dalam bertahan.',
      PlayerFeature.fldP90 =>
        'Jarang mendapat pelanggaran, perlu lebih berani membawa bola.',
      PlayerFeature.offP90 =>
        'Sering terjebak offside, perlu dilatih menjaga garis.',
      PlayerFeature.savePct =>
        'Persentase penyelamatan masih rendah, perlu latihan refleks.',
      PlayerFeature.gaP90 =>
        'Terlalu sering kebobolan, perlu memperbaiki posisi.',
      PlayerFeature.csPct =>
        'Masih jarang finis tanpa kebobolan, perlu lebih rapat menjaga gawang.',
      PlayerFeature.savesP90 =>
        'Jarang melakukan penyelamatan, perlu lebih sigap.',
      PlayerFeature.sotaP90 => 'Perlu lebih siap menghadapi tembakan lawan.',
    };
  }
}

class _DossierSectionLabel extends StatelessWidget {
  const _DossierSectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(text, style: AppTypography.labelLg(color: AppColors.sage));
  }
}

class _BulletRow extends StatelessWidget {
  const _BulletRow({required this.text, required this.icon});

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: AppColors.sage),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.bodySm(color: AppColors.sage),
            ),
          ),
        ],
      ),
    );
  }
}

class _SimilarSection extends StatelessWidget {
  const _SimilarSection({required this.player});

  final Player player;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PlayerProvider>();
    final peers = provider.players
        .where(
          (p) => p.id != player.id && p.positionGroup == player.positionGroup,
        )
        .take(2)
        .toList();

    if (peers.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text('Pemain Mirip', style: AppTypography.headlineMd()),
            ),
            const SizedBox(width: AppSpacing.sm),
            Flexible(
              child: Text(
                'Kemiripan dengan profil ini',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodySm(),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        SizedBox(
          height: 176,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: peers.length,
            separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
            itemBuilder: (context, index) {
              final peer = peers[index];
              return _SimilarCard(player: peer);
            },
          ),
        ),
      ],
    );
  }
}

class _SimilarCard extends StatelessWidget {
  const _SimilarCard({required this.player});

  final Player player;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 176,
      child: ScoutCard(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => PlayerDetailScreen(player: player)),
        ),
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                PlayerAvatar(player: player, size: 46),
                const Spacer(),
                MatchScoreBadge(similarity: player.overall, size: 42),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              player.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.titleMd().copyWith(fontSize: 14),
            ),
            Text(
              player.club,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.bodySm(color: AppColors.sageSoft),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Text(
                  '${player.age}yrs',
                  style: AppTypography.bodySm(color: AppColors.sage),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    player.marketValueLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.titleMd().copyWith(fontSize: 13),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

typedef _WhyPlayerData = ({List<FeatureContribution> rows, bool fromExplain});

/// Bagian "Mengapa Pemain Ini?".
///
/// Bila hasil pencarian membawa kontribusi SHAP, data itu yang dipakai.
/// Bila tidak (mis. mode API atau dibuka dari Dashboard/Shortlist), layar
/// mengambil penjelasan dari `GET /players/{id}/explain` agar grafik tetap
/// tampil dengan data asli.
class _WhyPlayerSection extends StatefulWidget {
  const _WhyPlayerSection({required this.player, this.result, this.repository});

  final Player player;
  final ScoutingResult? result;
  final ScoutingRepository? repository;

  @override
  State<_WhyPlayerSection> createState() => _WhyPlayerSectionState();
}

class _WhyPlayerSectionState extends State<_WhyPlayerSection> {
  late final ScoutingRepository _repository;
  late Future<_WhyPlayerData> _future;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? ScoutingRepository();
    _future = _load();
  }

  @override
  void didUpdateWidget(covariant _WhyPlayerSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.player.id != widget.player.id ||
        oldWidget.result != widget.result) {
      _future = _load();
    }
  }

  Future<_WhyPlayerData> _load() async {
    final existing =
        widget.result?.contributions ?? const <FeatureContribution>[];
    if (existing.isNotEmpty) {
      final rows = [...existing]
        ..sort((a, b) => b.magnitude.compareTo(a.magnitude));
      return (rows: rows, fromExplain: false);
    }

    final explain = await _repository.explain(widget.player.id);
    final rows = <FeatureContribution>[
      for (final row in [...explain.strengths, ...explain.weaknesses])
        FeatureContribution.fromExplain(row),
    ]..sort((a, b) => b.magnitude.compareTo(a.magnitude));
    return (rows: rows, fromExplain: true);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_WhyPlayerData>(
      future: _future,
      builder: (context, snapshot) {
        // Jangan mengganggu halaman bila penjelasan tidak tersedia.
        if (snapshot.hasError) return const SizedBox.shrink();

        if (snapshot.connectionState != ConnectionState.done) {
          return Padding(
            padding: const EdgeInsets.only(top: AppSpacing.md),
            child: ScoutCard(
              child: Row(
                children: [
                  Icon(
                    Icons.hourglass_empty,
                    size: 16,
                    color: AppColors.sageSoft,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Memuat penjelasan nilai pasar...',
                      style: AppTypography.bodySm(color: AppColors.sageSoft),
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        final data = snapshot.data;
        if (data == null || data.rows.isEmpty) return const SizedBox.shrink();

        return Padding(
          padding: const EdgeInsets.only(top: AppSpacing.md),
          child: ScoutCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionHeader(
                  title: 'Mengapa Pemain Ini?',
                  subtitle: data.fromExplain
                      ? 'Kontribusi tiap atribut terhadap nilai pasar'
                      : 'Kontribusi tiap atribut terhadap skor kecocokan',
                ),
                const SizedBox(height: AppSpacing.md),
                ShapContributionChart(contributions: data.rows),
              ],
            ),
          ),
        );
      },
    );
  }
}
