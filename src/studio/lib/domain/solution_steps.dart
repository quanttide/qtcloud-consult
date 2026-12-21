import 'package:quanttide_consult/quanttide_consult.dart';

import 'consultation.dart';

/// 从方案正文的 `## 处方` 里取编号步骤：一行一步，去掉 Markdown 加粗标记。
List<String> prescriptionStepsOf(String content) {
  final out = <String>[];
  var inPrescription = false;
  for (final line in content.split('\n')) {
    final heading = _parseHeading(line);
    if (heading != null) {
      if (heading.$1 <= 2) {
        inPrescription = heading.$1 == 2 && heading.$2 == '处方';
      }
      continue;
    }
    if (!inPrescription) {
      continue;
    }
    final match = RegExp(r'^\s*\d+\.\s+(.*)$').firstMatch(line);
    if (match == null) {
      continue;
    }
    final text = match.group(1)!.replaceAll('**', '').trim();
    if (text.isNotEmpty) {
      out.add(text);
    }
  }
  return out;
}

/// 方案的初始实施步骤：优先处方里的编号步骤，没有就退回验收标准。
List<String> stepsForSolution(Solution solution) {
  final steps = prescriptionStepsOf(solution.content);
  return steps.isEmpty ? solution.criteria : steps;
}

/// 一条咨询的实际实施步骤：本单存的步骤优先；旧数据退回方案步骤。
List<String> effectiveSteps(Consultation item, Solution? solution) {
  if (item.steps.isNotEmpty) {
    return item.steps;
  }
  if (solution == null) {
    return const <String>[];
  }
  return stepsForSolution(solution);
}

(int, String)? _parseHeading(String line) {
  final trimmed = line.trimLeft();
  if (!trimmed.startsWith('#')) {
    return null;
  }
  var level = 0;
  while (level < trimmed.length && trimmed[level] == '#') {
    level++;
  }
  if (level > 6) {
    return null;
  }
  final rest = trimmed.substring(level);
  if (rest.isNotEmpty && !rest.startsWith(' ') && !rest.startsWith('\t')) {
    return null;
  }
  return (level, rest.trim());
}
