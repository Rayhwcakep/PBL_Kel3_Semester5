import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../data/mock/mock_tactics.dart' show mockCompetitions;
import '../../data/models/player_feature.dart';
import '../../data/models/tactics_catalog.dart';
import '../../state/scouting_provider.dart';
import '../../state/tactics_provider.dart';
import '../widgets/chips.dart';
import '../widgets/loading_view.dart';
import '../widgets/mode_toggle.dart';
import '../widgets/percentile_bar.dart';
import '../widgets/pill_button.dart';
import '../widgets/scout_card.dart';
import '../widgets/section_header.dart';
import 'discover_screen.dart';

/// Satu pilihan peran: arketipe backend + preset taktiknya.
class _PresetOption {
  const _PresetOption({required this.archetype, required this.preset});

  final TacticArchetypeInfo archetype;
  final TacticPreset preset;

  /// Kunci unik, mis. `ST:poacher`.
  String get id => '${archetype.archetype}:${preset.key}';
}

/// Ikon tiap kode arketipe backend.
const Map<String, IconData> _archetypeIcons = {
  'GK': Icons.back_hand_outlined,
  'CB': Icons.shield_outlined,
  'FB': Icons.swap_horiz,
  'DM': Icons.anchor,
  'CM': Icons.hub_outlined,
  'AM': Icons.auto_awesome,
  'W': Icons.open_in_full,
  'ST': Icons.gps_fixed,
};

/// Form "Find by Tactic" — menyusun kriteria KNN dari archetype taktik.
///
/// Bisa dipakai sebagai halaman penuh atau ditanam di [DiscoverScreen].
class FindByTacticScreen extends StatefulWidget {
  const FindByTacticScreen({
    super.key,
    this.embedded = false,
    this.onModeChanged,
  });

  /// True bila tampil di dalam [DiscoverScreen] tanpa Scaffold/AppBar.
  final bool embedded;

  /// Dipanggil saat pengguna memilih mode lain lewat sakelar.
  ///
  /// Saat tertanam, DiscoverScreen yang mengganti isi layar tanpa membuka
  /// halaman baru.
  final ValueChanged<PlayerSearchMode>? onModeChanged;

  @override
  State<FindByTacticScreen> createState() => _FindByTacticScreenState();
}

class _FindByTacticScreenState extends State<FindByTacticScreen> {
  String _positionGroup = 'FW';

