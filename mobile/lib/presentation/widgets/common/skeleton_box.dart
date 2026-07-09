// lib/presentation/widgets/common/skeleton_box.dart

import 'package:flutter/material.dart';
import '../../../core/constants/app_constants.dart';

class SkeletonBox extends StatelessWidget {
  final double height;

  const SkeletonBox({super.key, this.height = 100});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
    );
  }
}
