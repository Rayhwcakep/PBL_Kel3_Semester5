import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../data/models/player.dart';
import '../../state/player_provider.dart';
import '../../state/shortlist_provider.dart';
import '../../state/theme_provider.dart';
import '../widgets/app_bars.dart';
import '../widgets/chips.dart';
import '../widgets/mode_toggle.dart';
import '../widgets/pill_button.dart';
import '../widgets/player_cards.dart';
import '../widgets/player_avatar.dart';
import '../widgets/quick_action_card.dart';
import '../widgets/scout_card.dart';
import '../widgets/section_header.dart';
import 'compare_screen.dart';
import 'discover_screen.dart';
import 'player_detail_screen.dart';
import 'player_picker_screen.dart';
import 'profile_screen.dart';
import 'shortlist_screen.dart';

/// Beranda Scoutify: ringkasan, aksi cepat, dan sorotan pemain.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with SingleTickerProviderStateMixin {
  String _positionGroup = 'FW';
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  late final AnimationController _intro;

  @override
  void initState() {
    super.initState();
    _intro = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..forward();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<PlayerProvider>();
      if (provider.players.isEmpty) provider.loadPlayers();
      if (provider.summary == null) provider.loadSummary();
    });
  }

  @override
  void dispose() {
    _intro.dispose();
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  /// Menambah halaman pemain berikutnya saat pengguna mendekati dasar daftar.
  ///
  /// Daftar dimuat bertahap (300 pemain per halaman) supaya beranda tidak
  /// mengunduh seluruh dataset pada pembukaan pertama.
  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels < position.maxScrollExtent - 240) return;
    context.read<PlayerProvider>().loadMore();
  }

  Future<void> _refresh() async {
    final provider = context.read<PlayerProvider>();
    await Future.wait([provider.loadPlayers(), provider.loadSummary()]);
  }

  /// Membungkus bagian beranda dengan animasi muncul (fade + naik halus).
  Widget _reveal(Widget child, double start, double end) {
    final animation = CurvedAnimation(
      parent: _intro,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );
    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.035),
          end: Offset.zero,
        ).animate(animation),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final players = context.watch<PlayerProvider>();
    final shortlist = context.watch<ShortlistProvider>();
    final theme = context.watch<ThemeProvider>();

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: AppColors.accentInk,
          onRefresh: _refresh,
          child: ListView(
            controller: _scrollController,
            padding: const EdgeInsets.only(bottom: AppSpacing.navClearance),
            children: [
              _reveal(
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.margin,
                    AppSpacing.md,
                    AppSpacing.margin,
                    AppSpacing.md,
                  ),
                  child: CanvasBackground(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ScreenHeader(
                          title: 'Beranda',
                          brand: 'Scoutify',
                          actions: [
                            CircleIconButton(
                              icon: theme.isDark
                                  ? Icons.light_mode_outlined
                                  : Icons.dark_mode_outlined,
                              onPressed: () =>
                                  context.read<ThemeProvider>().toggle(),
                            ),
                            CircleIconButton(
                              icon: Icons.notifications_none,
                              onPressed: () => _showNotifications(
                                context,
                                shortlist.count,
                                players.lastLoadedAt,
                              ),
                            ),
                            _ProfileDot(
                              initials: 'SC',
                              onTap: () => _openProfile(context),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        const GreetingHeader(
                          greeting: 'Halo, Scout',
                          subtitle: 'Temukan rekrutan berikutnya',
                        ),
                        const SizedBox(height: AppSpacing.md),
                        SearchPill(
                          controller: _searchController,
                          hint: 'Cari pemain atau klub...',
                          onSubmitted: _submitSearch,
                          onFilterTap: () => _openTactic(context),
                        ),
                      ],
                    ),
                  ),
                ),
                0,
                0.45,
              ),
              _reveal(
                _SummaryRow(
                  players: players,
                  shortlistCount: shortlist.count,
                ),
                0.08,
                0.5,
              ),
              const SizedBox(height: AppSpacing.lg),
              _reveal(
                _QuickActions(
                  onTactic: () => _openTactic(context),
                  onSimilar: () => _openSimilar(context),
                  onCompare: () => _openCompare(context),
                ),
                0.2,
                0.66,
              ),
              const SizedBox(height: AppSpacing.lg),
              _reveal(_RisingValue(players: players.wonderkids), 0.3, 0.76),
              const SizedBox(height: AppSpacing.lg),
              _reveal(
                _TopPerformers(
                  players: players,
                  positionGroup: _positionGroup,
                  onGroupChanged: (value) =>
                      setState(() => _positionGroup = value),
                ),
                0.4,
                0.86,
              ),
              const SizedBox(height: AppSpacing.lg),
              _reveal(
                _ShortlistSummary(shortlist: shortlist.players),
                0.5,
                0.96,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openTactic(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const DiscoverScreen(
          embedded: false,
          initialMode: PlayerSearchMode.tactic,
        ),
      ),
    );
  }

  void _openSimilar(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const DiscoverScreen(embedded: false)),
    );
  }

  /// Mencari pemain atau klub dari kotak pencarian di Home.
  ///
  /// Hasil tampil di [PlayerPickerScreen]; mengetuk satu hasil membuka
  /// dossier pemain tersebut.
  Future<void> _submitSearch(String value) async {
    final query = value.trim();
    if (query.isEmpty) return;
    FocusScope.of(context).unfocus();

    final player = await Navigator.of(context).push<Player>(
      MaterialPageRoute(
        builder: (_) => PlayerPickerScreen(
          title: 'Hasil Pencarian',
          subtitle: 'Pemain atau klub yang cocok dengan "$query"',
          initialQuery: query,
        ),
      ),
    );
    if (player == null || !mounted) return;

    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => PlayerDetailScreen(player: player)),
    );
  }

  void _openCompare(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const CompareScreen(embedded: false)),
    );
  }

  void _openProfile(BuildContext context) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const ProfileScreen(embedded: false)));
  }

  void _showNotifications(
    BuildContext context,
    int shortlistCount,
    DateTime? lastLoadedAt,
  ) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surfaceLow,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.card),
        ),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Pemberitahuan', style: AppTypography.titleLg()),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              _buildNotificationItem(
                icon: Icons.bookmark_outline,
                title: 'Daftar Pantauan',
                subtitle: shortlistCount > 0
                    ? 'Shortlist kamu berisi $shortlistCount pemain.'
                    : 'Shortlist kamu masih kosong.',
              ),
              const SizedBox(height: AppSpacing.sm),
              _buildNotificationItem(
                icon: Icons.schedule,
                title: 'Data Pemain',
                subtitle: lastLoadedAt == null
                    ? 'Data belum dimuat.'
                    : 'Data terakhir dimuat: '
                          '${_formatLoadedAt(lastLoadedAt)}.',
              ),
            ],
          ),
        );
      },
    );
  }

  static String _formatLoadedAt(DateTime value) {
    final local = value.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$day/$month/${local.year} $hour.$minute';
  }

  Widget _buildNotificationItem({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.cardBorder,
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.accentInk, size: 22),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTypography.titleMd()),
                const SizedBox(height: 2),
                Text(
                  subtitle,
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

class _ProfileDot extends StatelessWidget {
  const _ProfileDot({required this.initials, this.onTap});

  final String initials;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.forest,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.canvas, width: 2),
        ),
        child: Text(
          initials,
          style: AppTypography.labelLg(color: AppColors.lime),
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.players, required this.shortlistCount});

  final PlayerProvider players;
  final int shortlistCount;

  @override
  Widget build(BuildContext context) {
    final summary = players.summary;
    // Angka diambil dari ringkasan backend, bukan dari jumlah pemain yang
    // sudah termuat, karena daftar dimuat bertahap per 300 pemain.
    final total = summary?.totalPlayers ?? players.players.length;
    final leagues = summary?.leagueCount ?? players.leagues.length;
    final season = summary?.season ?? '';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.margin),
      child: Row(
        children: [
          Expanded(
            child: SummaryMetricCard(
              label: 'Pemain',
              value: total == 0 ? '—' : _compact(total),
              caption: 'Dianalisis',
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: SummaryMetricCard(
              label: 'Liga',
              value: leagues == 0 ? '—' : '$leagues',
              caption: season.isEmpty ? 'Musim 25/26' : 'Musim $season',
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: SummaryMetricCard(
              label: 'Dipantau',
              value: '$shortlistCount',
              caption: 'Di Daftar Pantau',
            ),
          ),
        ],
      ),
    );
  }

  static String _compact(int value) {
    final text = value.toString();
    if (text.length <= 3) return text;
    final buffer = StringBuffer();
    for (var i = 0; i < text.length; i++) {
      if (i > 0 && (text.length - i) % 3 == 0) buffer.write(',');
      buffer.write(text[i]);
    }
    return buffer.toString();
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions({
    required this.onTactic,
    required this.onSimilar,
    required this.onCompare,
  });

  final VoidCallback onTactic;
  final VoidCallback onSimilar;
  final VoidCallback onCompare;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.margin),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Aksi Cepat',
            trailing: const MetricBadge(
              label: 'Berbasis Model',
              icon: Icons.auto_awesome,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          QuickActionCard(
            title: 'Cari Berdasarkan Taktik',
            subtitle: 'Cocokkan formasi dan peran',
            icon: Icons.format_shapes,
            hero: true,
            onTap: onTactic,
          ),
          const SizedBox(height: AppSpacing.sm),
          QuickActionCard(
            title: 'Cari Pemain Mirip',
            subtitle: 'Gaya main serupa',
            icon: Icons.hub_outlined,
            onTap: onSimilar,
          ),
          const SizedBox(height: AppSpacing.sm),
          QuickActionCard(
            title: 'Bandingkan Pemain',
            subtitle: 'Radar dan persentil',
            icon: Icons.compare_arrows,
            onTap: onCompare,
          ),
        ],
      ),
    );
  }
}