  /// Id pilihan aktif (`ST:poacher`). `null` berarti pakai pilihan pertama
  /// pada kelompok posisi yang sedang dibuka.
  String? _presetId;
  RangeValues _ageRange = const RangeValues(16, 25);
  double _maxValue = 75;
  final Set<String> _competitions = {'Premier League', 'Bundesliga'};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<TacticsProvider>().load();
    });
  }

  /// Preset yang wajar untuk kelompok posisi terpilih.
  ///
  /// Sumbernya `GET /meta/tactics`: kiper hanya mendapat preset GK, bek
  /// mendapat CB/FB, dan seterusnya.
  List<_PresetOption> _optionsFor(TacticsCatalog catalog) {
    final options = <_PresetOption>[];
    for (final code in tacticGroupArchetypes[_positionGroup] ?? const []) {
      final info = catalog.archetype(code);
      if (info == null) continue;
      for (final preset in info.presets) {
        options.add(_PresetOption(archetype: info, preset: preset));
      }
    }
    return options;
  }

  _PresetOption? _resolve(List<_PresetOption> options) {
    if (options.isEmpty) return null;
    for (final option in options) {
      if (option.id == _presetId) return option;
    }
    return options.first;
  }

  @override
  Widget build(BuildContext context) {
    final tactics = context.watch<TacticsProvider>();
    final catalog = tactics.catalog;
    final children = catalog == null
        ? _placeholderChildren(tactics)
        : _formChildren(catalog);

    if (widget.embedded) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.margin),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text('Find by Tactic', style: AppTypography.headlineMd()),
        actions: [
          TextButton.icon(
            onPressed: _reset,
            icon: const Icon(Icons.refresh, size: 17),
            label: Text(
              'Reset',
              style: AppTypography.labelLg(color: AppColors.accentInk),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.margin,
            0,
            AppSpacing.margin,
            AppSpacing.lg,
          ),
          children: [
            PlayerSearchModeToggle(
              mode: PlayerSearchMode.tactic,
              onChanged: (mode) {
                if (mode == PlayerSearchMode.similar) {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const DiscoverScreen(embedded: false),
                    ),
                  );
                }
              },
            ),
            const SizedBox(height: AppSpacing.md),
            ...children,
          ],
        ),
      ),
    );
  }

  /// Tampilan saat katalog peran belum siap (memuat atau gagal).
  List<Widget> _placeholderChildren(TacticsProvider tactics) {
    if (tactics.error != null) {
      return [
        ScoutCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Peran taktik gagal dimuat',
                style: AppTypography.titleMd(),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                tactics.error!,
                style: AppTypography.bodySm(color: AppColors.sageSoft),
              ),
              const SizedBox(height: AppSpacing.md),
              TextButton.icon(
                onPressed: tactics.load,
                icon: const Icon(Icons.refresh, size: 17),
                label: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      ];
    }

    return const [
      Padding(
        padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
        child: LoadingView(message: 'Memuat peran taktik...'),
      ),
    ];
  }

  /// Isi form, dipakai baik saat tertanam maupun sebagai halaman penuh.
  List<Widget> _formChildren(TacticsCatalog catalog) {
    final options = _optionsFor(catalog);
    final selected = _resolve(options);

    return [
      _PositionGroupRow(
        selected: _positionGroup,
        onChanged: (value) => setState(() {
          _positionGroup = value;
          _presetId = null;
        }),
      ),
      const SizedBox(height: AppSpacing.md),
      SectionHeader(
        title: 'Tactical Archetype',
        subtitle:
            'Peran yang wajar untuk posisi ${tacticPositionGroupLabels[_positionGroup] ?? _positionGroup}',
        trailing: MetricBadge(label: '${options.length} Presets'),
      ),
      const SizedBox(height: AppSpacing.sm),
      if (options.isEmpty)
        _EmptyPresets(group: _positionGroup)
      else
        _ArchetypeGrid(
          options: options,
          selectedId: selected?.id,
          onSelected: (value) => setState(() => _presetId = value),
        ),
      if (selected != null) ...[
        const SizedBox(height: AppSpacing.lg),
        _DnaMatrix(preset: selected.preset),
      ],
      const SizedBox(height: AppSpacing.lg),
      _SearchEnvelope(
        ageRange: _ageRange,
        maxValue: _maxValue,
        competitions: _competitions,
        onAgeChanged: (value) => setState(() => _ageRange = value),
        onValueChanged: (value) => setState(() => _maxValue = value),
        onCompetitionToggle: (value) => setState(() {
          if (_competitions.contains(value)) {
            _competitions.remove(value);
          } else {
            _competitions.add(value);
          }
        }),
      ),
      const SizedBox(height: AppSpacing.lg),
      if (selected != null) ...[
        _IndexMatchPreview(option: selected),
        const SizedBox(height: AppSpacing.md),
      ],
      PillButton(
        label: 'Find Players',
        icon: Icons.person_search,
        trailingIcon: Icons.arrow_forward,
        onPressed: selected == null ? null : () => _submit(selected),
      ),
    ];
  }

  void _reset() {
    setState(() {
      _positionGroup = 'FW';
      _presetId = null;
      _ageRange = const RangeValues(16, 25);
      _maxValue = 75;
      _competitions
        ..clear()
        ..addAll({'Premier League', 'Bundesliga'});
    });
  }

  Future<void> _submit(_PresetOption option) async {
    final scouting = context.read<ScoutingProvider>();
    // DNA taktik berisi persentil 0-100, jadi dikirim sebagai slider ke
    // `POST /scout/tactic`; backend yang mengubahnya menjadi angka per-90.
    final sliders = <PlayerFeature, double>{};
    for (final entry in option.preset.targets.entries) {
      final feature = PlayerFeature.fromJsonKey(entry.key);
      if (feature != null) sliders[feature] = entry.value;
    }

    scouting.applyCriteria(
      sliders: sliders,
      archetype: option.archetype.archetype,
      league: _competitions.isNotEmpty ? _competitions.first : null,
      maxAge: _ageRange.end.round(),
      maxValue: _maxValue,
    );
    await scouting.runScout();
    if (!mounted) return;

    // Saat tertanam, hasil tampil di layar yang sama: pindah ke mode Similar
    // Player, bukan membuka halaman baru.
    if (widget.embedded) {
      widget.onModeChanged?.call(PlayerSearchMode.similar);
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const DiscoverScreen(embedded: false)),
    );
  }
}

