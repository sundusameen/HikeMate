import 'package:flutter/material.dart';
import '../models/hike.dart';
import '../theme/app_theme.dart';

class FilterChipBar extends StatelessWidget {
  final HikeDifficulty? selectedDifficulty;
  final ValueChanged<HikeDifficulty?> onSelected;

  const FilterChipBar({
    super.key,
    required this.selectedDifficulty,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          _buildChip(
            label: 'All Hikes',
            icon: Icons.grid_view_rounded,
            isSelected: selectedDifficulty == null,
            onTap: () => onSelected(null),
          ),
          const SizedBox(width: 8),
          _buildChip(
            label: 'Easy',
            icon: Icons.directions_walk_rounded,
            isSelected: selectedDifficulty == HikeDifficulty.easy,
            onTap: () => onSelected(HikeDifficulty.easy),
          ),
          const SizedBox(width: 8),
          _buildChip(
            label: 'Moderate',
            icon: Icons.hiking_rounded,
            isSelected: selectedDifficulty == HikeDifficulty.moderate,
            onTap: () => onSelected(HikeDifficulty.moderate),
          ),
          const SizedBox(width: 8),
          _buildChip(
            label: 'Difficult',
            icon: Icons.terrain_rounded,
            isSelected: selectedDifficulty == HikeDifficulty.difficult,
            onTap: () => onSelected(HikeDifficulty.difficult),
          ),
        ],
      ),
    );
  }

  Widget _buildChip({
    required String label,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.forestGreen : Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: isSelected ? AppTheme.forestGreen : AppTheme.borderSubtle,
            width: 1.2,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppTheme.forestGreen.withValues(alpha: 0.22),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: isSelected ? Colors.white : AppTheme.textSecondary,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.white : AppTheme.textPrimary,
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
