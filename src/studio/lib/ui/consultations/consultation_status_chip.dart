import 'package:flutter/material.dart';

import '../../domain/consultation.dart';

/// 咨询四态的小徽标：咨询页与实施页共用。
class ConsultationStatusChip extends StatelessWidget {
  /// 构造状态徽标。
  const ConsultationStatusChip({super.key, required this.status});

  /// 要展示的状态。
  final ConsultationStatus status;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch (status) {
      ConsultationStatus.pending => (
        const Color(0xFFFFF1DD),
        const Color(0xFF965810),
      ),
      ConsultationStatus.inProgress => (
        const Color(0xFFEAF0FB),
        const Color(0xFF405E97),
      ),
      ConsultationStatus.verifying => (
        const Color(0xFFEFEAFB),
        const Color(0xFF6D539A),
      ),
      ConsultationStatus.resolved => (
        const Color(0xFFE4F3E9),
        const Color(0xFF137053),
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        status.label,
        style: TextStyle(color: foreground, fontSize: 12),
      ),
    );
  }
}