class _RisingValue extends StatelessWidget {
  const _RisingValue({required this.players});

  final List<Player> players;

  @override
  Widget build(BuildContext context) {
    if (players.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.margin),
          child: SectionHeader(
            title: 'Nilai Pasar Naik',
            trailing: const SoftChip('U21'),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        SizedBox(
          height: 206,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.margin),
            itemCount: players.length,
            separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
            itemBuilder: (context, index) {
              final player = players[index];
              return RisingValueCard(
                player: player,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => PlayerDetailScreen(player: player),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _TopPerformers extends StatelessWidget {
  const _TopPerformers({
    required this.players,
    required this.positionGroup,
    required this.onGroupChanged,
  });

  final PlayerProvider players;
  final String positionGroup;
  final ValueChanged<String> onGroupChanged;

  @override
  Widget build(BuildContext context) {
    final ranked = players.topPerformers(positionGroup: positionGroup);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.margin),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            title: 'Pemain Terbaik 2025/26',
            trailing: OverlineLabel('Rating 0-10'),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final group in const [
                ('FW', 'Depan'),
                ('MF', 'Tengah'),
                ('DF', 'Belakang'),
                ('GK', 'Kiper'),
              ])
                FilterChipPill(
                  label: group.$2,
                  selected: group.$1 == positionGroup,
                  onTap: () => onGroupChanged(group.$1),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          ScoutCard(
            child: ranked.isEmpty
                ? Text(
                    'Belum ada data pemain untuk posisi ini.',
                    style: AppTypography.bodySm(),
                  )
                : Column(
                    children: [
                      for (var i = 0; i < ranked.length; i++) ...[
                        if (i > 0) const Divider(height: 1),
                        RankingRow(
                          rank: i + 1,
                          player: ranked[i],
                          // Dua desimal supaya urutan puncak yang selisihnya tipis
                          // (mis. 9.14 vs 9.08) tidak tampil sebagai seri.
                          value: ranked[i].rating.toStringAsFixed(2),
                          valueLabel: 'Rating',
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  PlayerDetailScreen(player: ranked[i]),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _ShortlistSummary extends StatelessWidget {
  const _ShortlistSummary({required this.shortlist});

  final List<Player> shortlist;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.margin),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Daftar Pantauan',
            actionLabel: shortlist.isNotEmpty
                ? 'Lihat semua (${shortlist.length})'
                : null,
            onAction: shortlist.isNotEmpty
                ? () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const ShortlistScreen(),
                      ),
                    );
                  }
                : null,
          ),
          const SizedBox(height: AppSpacing.sm),
          if (shortlist.isEmpty)
            ScoutCard(
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.forest,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.bookmark_border,
                      color: AppColors.lime,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Shortlist masih kosong',
                          style: AppTypography.titleMd(),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Tandai pemain dari hasil pencarian untuk memantau mereka.',
                          style: AppTypography.bodySm(
                            color: AppColors.sageSoft,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            )
          else
            SizedBox(
              height: 114,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                clipBehavior: Clip.none,
                itemCount: shortlist.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(width: AppSpacing.sm),
                itemBuilder: (context, index) {
                  final player = shortlist[index];
                  return _ShortlistPlayerCard(player: player);
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _ShortlistPlayerCard extends StatefulWidget {
  const _ShortlistPlayerCard({required this.player});

  final Player player;

  @override
  State<_ShortlistPlayerCard> createState() => _ShortlistPlayerCardState();
}

class _ShortlistPlayerCardState extends State<_ShortlistPlayerCard> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final player = widget.player;

    return AnimatedScale(
      scale: _isPressed ? 0.96 : 1.0,
      duration: const Duration(milliseconds: 15),
      curve: Curves.easeOutQuad,
      child: Container(
        width: 215,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: AppRadius.cardBorder,
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: AppRadius.cardBorder,
          child: InkWell(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => PlayerDetailScreen(player: player),
                ),
              );
            },
            onTapDown: (_) => setState(() => _isPressed = true),
            onTapUp: (_) => setState(() => _isPressed = false),
            onTapCancel: () => setState(() => _isPressed = false),
            borderRadius: AppRadius.cardBorder,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      PlayerAvatar(player: player, size: 36),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              player.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.titleMd(),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${player.positionShort} · ${player.club}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.bodySm(
                                color: AppColors.sageSoft,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        player.marketValueLabel,
                        style: AppTypography.titleMd(color: AppColors.accentInk),
                      ),
                      TrendBadge(percent: player.trendPercent),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
