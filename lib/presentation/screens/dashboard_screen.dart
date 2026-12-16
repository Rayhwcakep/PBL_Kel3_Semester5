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
import '../widgets/loading_view.dart';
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
      if (!mounted) return;
      final provider = context.read<PlayerProvider>();
      if (provider.players.isEmpty) provider.loadPlayers();
      // Peringkat dihitung backend atas seluruh dataset, jadi diambil terpisah
      // dari halaman pertama daftar pemain.
      if (provider.wonderkids.isEmpty) provider.loadRanking();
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
    // Peringkat ikut dimuat ulang supaya angkanya tidak tertinggal dari daftar.
    await Future.wait([provider.loadPlayers(), provider.loadRanking()]);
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

    // Pemuatan pertama: belum ada data sama sekali. Selama ini daftar diganti
    // indikator loading agar pengguna tahu data sedang diambil.
    final firstLoad = players.isLoading && players.players.isEmpty;
    // Gagal memuat tanpa data lama: tampilkan pesan error, bukan daftar kosong.
    final failedWithoutData =
        players.error != null && players.players.isEmpty;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: AppColors.accentInk,
          onRefresh: _refresh,
          child: ListView(
            controller: _scrollController,
            // Tetap bisa digulir walau isinya pendek (mis. saat error) supaya
            // pull-to-refresh selalu bisa dipakai.
            physics: const AlwaysScrollableScrollPhysics(),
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
              const SizedBox(height: AppSpacing.lg),
              if (firstLoad)
                _reveal(
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
                    child: LoadingView(message: 'Memuat data pemain...'),
                  ),
                  0.2,
                  0.66,
                )
              else ...[
                if (players.error != null) ...[
                  _reveal(
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.margin,
                      ),
                      child: _DataErrorCard(
                        message: players.error!,
                        onRetry: () =>
                            context.read<PlayerProvider>().loadPlayers(),
                      ),
                    ),
                    0.2,
                    0.66,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ],
                _reveal(
                  _QuickActions(
                    onTactic: () => _openTactic(context),
                    onSimilar: () => _openSimilar(context),
                    onCompare: () => _openCompare(context),
                  ),
                  0.2,
                  0.66,
                ),
                if (!failedWithoutData) ...[
                  const SizedBox(height: AppSpacing.lg),
                  _reveal(
                    _WonderkidSection(
                      players: players.wonderkids,
                      loading: players.isRankingLoading,
                    ),
                    0.3,
                    0.76,
                  ),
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
              ],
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

/// Kartu pesan gagal memuat data pemain dengan tombol coba lagi.
class _DataErrorCard extends StatelessWidget {
  const _DataErrorCard({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return ScoutCard(
      borderColor: AppColors.error.withValues(alpha: 0.4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.cloud_off_rounded, color: AppColors.error, size: 22),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Gagal memuat data pemain',
                  style: AppTypography.titleMd(),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            message,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.bodySm(color: AppColors.sageSoft),
          ),
          const SizedBox(height: AppSpacing.md),
          Align(
            alignment: Alignment.centerLeft,
            child: SizedBox(
              width: 160,
              child: PillButton(
                label: 'Coba lagi',
                icon: Icons.refresh,
                variant: PillButtonVariant.secondary,
                height: 44,
                onPressed: onRetry,
              ),
            ),
          ),
        ],
      ),
    );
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
          const SectionHeader(title: 'Aksi Cepat'),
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

/// Kartu "Wonderkid": lima pemain muda (U-21) dengan rating tertinggi.
class _WonderkidSection extends StatefulWidget {
  const _WonderkidSection({required this.players, required this.loading});

  final List<Player> players;

  /// `true` selama peringkat masih diambil dari backend.
  final bool loading;

  @override
  State<_WonderkidSection> createState() => _WonderkidSectionState();
}

class _WonderkidSectionState extends State<_WonderkidSection>
    with SingleTickerProviderStateMixin {
  /// Jeda kemunculan antar baris.
  static const Duration _stagger = Duration(milliseconds: 60);

  /// Durasi angka rating naik dari 0 ke nilai aslinya.
  static const Duration _countUp = Duration(milliseconds: 600);

  late final AnimationController _controller;

  Duration _durationFor(int rows) {
    final gaps = rows > 1 ? rows - 1 : 0;
    return _countUp + _stagger * gaps;
  }

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: _durationFor(widget.players.length),
    )..forward();
  }

  @override
  void didUpdateWidget(covariant _WonderkidSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.players.length != widget.players.length) {
      _controller.duration = _durationFor(widget.players.length);
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Animasi baris ke-[index]: mulai setelah jeda stagger, lalu 600 ms naik.
  Animation<double> _rowAnimation(int index) {
    final total = _controller.duration!.inMilliseconds;
    final begin = (_stagger.inMilliseconds * index) / total;
    final end = (begin * total + _countUp.inMilliseconds) / total;
    return CurvedAnimation(
      parent: _controller,
      curve: Interval(
        begin.clamp(0.0, 1.0),
        end.clamp(0.0, 1.0),
        curve: Curves.easeOutCubic,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final players = widget.players;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.margin),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            title: 'Wonderkid',
            trailing: OverlineLabel('Rating 0-10'),
          ),
          const SizedBox(height: AppSpacing.sm),
          ScoutCard(
            child: players.isEmpty
                ? Text(
                    widget.loading
                        ? 'Memuat peringkat...'
                        : 'Belum ada data wonderkid',
                    style: AppTypography.bodySm(),
                  )
                : Column(
                    children: [
                      for (var i = 0; i < players.length; i++) ...[
                        if (i > 0) const Divider(height: 1),
                        _WonderkidRow(
                          player: players[i],
                          animation: _rowAnimation(i),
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

class _WonderkidRow extends StatelessWidget {
  const _WonderkidRow({required this.player, required this.animation});

  final Player player;
  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0.03, 0),
          end: Offset.zero,
        ).animate(animation),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => PlayerDetailScreen(player: player),
              ),
            ),
            borderRadius: AppRadius.controlBorder,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              child: Row(
                children: [
                  PlayerAvatar(player: player, size: 40),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                player.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.headlineMd().copyWith(
                                  fontSize: 16,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            const SoftChip('U-21'),
                          ],
                        ),
                        const SizedBox(height: 1),
                        Text(
                          '${player.club} · ${player.league}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.bodySm(
                            color: AppColors.sageSoft,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      AnimatedBuilder(
                        animation: animation,
                        builder: (context, _) => Text(
                          (player.rating * animation.value).toStringAsFixed(2),
                          style: AppTypography.titleMd().copyWith(fontSize: 16),
                        ),
                      ),
                      Text(
                        '${player.age} th',
                        style: AppTypography.labelMd(color: AppColors.sageSoft),
                      ),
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
    final ranked = players.topPerformers(positionGroup);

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
                    players.isRankingLoading
                        ? 'Memuat peringkat...'
                        : 'Belum ada data pemain untuk posisi ini.',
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
