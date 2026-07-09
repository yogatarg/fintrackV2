// lib/presentation/screens/budget_saving_tab.dart

import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import 'budget/budget_list_screen.dart';
import 'saving_goal/saving_goal_list_screen.dart';

class BudgetSavingTab extends StatelessWidget {
  const BudgetSavingTab({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Budget & Tabungan'),
          bottom: const TabBar(
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.textMuted,
            indicatorColor: AppColors.primary,
            tabs: [
              Tab(text: 'Budget'),
              Tab(text: 'Tabungan'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            BudgetListScreen(),
            SavingGoalListScreen(),
          ],
        ),
      ),
    );
  }
}
