import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:photo_manager_image_provider/photo_manager_image_provider.dart';

import '../../application/photo_library_controller.dart';
import '../../models/photo_category.dart';
import '../../models/photo_format_group.dart';
import '../../models/photo_item.dart';
import '../../models/photo_learning_profile.dart';

class PhotoGridView extends StatelessWidget {
  const PhotoGridView({
    super.key,
    required this.photos,
    this.controller,
    this.padding = const EdgeInsets.fromLTRB(12, 0, 12, 24),
  });

  final List<PhotoItem> photos;
  final ScrollController? controller;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final crossAxisCount = _resolveCrossAxisCount(constraints.maxWidth);

        return GridView.builder(
          controller: controller,
          padding: padding,
          cacheExtent: 1200,
          itemCount: photos.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 0.70,
          ),
          itemBuilder: (context, index) {
            return _PhotoGridTile(photo: photos[index]);
          },
        );
      },
    );
  }

  int _resolveCrossAxisCount(double maxWidth) {
    if (maxWidth >= 1200) {
      return 5;
    }
    if (maxWidth >= 900) {
      return 4;
    }
    if (maxWidth >= 640) {
      return 3;
    }
    return 2;
  }
}

class _PhotoGridTile extends ConsumerWidget {
  const _PhotoGridTile({required this.photo});

  final PhotoItem photo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accentColor = _resolveAccentColor(photo.category?.type);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            accentColor.withValues(alpha: 0.26),
            Colors.white.withValues(alpha: 0.92),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: accentColor.withValues(alpha: 0.22),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(26),
              ),
              child: Stack(
                children: [
                  Positioned.fill(child: _buildThumbnail(ref, accentColor)),
                  Positioned(
                    left: 10,
                    top: 10,
                    child: _TopBadge(
                      label: photo.formatGroup.shortLabel,
                      color: _formatBadgeColor(photo.formatGroup),
                    ),
                  ),
                  Positioned(
                    right: 10,
                    top: 10,
                    child: _TopBadge(
                      label: '${photo.quality?.starCount ?? 0}★',
                      color: const Color(0xFFFFC857),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  photo.fileName.isEmpty ? '未命名图片' : photo.fileName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF4A2A3E),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _MiniChip(
                      label: photo.category?.name ?? '待分类',
                      color: accentColor,
                    ),
                    _MiniChip(
                      label:
                          photo.learningProfile?.source.displayName ?? '规则识别',
                      color: const Color(0xFF79D7FF),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${photo.width} × ${photo.height}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: const Color(0xFF7B6170),
                        ),
                      ),
                    ),
                    Text(
                      _formatDate(photo.capturedAt),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: const Color(0xFF7B6170),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _StarRow(starCount: photo.quality?.starCount ?? 0),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildThumbnail(WidgetRef ref, Color accentColor) {
    final assetEntityId = photo.assetEntityId;
    if (assetEntityId == null || assetEntityId.isEmpty) {
      return _ThumbnailPlaceholder(accentColor: accentColor);
    }

    final assetAsync = ref.watch(photoAssetEntityProvider(assetEntityId));
    return assetAsync.when(
      data: (assetEntity) {
        if (assetEntity == null || assetEntity.type != AssetType.image) {
          return _ThumbnailPlaceholder(accentColor: accentColor);
        }

        return Container(
          color: accentColor.withValues(alpha: 0.08),
          child: AssetEntityImage(
            assetEntity,
            isOriginal: false,
            thumbnailSize: const ThumbnailSize.square(500),
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              return _ThumbnailPlaceholder(accentColor: accentColor);
            },
          ),
        );
      },
      loading: () => _ThumbnailPlaceholder(accentColor: accentColor),
      error: (error, stackTrace) =>
          _ThumbnailPlaceholder(accentColor: accentColor),
    );
  }

  Color _resolveAccentColor(PhotoCategoryType? type) {
    return switch (type) {
      PhotoCategoryType.person => const Color(0xFFFF7CA8),
      PhotoCategoryType.landscape => const Color(0xFF58C7C8),
      PhotoCategoryType.other || null => const Color(0xFF8D8DEB),
    };
  }

  Color _formatBadgeColor(PhotoFormatGroup group) {
    return switch (group) {
      PhotoFormatGroup.jpg => const Color(0xFFFF8B73),
      PhotoFormatGroup.other => const Color(0xFF8F87FF),
    };
  }

  String _formatDate(DateTime value) {
    final month = value.month.toString().padLeft(2, '0');
    final day = value.day.toString().padLeft(2, '0');
    return '${value.year}-$month-$day';
  }
}

class _TopBadge extends StatelessWidget {
  const _TopBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.90),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _MiniChip extends StatelessWidget {
  const _MiniChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
    );
  }
}

class _StarRow extends StatelessWidget {
  const _StarRow({required this.starCount});

  final int starCount;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List<Widget>.generate(5, (index) {
        final filled = index < starCount;
        return Padding(
          padding: EdgeInsets.only(right: index == 4 ? 0 : 2),
          child: Icon(
            filled ? Icons.star_rounded : Icons.star_border_rounded,
            size: 18,
            color: filled ? const Color(0xFFFFC857) : const Color(0xFFD9C7A0),
          ),
        );
      }),
    );
  }
}

class _ThumbnailPlaceholder extends StatelessWidget {
  const _ThumbnailPlaceholder({required this.accentColor});

  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[accentColor.withValues(alpha: 0.26), Colors.white],
        ),
      ),
      child: Center(
        child: Icon(Icons.auto_awesome, size: 42, color: accentColor),
      ),
    );
  }
}
