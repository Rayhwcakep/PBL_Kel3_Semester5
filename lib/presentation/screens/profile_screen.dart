import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../state/player_provider.dart';
import '../../state/shortlist_provider.dart';
import '../widgets/app_bars.dart';
import '../widgets/scout_card.dart';
import '../widgets/section_header.dart';

/// Halaman Profile — identitas scout, ringkasan aktivitas, dan preferensi.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, this.embedded = true});

  /// True bila tampil sebagai tab dalam MainShell (tanpa AppBar back).
  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final shortlist = context.watch<ShortlistProvider>();
    final players = context.watch<PlayerProvider>();

    return Scaffold(
      backgroundColor: embedded ? Colors.transparent : AppColors.canvas,
      appBar: embedded
          ? null
          : AppBar(
              leading: IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
      body: SafeArea(
        top: embedded,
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
                      value: '${players.players.length}',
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
                      value: '${players.leagues.length}',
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
              child: const _PreferencesCard(),
            ),
            const SizedBox(height: AppSpacing.md),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.margin,
              ),
              child: const _ServerCard(),
            ),
            const SizedBox(height: AppSpacing.md),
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

class _PreferencesCard extends StatelessWidget {
  const _PreferencesCard();

  @override
  Widget build(BuildContext context) {
    return ScoutCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(title: 'Preferensi'),
          const SizedBox(height: AppSpacing.sm),
          _SwitchRow(label: 'Notifikasi pemain baru', value: true),
          _SwitchRow(label: 'Ringkasan harian', value: false),
          _SwitchRow(label: 'Mode hemat data', value: false),
        ],
      ),
    );
  }
}

class _SwitchRow extends StatefulWidget {
  const _SwitchRow({required this.label, required this.value});

  final String label;
  final bool value;

  @override
  State<_SwitchRow> createState() => _SwitchRowState();
}

class _SwitchRowState extends State<_SwitchRow> {
  late bool _value = widget.value;

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: SwitchListTile.adaptive(
        contentPadding: EdgeInsets.zero,
        title: Text(widget.label, style: AppTypography.bodyMd()),
        value: _value,
        activeThumbColor: AppColors.isDark ? AppColors.lime : AppColors.forest,
        activeTrackColor: AppColors.surfaceHighest,
        onChanged: (value) => setState(() => _value = value),
      ),
    );
  }
}

class _ServerCard extends StatefulWidget {
  const _ServerCard();

  @override
  State<_ServerCard> createState() => _ServerCardState();
}

class _ServerCardState extends State<_ServerCard> {
  bool _busy = false;

  Future<void> _changeServer() async {
    final value = await showDialog<String>(
      context: context,
      builder: (_) => _ServerDialog(initialValue: AppConfig.baseUrl),
    );
    if (value == null || !mounted) return;

    setState(() => _busy = true);
    try {
      await AppConfig.setBaseUrl(value);
      if (!mounted) return;
      context.read<PlayerProvider>().loadPlayers();
      // Peringkat beranda ikut diambil ulang dari server baru.
      context.read<PlayerProvider>().loadRanking();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Alamat server diganti ke ${AppConfig.baseUrl}')),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Gagal mengganti server: $e')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resetServer() async {
    setState(() => _busy = true);
    try {
      await AppConfig.resetBaseUrl();
      if (!mounted) return;
      context.read<PlayerProvider>().loadPlayers();
      context.read<PlayerProvider>().loadRanking();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Alamat server dikembalikan ke bawaan')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ScoutCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(title: 'Server'),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Alamat backend yang dipakai aplikasi. Ganti hanya untuk demo '
            'di jaringan lokal.',
            style: AppTypography.bodySm(color: AppColors.sage),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(AppConfig.baseUrl, style: AppTypography.bodyMd()),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              OutlinedButton.icon(
                onPressed: _busy ? null : _changeServer,
                icon: const Icon(Icons.dns_outlined, size: 18),
                label: const Text('Ganti alamat server'),
              ),
              if (!AppConfig.isUsingDefaultBaseUrl)
                TextButton(
                  onPressed: _busy ? null : _resetServer,
                  child: const Text('Pakai bawaan'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ServerDialog extends StatefulWidget {
  const _ServerDialog({required this.initialValue});

  final String initialValue;

  @override
  State<_ServerDialog> createState() => _ServerDialogState();
}

class _ServerDialogState extends State<_ServerDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialValue,
  );
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Ganti alamat server'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Masukkan alamat backend, misalnya https://server.contoh.com',
              style: AppTypography.bodySm(color: AppColors.sage),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextFormField(
              controller: _controller,
              keyboardType: TextInputType.url,
              autocorrect: false,
              decoration: const InputDecoration(hintText: 'https://...'),
              validator: (value) => AppConfig.isValidBaseUrl(value ?? '')
                  ? null
                  : 'Alamat server tidak valid.',
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () {
            if (_formKey.currentState?.validate() ?? false) {
              Navigator.of(context).pop(_controller.text);
            }
          },
          child: const Text('Simpan'),
        ),
      ],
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
                  'PBL Kelompok 3 · Semester 5',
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
