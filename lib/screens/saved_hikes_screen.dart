import 'package:flutter/material.dart';
import '../models/hike.dart';
import '../state/hike_state.dart';
import '../theme/app_theme.dart';
import '../widgets/empty_state.dart';
import '../widgets/hike_card.dart';
import '../widgets/responsive_layout.dart';
import 'hike_details_screen.dart';

class SavedHikesScreen extends StatelessWidget {
  final VoidCallback onExploreTapped;

  const SavedHikesScreen({
    super.key,
    required this.onExploreTapped,
  });

  void _openHikeDetails(BuildContext context, Hike hike) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => HikeDetailsScreen(hike: hike),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = HikeScope.of(context);
    final savedHikes = state.savedHikes;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Saved Hikes'),
        actions: [
          if (savedHikes.isNotEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.only(right: 18),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.sageGreen,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${savedHikes.length} Saved',
                    style: const TextStyle(
                      color: AppTheme.forestGreenDark,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      body: savedHikes.isEmpty
          ? EmptyState(
              icon: Icons.bookmark_border_rounded,
              title: 'No Saved Hikes',
              description:
                  'Keep track of your dream mountain trails. Tap the bookmark icon on any hike to view it here anytime.',
              buttonText: 'Discover Trails',
              onButtonPressed: onExploreTapped,
            )
          : ResponsiveContainer(
              maxWidth: 920,
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                physics: const BouncingScrollPhysics(),
                itemCount: savedHikes.length,
                itemBuilder: (context, index) {
                  final hike = savedHikes[index];
                return Dismissible(
                  key: Key(hike.id),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    alignment: Alignment.centerRight,
                    decoration: BoxDecoration(
                      color: AppTheme.crimsonAlert,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.delete_outline_rounded, color: Colors.white, size: 24),
                        SizedBox(width: 8),
                        Text(
                          'Remove',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  onDismissed: (_) {
                    state.toggleSaveHike(hike.id);
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        SnackBar(
                          content: Text('Removed "${hike.title}" from saved.'),
                          behavior: SnackBarBehavior.floating,
                          duration: const Duration(seconds: 3),
                          persist: false,
                          action: SnackBarAction(
                            label: 'Undo',
                            textColor: const Color(0xFFFFD166),
                            onPressed: () => state.toggleSaveHike(hike.id),
                          ),
                        ),
                      );
                  },
                  child: HikeCard(
                    hike: hike,
                    onTap: () => _openHikeDetails(context, hike),
                    customTrailing: IconButton(
                      icon: const Icon(Icons.bookmark_rounded, color: AppTheme.forestGreen),
                      tooltip: 'Remove from saved',
                      onPressed: () {
                        state.toggleSaveHike(hike.id);
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(
                            SnackBar(
                              content: Text('Removed "${hike.title}" from saved.'),
                              behavior: SnackBarBehavior.floating,
                              duration: const Duration(seconds: 3),
                              persist: false,
                              action: SnackBarAction(
                                label: 'Undo',
                                textColor: const Color(0xFFFFD166),
                                onPressed: () => state.toggleSaveHike(hike.id),
                              ),
                            ),
                          );
                      },
                    ),
                  ),
                );
              },
            ),
            ),
    );
  }
}
