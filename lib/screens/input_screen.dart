import 'package:flutter/material.dart';

import 'package:kost/models/expense_model.dart';
import 'package:kost/screens/form_expense_screen.dart';

/// Layar input Phase 2 (FR-04 & FR-08) yang membungkus `FormExpenseScreen`.
class InputScreen extends StatelessWidget {
  const InputScreen({super.key, this.existingExpense});

  final ExpenseModel? existingExpense;

  @override
  Widget build(BuildContext context) {
    return FormExpenseScreen(existingExpense: existingExpense);
  }
}
