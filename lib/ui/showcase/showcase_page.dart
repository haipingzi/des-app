import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/entities/showcase_item.dart';
import '../../providers/business_providers.dart';
import '../../services/showcase_preset_loader.dart';

class ShowcasePage extends ConsumerWidget {
  const ShowcasePage({super.key});

  static const _styles = ['现代', '北欧', '新中式', '简欧'];
  static const _rooms = ['卧室', '客厅', '书房', '厨房'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(showcaseFilterProvider);
    final showcaseAsync = ref.watch(showcaseListProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('案例筛选', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  FilterChip(
                    label: const Text('全部风格'),
                    selected: filter.style == null,
                    onSelected: (_) => ref.read(showcaseFilterProvider.notifier).state =
                        (style: null, roomType: filter.roomType),
                  ),
                  ..._styles.map(
                    (s) => FilterChip(
                      label: Text(s),
                      selected: filter.style == s,
                      onSelected: (_) => ref.read(showcaseFilterProvider.notifier).state =
                          (style: s, roomType: filter.roomType),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  FilterChip(
                    label: const Text('全部户型'),
                    selected: filter.roomType == null,
                    onSelected: (_) => ref.read(showcaseFilterProvider.notifier).state =
                        (style: filter.style, roomType: null),
                  ),
                  ..._rooms.map(
                    (r) => FilterChip(
                      label: Text(r),
                      selected: filter.roomType == r,
                      onSelected: (_) => ref.read(showcaseFilterProvider.notifier).state =
                          (style: filter.style, roomType: r),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: showcaseAsync.when(
            data: (items) => items.isEmpty
                ? const Center(child: Text('暂无匹配案例'))
                : GridView.builder(
                    padding: const EdgeInsets.all(16),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 16,
                      crossAxisSpacing: 16,
                      childAspectRatio: 0.85,
                    ),
                    itemCount: items.length,
                    itemBuilder: (context, index) => _ShowcaseCard(item: items[index]),
                  ),
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('加载失败: $e')),
          ),
        ),
      ],
    );
  }
}

class _ShowcaseCard extends StatelessWidget {
  const _ShowcaseCard({required this.item});

  final ShowcaseItem item;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.go('/showcase/${item.id}'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: item.thumbnailUrl.isNotEmpty
                  ? Image.network(
                      item.thumbnailUrl,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        width: double.infinity,
                        color: Colors.grey.shade200,
                        child: const Icon(Icons.view_in_ar, size: 48, color: Colors.grey),
                      ),
                    )
                  : Container(
                      width: double.infinity,
                      color: Colors.grey.shade200,
                      child: const Icon(Icons.view_in_ar, size: 48, color: Colors.grey),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.title, style: Theme.of(context).textTheme.titleSmall),
                  const SizedBox(height: 4),
                  Text('${item.style} · ${item.roomType}',
                      style: Theme.of(context).textTheme.bodySmall),
                  if (ShowcasePresetLoader.describeSnapshot(item.modelSnapshot) != '无预置柜体') ...[
                    const SizedBox(height: 2),
                    Text(
                      ShowcasePresetLoader.describeSnapshot(item.modelSnapshot),
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: Theme.of(context).colorScheme.primary,
                          ),
                    ),
                  ],
                  if (item.referencePrice != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      '参考价 ¥${item.referencePrice!.toStringAsFixed(0)}',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.secondary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