class _PositionGroupRow extends StatelessWidget {
  const _PositionGroupRow({required this.selected, required this.onChanged});

  final String selected;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('POSITION GROUP', style: AppTypography.overline()),
            Text(
              tacticPositionGroupLabels[selected] ?? selected,
              style: AppTypography.bodySm(color: AppColors.sage),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            for (final group in tacticPositionGroups) ...[
              Expanded(
                child: FilterChipPill(
                  label: group,
                  selected: group == selected,
                  onTap: () => onChanged(group),
                ),
              ),
              if (group != tacticPositionGroups.last)
                const SizedBox(width: AppSpacing.sm),
            ],
          ],
        ),
      ],
    );
  }
}

class _ArchetypeGrid extends StatelessWidget {
  const _ArchetypeGrid({
    required this.options,
    required this.selectedId,
    required this.onSelected,
  });

  final List<_PresetOption> options;
  final String? selectedId;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < options.length; i += 2) {
      final left = options[i];
      final right = i + 1 < options.length ? options[i + 1] : null;
      rows.add(
        Row(
          children: [
            Expanded(
              child: _ArchetypeTile(
                option: left,
                selected: left.id == selectedId,
                onTap: () => onSelected(left.id),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: right == null
                  ? const SizedBox.shrink()
                  : _ArchetypeTile(
                      option: right,
                      selected: right.id == selectedId,
                      onTap: () => onSelected(right.id),
                    ),
            ),
          ],
        ),
      );
      if (i + 2 < options.length) {
        rows.add(const SizedBox(height: AppSpacing.sm));
      }
    }

    return Column(children: rows);
  }
}

/// Keadaan saat backend belum menyediakan preset untuk kelompok posisi ini.
class _EmptyPresets extends StatelessWidget {
  const _EmptyPresets({required this.group});

  final String group;

  @override
  Widget build(BuildContext context) {
    return ScoutCard(
      color: AppColors.surfaceLow,
      child: Row(
        children: [
          Icon(Icons.info_outline, color: AppColors.sage, size: 22),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              'Belum ada preset untuk posisi '
              '${tacticPositionGroupLabels[group] ?? group}. Coba posisi lain.',
              style: AppTypography.bodySm(color: AppColors.sage),
            ),
          ),
        ],
      ),
    );
  }
}

class _ArchetypeTile extends StatelessWidget {
  const _ArchetypeTile({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final _PresetOption option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final background = selected ? AppColors.forest : AppColors.surface;
    final foreground = selected ? AppColors.onForest : AppColors.sage;
    final borderColor = selected
        ? AppColors.lime.withValues(alpha: AppColors.isDark ? 0.5 : 0.8)
        : AppColors.cardBorder;

    return Material(
      color: background,
      borderRadius: AppRadius.cardBorder,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.cardBorder,
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            borderRadius: AppRadius.cardBorder,
            border: Border.all(color: borderColor, width: selected ? 1.5 : 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.lime.withValues(alpha: 0.18)
                          : AppColors.surfaceContainer,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _archetypeIcons[option.archetype.archetype] ??
                          Icons.sports_soccer,
                      size: 19,
                      color: selected ? AppColors.lime : AppColors.sage,
                    ),
                  ),
                  if (selected)
                    Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        color: AppColors.lime,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.check,
                        size: 14,
                        color: AppColors.forest,
                      ),
                    )
                  else
                    Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.outlineVariant),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              if (selected)
                Text(
                  'ACTIVE MATCH',
                  style: AppTypography.overline(color: AppColors.lime),
                ),
              Text(
                option.preset.label,
                style: AppTypography.titleMd(color: foreground),
              ),
              const SizedBox(height: 2),
              Text(
                option.archetype.label,
                style: AppTypography.labelMd(
                  color: selected ? AppColors.lime : AppColors.sageSoft,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                option.preset.description,
                style: AppTypography.bodySm(
                  color: selected ? AppColors.onForestMuted : AppColors.sage,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DnaMatrix extends StatelessWidget {
  const _DnaMatrix({required this.preset});

  final TacticPreset preset;

  /// Tingkat kualitatif dari nilai persentil target backend.
  static String _levelFor(double value) {
    if (value >= 70) return 'High';
    if (value >= 40) return 'Medium';
    return 'Low';
  }

  @override
  Widget build(BuildContext context) {
    final metrics = [
      for (final entry in preset.targets.entries)
        if (PlayerFeature.fromJsonKey(entry.key) case final feature?)
          (
            label: feature.label,
            value: entry.value,
            level: _levelFor(entry.value),
          ),
    ];

    return ScoutCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Tactical DNA Matrix',
                  style: AppTypography.headlineMd(),
                ),
              ),
              const MetricBadge(label: 'ML Adjusted', icon: Icons.auto_awesome),
              const SizedBox(width: AppSpacing.sm),
              Column(
                children: [
                  Text(
                    '${metrics.length}',
                    style: AppTypography.statMd().copyWith(fontSize: 20),
                  ),
                  const OverlineLabel('Metrics'),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          for (final metric in metrics)
            PercentileBar(
              label: metric.label,
              value: metric.value,
              level: metric.level,
            ),
        ],
      ),
    );
  }
}

