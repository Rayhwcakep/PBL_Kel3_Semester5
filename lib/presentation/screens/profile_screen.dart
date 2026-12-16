import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../state/player_provider.dart';
import '../../state/shortlist_provider.dart';
import '../widgets/app_bars.dart';
import '../widgets/scout_card.dart';
import '../widgets/section_header.dart';

/// Halaman Profile — identitas scout, ringkasan aktivitas, dan tentang aplikasi.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, this.embedded = true});

  /// True bila tampil sebagai tab dalam MainShell (tanpa AppBar back).
  final bool embedded;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  void initState() {
    super.initState();
    // Total pemain diambil dari `/meta/summary`, bukan dari halaman daftar yang
    // sudah termuat (halaman pertama saja berisi 300 baris).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final players = context.read<PlayerProvider>();
      if (players.summary == null) players.loadSummary();
    });
  }

  @override
  Widget build(BuildContext context) {
    final shortlist = context.watch<ShortlistProvider>();
    final players = context.watch<PlayerProvider>();
    final summary = players.summary;
    final totalPlayers = (summary?.totalPlayers ?? 0) > 0
        ? summary!.totalPlayers
        : players.players.length;
    final leagueCount = (summary?.leagueCount ?? 0) > 0
        ? summary!.leagueCount
        : players.leagues.length;

    return Scaffold(
      backgroundColor: widget.embedded ? Colors.transparent : AppColors.canvas,
      appBar: widget.embedded
          ? null
          : AppBar(
              leading: IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
      body: SafeArea(
        top: widget.embedded,
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.only(bottom: AppSpacing.navClearance),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.margin,
                AppSpacing.md,
                AppSpacing.margin,
                AppSpacing.md,
              ),
              child: const ScreenHeader(title: 'Profil'),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.margin,
              ),
              child: _ProfileHero(shortlistCount: shortlist.count),
            ),
            const SizedBox(height: AppSpacing.md),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.margin,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _StatTile(
                      label: 'Pemain',
                      value: '$totalPlayers',
                      caption: 'Total',
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: _StatTile(
                      label: 'Pantauan',
                      value: '${shortlist.count}',
                      caption: 'Dipantau',
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: _StatTile(
                      label: 'Liga',
                      value: '$leagueCount',
                      caption: 'Musim 25/26',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.margin,
              ),
              child: const _AboutCard(),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileHero extends StatelessWidget {
  const _ProfileHero({required this.shortlistCount});

  final int shortlistCount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.forest,
        borderRadius: AppRadius.cardBorder,
        boxShadow: AppColors.cardShadow,
      ),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.lime,
              shape: BoxShape.circle,
            ),
            child: Text(
              'SC',
              style: AppTypography.headlineMd(color: AppColors.onAccent),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Kepala Pencari Bakat',
                  style: AppTypography.overline(color: AppColors.onForestMuted),
                ),
                Text(
                  'Analis Scoutify',
                  style: AppTypography.headlineMd(color: AppColors.onForest),
                ),
                const SizedBox(height: 4),
                Text(
                  '$shortlistCount pemain dalam daftar pantauan',
                  style: AppTypography.bodySm(color: AppColors.onForestMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.caption,
  });

  final String label;
  final String value;
  final String caption;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.controlBorder,
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label.toUpperCase(), style: AppTypography.overline()),
          const SizedBox(height: 4),
          Text(value, style: AppTypography.statMd()),
          Text(caption, style: AppTypography.bodySm(color: AppColors.sageSoft)),
        ],
      ),
    );
  }
}

class _AboutCard extends StatelessWidget {
  const _AboutCard();

  @override
  Widget build(BuildContext context) {
    return ScoutCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(title: 'Tentang'),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Scoutify adalah aplikasi pencarian bakat pemain berbasis '
            'pembelajaran mesin. Pemain paling mirip ditemukan melalui '
            'pencocokan vektor fitur, dan setiap rekomendasi dijelaskan '
            'atribut mana yang paling berpengaruh.',
            style: AppTypography.bodySm(color: AppColors.sage),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              const BrandMark(size: 28),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'PBL Kelompok 4 · Semester 5',
                  style: AppTypography.labelMd(color: AppColors.sageSoft),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
