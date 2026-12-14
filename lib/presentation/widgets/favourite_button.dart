import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/errors/app_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/favourite_provider.dart';

/// Heart button that adds/removes a destination from favourites.
class FavouriteButton extends StatelessWidget {
  const FavouriteButton({
    super.key,
    required this.destinationId,
    this.onDarkBackground = false,
  });

  final String destinationId;

  /// Use white icon colours when placed over a photo.
  final bool onDarkBackground;

  Future<void> _toggle(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final added =
          await context.read<FavouriteProvider>().toggle(destinationId);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content:
              Text(added ? 'Saved to favourites' : 'Removed from favourites'),
          duration: const Duration(seconds: 2),
        ));
    } on AppException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isFavourite =
        context.watch<FavouriteProvider>().isFavourite(destinationId);
    final idleColor = onDarkBackground ? AppColors.white : AppColors.charcoal;

    return IconButton(
      tooltip: isFavourite ? 'Remove from favourites' : 'Add to favourites',
      style: onDarkBackground
          ? IconButton.styleFrom(backgroundColor: Colors.black38)
          : null,
      onPressed: () => _toggle(context),
      icon: Icon(
        isFavourite ? Icons.favorite : Icons.favorite_border,
        color: isFavourite ? AppColors.sage : idleColor,
      ),
    );
  }
}