class _SearchEnvelope extends StatelessWidget {
  const _SearchEnvelope({
    required this.ageRange,
    required this.maxValue,
    required this.competitions,
    required this.onAgeChanged,
    required this.onValueChanged,
    required this.onCompetitionToggle,
  });

  final RangeValues ageRange;
  final double maxValue;
  final Set<String> competitions;
  final ValueChanged<RangeValues> onAgeChanged;
  final ValueChanged<double> onValueChanged;
  final ValueChanged<String> onCompetitionToggle;

  @override
  Widget build(BuildContext context) {
    return ScoutCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Target Search Envelope',
                  style: AppTypography.headlineMd(),
                ),
              ),
              Icon(Icons.tune, size: 18, color: AppColors.sage),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Player Age',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.titleMd(),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                '${ageRange.start.round()} - ${ageRange.end.round()} yrs',
                style: AppTypography.statMd().copyWith(fontSize: 20),
              ),
            ],
          ),
          RangeSlider(
            values: ageRange,
            min: 16,
            max: 40,
            divisions: 24,
            labels: RangeLabels(
              '${ageRange.start.round()}',
              '${ageRange.end.round()}',
            ),
            activeColor: AppColors.isDark ? AppColors.lime : AppColors.accentInk,
            inactiveColor: AppColors.barTrack,
            onChanged: onAgeChanged,
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Maximum Transfer Valuation',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.titleMd(),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              MetricBadge(label: '€${maxValue.toStringAsFixed(0)}M'),
            ],
          ),
          Slider(
            value: maxValue,
            min: 0,
            max: 150,
            divisions: 30,
            activeColor: AppColors.isDark ? AppColors.lime : AppColors.accentInk,
            inactiveColor: AppColors.barTrack,
            onChanged: onValueChanged,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  '€0M (Free agent)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.labelMd(),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text('Cap: €150M', style: AppTypography.labelMd()),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text('Active Competitions', style: AppTypography.titleMd()),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final competition in mockCompetitions)
                FilterChipPill(
                  label: competition,
                  selected: competitions.contains(competition),
                  icon: competitions.contains(competition)
                      ? Icons.check_circle
                      : Icons.add_circle_outline,
                  onTap: () => onCompetitionToggle(competition),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _IndexMatchPreview extends StatelessWidget {
  const _IndexMatchPreview({required this.option});

  final _PresetOption option;

  @override
  Widget build(BuildContext context) {
    return ScoutCard(
      color: AppColors.surfaceLow,
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: AppColors.primaryFixed,
            child: Icon(
              _archetypeIcons[option.archetype.archetype] ??
                  Icons.sports_soccer,
              color: AppColors.accentInk,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    MetricBadge(label: option.archetype.label),
                    Text(
                      'Pencarian KNN',
                      style: AppTypography.bodySm(color: AppColors.sage),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Profil ${option.preset.label}',
                  style: AppTypography.titleMd(),
                ),
                Text(
                  option.preset.description,
                  style: AppTypography.bodySm(color: AppColors.sageSoft),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right, color: AppColors.sageSoft),
        ],
      ),
    );
  }
}
