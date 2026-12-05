import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';

/// Mode pencarian pemain pada layar Discover.
enum PlayerSearchMode {
  /// Cari pemain yang mirip dengan pemain acuan (KNN).
  similar,

  /// Cari pemain yang cocok dengan sebuah arketipe taktik.
  tactic,
}

/// Sakelar dua mode yang dipakai bersama layar pencarian pemain.
///
/// Memilih tab hanya mengganti isi layar, bukan membuka halaman baru.
class PlayerSearchModeToggle extends StatelessWidget {
  const PlayerSearchModeToggle({
    super.key,
    required this.mode,
    required this.onChanged,
  });

  final PlayerSearchMode mode;
  final ValueChanged<PlayerSearchMode> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surfaceLow,
        borderRadius: AppRadius.pillBorder,
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        children: [
          Expanded(
            child: _ModeTab(
              label: 'By Tactic',
              icon: Icons.format_shapes,
              selected: mode == PlayerSearchMode.tactic,
              onTap: () => onChanged(PlayerSearchMode.tactic),
            ),
          ),
          Expanded(
            child: _ModeTab(
              label: 'Similar Player',
              icon: Icons.hub_outlined,
              selected: mode == PlayerSearchMode.similar,
              onTap: () => onChanged(PlayerSearchMode.similar),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeTab extends StatelessWidget {
  const _ModeTab({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final selectedBg = AppColors.isDark ? AppColors.lime : AppColors.forest;
    final selectedFg = AppColors.isDark ? AppColors.onAccent : AppColors.lime;

    return Material(
      color: selected ? selectedBg : Colors.transparent,
      borderRadius: AppRadius.pillBorder,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.pillBorder,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 11),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 17,
                color: selected ? selectedFg : AppColors.sage,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.labelLg(
                    color: selected ? selectedFg : AppColors.sage,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
