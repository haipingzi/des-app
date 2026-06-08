import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../../../domain/entities/enums.dart';
import '../../../providers/business_providers.dart';
import '../../../providers/repository_providers.dart';
import '../../../services/bom_grouping.dart';
import '../../../services/bom_export_service.dart';
import '../../../services/pdf_quotation_service.dart';
import '../../../services/quotation_snapshot_service.dart';
import '../../common/project_status_chip.dart';

class QuotationSheet extends ConsumerWidget {
  const QuotationSheet({super.key});

  Future<void> _exportBom(BuildContext context, WidgetRef ref) async {
    final project = await ref.read(currentProjectProvider.future);
    final quotation = ref.read(quotationProvider).valueOrNull;
    if (project == null || quotation == null) return;

    try {
      String? clientName;
      if (project.clientId.isNotEmpty) {
        clientName =
            (await ref.read(clientRepoProvider).getById(project.clientId))?.name;
      }

      final file = await BomExportService().writeCsvFile(
        quotation: quotation,
        projectId: project.id,
        projectTitle: project.title,
        clientName: clientName,
        cabinets: project.cabinets,
      );
      await SharePlus.instance.share(
        ShareParams(files: [XFile(file.path)], text: '定制家具 BOM 清单'),
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('导出失败：$e')),
        );
      }
    }
  }

  Future<void> _exportPdf(BuildContext context, WidgetRef ref) async {
    final project = await ref.read(currentProjectProvider.future);
    final quotation = ref.read(quotationProvider).valueOrNull;
    if (project == null || quotation == null) return;

    try {
      String? clientName;
      if (project.clientId.isNotEmpty) {
        clientName =
            (await ref.read(clientRepoProvider).getById(project.clientId))?.name;
      }

      final file = await PdfQuotationService().generate(
        project: project,
        quotation: quotation,
        clientName: clientName,
      );
      await SharePlus.instance.share(
        ShareParams(files: [XFile(file.path)], text: '定制家具报价单'),
      );

      await ref.read(quotationSnapshotServiceProvider).append(
            projectId: project.id,
            result: quotation,
            trigger: 'pdf',
          );
      ref.invalidate(currentProjectProvider);
      ref.invalidate(projectListProvider);

      if (project.status == ProjectStatus.draft ||
          project.status == ProjectStatus.designed) {
        await ref.read(projectListProvider.notifier).save(
              project.copyWith(status: ProjectStatus.quoted),
            );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('导出失败：$e')),
        );
      }
    }
  }

  Future<void> _markOrdered(BuildContext context, WidgetRef ref) async {
    final project = await ref.read(currentProjectProvider.future);
    if (project == null) return;

    await ref.read(projectListProvider.notifier).save(
          project.copyWith(status: ProjectStatus.ordered),
        );

    final quotation = ref.read(quotationProvider).valueOrNull;
    if (quotation != null) {
      await ref.read(quotationSnapshotServiceProvider).append(
            projectId: project.id,
            result: quotation,
            trigger: 'ordered',
          );
      ref.invalidate(currentProjectProvider);
      ref.invalidate(projectListProvider);
    }

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('已标记为已下单')),
      );
      Navigator.of(context).pop();
    }
  }

  Future<void> _saveSnapshot(BuildContext context, WidgetRef ref) async {
    final project = await ref.read(currentProjectProvider.future);
    final quotation = ref.read(quotationProvider).valueOrNull;
    if (project == null || quotation == null) return;

    await ref.read(quotationSnapshotServiceProvider).append(
          projectId: project.id,
          result: quotation,
          trigger: 'manual',
        );
    ref.invalidate(currentProjectProvider);
    ref.invalidate(projectListProvider);

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('已保存报价快照')),
      );
    }
  }

  Future<void> _showHistory(BuildContext context, WidgetRef ref) async {
    final project = await ref.read(currentProjectProvider.future);
    final current = ref.read(quotationProvider).valueOrNull;
    if (project == null || !context.mounted) return;

    final history =
        await ref.read(quotationSnapshotServiceProvider).loadHistory(project.id);
    if (!context.mounted) return;

    final currency = NumberFormat.currency(locale: 'zh_CN', symbol: '¥', decimalDigits: 0);
    final dateFmt = DateFormat('MM-dd HH:mm');

    showModalBottomSheet<void>(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text('报价历史', style: Theme.of(context).textTheme.titleMedium),
            ),
            if (history.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: Text('暂无历史记录（导出 PDF 或确认下单后保存）')),
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: history.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (context, index) {
                    final snap = history[index];
                    final delta = current != null ? current.total - snap.result.total : null;
                    final triggerLabel = switch (snap.trigger) {
                      'pdf' => '导出 PDF',
                      'ordered' => '确认下单',
                      'manual' => '手动保存',
                      _ => snap.trigger,
                    };
                    return ListTile(
                      title: Text(currency.format(snap.result.total)),
                      subtitle: Text('$triggerLabel · ${dateFmt.format(snap.savedAt)}'),
                      trailing: delta == null
                          ? null
                          : Text(
                              '${delta >= 0 ? '+' : ''}${currency.format(delta)}',
                              style: TextStyle(
                                color: delta > 0
                                    ? Theme.of(context).colorScheme.error
                                    : Theme.of(context).colorScheme.primary,
                              ),
                            ),
                    );
                  },
                ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quotation = ref.watch(quotationProvider);
    final currency = NumberFormat.currency(locale: 'zh_CN', symbol: '¥', decimalDigits: 0);

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.6,
      minChildSize: 0.4,
      maxChildSize: 0.9,
      builder: (context, scrollController) {
        return Container(
          padding: const EdgeInsets.all(24),
          child: quotation.when(
            data: (result) {
              if (result == null) {
                return const Center(child: Text('请先添加柜体'));
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text('报价明细', style: Theme.of(context).textTheme.headlineSmall),
                      ),
                      IconButton(
                        tooltip: '报价历史',
                        icon: const Icon(Icons.history),
                        onPressed: () => _showHistory(context, ref),
                      ),
                      ref.watch(currentProjectProvider).maybeWhen(
                            data: (project) =>
                                project != null ? ProjectStatusChip(status: project.status) : null,
                            orElse: () => null,
                          ) ??
                          const SizedBox.shrink(),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.tonalIcon(
                        onPressed: () => _exportPdf(context, ref),
                        icon: const Icon(Icons.picture_as_pdf),
                        label: const Text('导出 PDF'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => _exportBom(context, ref),
                        icon: const Icon(Icons.table_chart_outlined),
                        label: const Text('导出 BOM'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => _saveSnapshot(context, ref),
                        icon: const Icon(Icons.bookmark_add_outlined),
                        label: const Text('保存快照'),
                      ),
                      ref.watch(currentProjectProvider).maybeWhen(
                            data: (project) {
                              if (project == null ||
                                  project.status != ProjectStatus.quoted) {
                                return const SizedBox.shrink();
                              }
                              return FilledButton.icon(
                                onPressed: () => _markOrdered(context, ref),
                                icon: const Icon(Icons.check_circle_outline),
                                label: const Text('确认下单'),
                              );
                            },
                            orElse: () => const SizedBox.shrink(),
                          ) ??
                          const SizedBox.shrink(),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: ListView(
                      controller: scrollController,
                      children: [
                        for (final entry in BomGrouping.byCabinet(result.items).entries) ...[
                          Padding(
                            padding: const EdgeInsets.only(top: 8, bottom: 4),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    entry.key,
                                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                          fontWeight: FontWeight.bold,
                                        ),
                                  ),
                                ),
                                Text(
                                  currency.format(BomGrouping.subtotalFor(entry.value)),
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                              ],
                            ),
                          ),
                          ...entry.value.map(
                            (item) => ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(item.name),
                              subtitle: Text(
                                '${item.quantity.toStringAsFixed(2)} ${item.unit} × '
                                '${currency.format(item.unitPrice)}',
                              ),
                              trailing: Text(currency.format(item.amount)),
                            ),
                          ),
                          const Divider(height: 16),
                        ],
                      ],
                    ),
                  ),
                  const Divider(),
                  _SummaryRow(label: '小计', value: currency.format(result.subtotal)),
                  _SummaryRow(label: '折扣', value: '-${currency.format(result.discount)}'),
                  _SummaryRow(
                    label: '总计',
                    value: currency.format(result.total),
                    bold: true,
                  ),
                ],
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('$e')),
          ),
        );
      },
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.bold = false,
  });

  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final style = bold
        ? Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)
        : Theme.of(context).textTheme.bodyLarge;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: style),
          Text(value, style: style),
        ],
      ),
    );
  }
}
