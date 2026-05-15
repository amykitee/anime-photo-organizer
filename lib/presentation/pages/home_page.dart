import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/photo_library_controller.dart';
import '../../models/photo_category.dart';
import '../../models/photo_format_group.dart';
import '../../models/photo_library_snapshot.dart';
import '../widgets/photo_grid_view.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentTab = ref.watch(homeTabProvider);
    final visiblePhotosAsync = ref.watch(visiblePhotoListProvider);
    final theme = Theme.of(context);

    return Scaffold(
      extendBody: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              currentTab.title,
              style: theme.textTheme.titleLarge?.copyWith(
                color: const Color(0xFF43233B),
              ),
            ),
            Text(
              '动漫风图片整理展示',
              style: theme.textTheme.bodySmall?.copyWith(
                color: const Color(0xFF7D5A71),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: '重新扫描',
            onPressed: () {
              ref
                  .read(photoLibraryRefreshVersionProvider.notifier)
                  .refreshNow();
              ref.invalidate(photoLibraryProvider);
            },
            icon: const Icon(Icons.auto_awesome),
          ),
        ],
      ),
      body: Stack(
        children: [
          const _AnimeBackdrop(),
          SafeArea(
            child: visiblePhotosAsync.when(
              data: (snapshot) {
                if (snapshot.photos.isEmpty) {
                  return _EmptyState(message: snapshot.statusMessage);
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _HeroBanner(currentTab: currentTab, snapshot: snapshot),
                    Expanded(child: PhotoGridView(photos: snapshot.photos)),
                  ],
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stackTrace) => _ErrorState(
                errorMessage: error.toString(),
                onRetry: () {
                  ref
                      .read(photoLibraryRefreshVersionProvider.notifier)
                      .refreshNow();
                  ref.invalidate(photoLibraryProvider);
                },
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: NavigationBar(
            selectedIndex: currentTab.index,
            onDestinationSelected: (index) {
              ref.read(homeTabProvider.notifier).selectTab(index);
            },
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.layers_outlined),
                selectedIcon: Icon(Icons.layers),
                label: '格式',
              ),
              NavigationDestination(
                icon: Icon(Icons.face_retouching_natural_outlined),
                selectedIcon: Icon(Icons.face_retouching_natural),
                label: '内容',
              ),
              NavigationDestination(
                icon: Icon(Icons.star_border_rounded),
                selectedIcon: Icon(Icons.star_rounded),
                label: '星级',
              ),
              NavigationDestination(
                icon: Icon(Icons.photo_library_outlined),
                selectedIcon: Icon(Icons.photo_library),
                label: '全部',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AnimeBackdrop extends StatelessWidget {
  const _AnimeBackdrop();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            Color(0xFFFFF0F7),
            Color(0xFFE8F6FF),
            Color(0xFFFFF5DA),
          ],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -60,
            left: -30,
            child: _GlowBubble(
              size: 180,
              color: const Color(0xFFFFA4C2).withValues(alpha: 0.35),
            ),
          ),
          Positioned(
            right: -50,
            top: 120,
            child: _GlowBubble(
              size: 210,
              color: const Color(0xFF8EDBFF).withValues(alpha: 0.28),
            ),
          ),
          Positioned(
            bottom: -40,
            left: 80,
            child: _GlowBubble(
              size: 160,
              color: const Color(0xFFFFD57A).withValues(alpha: 0.24),
            ),
          ),
        ],
      ),
    );
  }
}

class _GlowBubble extends StatelessWidget {
  const _GlowBubble({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
        boxShadow: [BoxShadow(color: color, blurRadius: 40, spreadRadius: 6)],
      ),
    );
  }
}

class _HeroBanner extends StatelessWidget {
  const _HeroBanner({required this.currentTab, required this.snapshot});

  final HomeTab currentTab;
  final PhotoLibrarySnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          colors: <Color>[Color(0xFFFFD9E7), Color(0xFFE4F5FF)],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFFFA9C4).withValues(alpha: 0.25),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(
                  _resolveIcon(currentTab),
                  color: const Color(0xFFFF6E9F),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  '${currentTab.title} · ${snapshot.photos.length} 张',
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: const Color(0xFF47273F),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _buildSummaryTags(snapshot),
          ),
          const SizedBox(height: 12),
          Text(
            '数据来源：${snapshot.source.label} · ${snapshot.statusMessage}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: const Color(0xFF6C5062),
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildSummaryTags(PhotoLibrarySnapshot snapshot) {
    final jpgCount = snapshot.photos
        .where((photo) => photo.formatGroup == PhotoFormatGroup.jpg)
        .length;
    final personCount = snapshot.photos
        .where((photo) => photo.category?.type == PhotoCategoryType.person)
        .length;
    final landscapeCount = snapshot.photos
        .where((photo) => photo.category?.type == PhotoCategoryType.landscape)
        .length;
    final fiveStarCount = snapshot.photos
        .where((photo) => photo.quality?.starCount == 5)
        .length;
    final learnedCount = snapshot.photos
        .where((photo) => photo.learningProfile?.source.name == 'learned')
        .length;

    return [
      _SummaryTag(label: 'JPG $jpgCount'),
      _SummaryTag(label: '人物 $personCount'),
      _SummaryTag(label: '风景 $landscapeCount'),
      _SummaryTag(label: '五星 $fiveStarCount'),
      _SummaryTag(label: '学习 $learnedCount'),
    ];
  }

  IconData _resolveIcon(HomeTab tab) {
    return switch (tab) {
      HomeTab.formatOrganization => Icons.layers,
      HomeTab.contentOrganization => Icons.auto_awesome,
      HomeTab.starOrganization => Icons.star_rounded,
      HomeTab.allPhotos => Icons.collections,
    };
  }
}

class _SummaryTag extends StatelessWidget {
  const _SummaryTag({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.75),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontWeight: FontWeight.w700,
          color: Color(0xFF6B4158),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        margin: const EdgeInsets.all(24),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(28),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.auto_awesome_outlined,
              size: 40,
              color: Color(0xFFFF6E9F),
            ),
            const SizedBox(height: 12),
            Text('现在还没有可展示的照片', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 10),
            Text(message, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.errorMessage, required this.onRetry});

  final String errorMessage;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        margin: const EdgeInsets.all(24),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(28),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('图片数据加载失败', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 10),
            Text(errorMessage, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('再试一次'),
            ),
          ],
        ),
      ),
    );
  }
}
