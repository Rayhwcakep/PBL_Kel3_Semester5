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
              Text(
                'Regenerate',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.labelLg(color: AppColors.sage),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          const OverlineLabel('Playing Style'),
          const SizedBox(height: 4),
          Text(
            '${player.position} ${player.foot.toLowerCase()}-footed yang bermain '
            'dengan skor ${player.radarValue(_topFeature(player)).toStringAsFixed(0)} '
            'pada ${_topFeature(player).label.toLowerCase()}. Cocok untuk sistem '
            'yang mengandalkan transisi cepat dan penguasaan bola di sepertiga akhir.',
            style: AppTypography.bodySm(color: AppColors.sage),
          ),
          const SizedBox(height: AppSpacing.md),
          const OverlineLabel('Key Strengths'),
          const SizedBox(height: 6),
          for (final item in strengths)
            _BulletRow(text: item, icon: Icons.trending_up),
          const SizedBox(height: AppSpacing.md),
          const OverlineLabel('Areas for Development'),
          const SizedBox(height: 6),
          for (final item in weaknesses)
            _BulletRow(text: item, icon: Icons.construction_outlined),
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.lime,
              borderRadius: AppRadius.controlBorder,
            ),
            child: Row(
              children: [
                Icon(
                  Icons.verified_outlined,
                  size: 18,
                  color: AppColors.onAccent,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'RECRUITMENT VERDICT — Recommended, Tier I profile',
                    style: AppTypography.labelLg(color: AppColors.onAccent),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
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
    return sorted
        .take(3)
        .map(
          (f) =>
              '${f.label} (skor ${player.radarValue(f).toStringAsFixed(0)}): ${f.description}.',
        )
        .toList();
  }

  static List<String> _weaknesses(Player player) {
    final sorted = [...player.radarAxes]
      ..sort((a, b) => player.radarValue(a).compareTo(player.radarValue(b)));
    return sorted
        .take(2)
        .map(
          (f) =>
              '${f.label} (skor ${player.radarValue(f).toStringAsFixed(0)}): perlu peningkatan ${f.description.toLowerCase()}.',
        )
        .toList();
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
              child: Text('Similar Players', style: AppTypography.headlineMd()),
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
                      'Memuat penjelasan...',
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
