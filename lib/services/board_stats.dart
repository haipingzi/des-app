import '../domain/entities/cabinet.dart';
import '../domain/entities/enums.dart';

/// 板件类型统计与摘要文本。
abstract final class BoardStats {
  static Map<BoardType, int> countByType(List<Board> boards) {
    final counts = <BoardType, int>{};
    for (final board in boards) {
      counts[board.type] = (counts[board.type] ?? 0) + 1;
    }
    return counts;
  }

  static String summarize(List<Board> boards) {
    if (boards.isEmpty) return '无板件';
    final counts = countByType(boards);
    return counts.entries.map((e) => '${e.key.label}×${e.value}').join(' ');
  }

  static Map<BoardType, int> projectTotals(List<Cabinet> cabinets) {
    final totals = <BoardType, int>{};
    for (final cabinet in cabinets) {
      for (final entry in countByType(cabinet.boards).entries) {
        totals[entry.key] = (totals[entry.key] ?? 0) + entry.value;
      }
    }
    return totals;
  }

  static String summarizeProject(List<Cabinet> cabinets) {
    if (cabinets.isEmpty) return '无板件';
    final totals = projectTotals(cabinets);
    return totals.entries.map((e) => '${e.key.label}×${e.value}').join(' · ');
  }
}
