import 'package:crud/models/expense.dart';
import 'package:crud/services/expense_database.dart';
import 'package:crud/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

/// Vista de detalle: permite crear un gasto nuevo o editar/eliminar uno existente.
class ExpenseDetailsView extends StatefulWidget {
  const ExpenseDetailsView({super.key, this.expenseId});

  /// Si es null, se crea un gasto nuevo; si no, se edita el existente.
  final int? expenseId;

  @override
  State<ExpenseDetailsView> createState() => _ExpenseDetailsViewState();
}

class _ExpenseDetailsViewState extends State<ExpenseDetailsView> {
  final ExpenseDatabase expenseDatabase = ExpenseDatabase.instance;
  final _formKey = GlobalKey<FormState>();

  final TextEditingController titleController = TextEditingController();
  final TextEditingController amountController = TextEditingController();

  String category = ExpenseCategories.all.first;
  DateTime selectedDate = DateTime.now();

  ExpenseModel? expense;
  bool isLoading = false;
  bool get isNewExpense => widget.expenseId == null;

  @override
  void initState() {
    super.initState();
    _loadExpense();
  }

  @override
  void dispose() {
    titleController.dispose();
    amountController.dispose();
    super.dispose();
  }

  /// Carga el gasto desde la base de datos cuando se está editando.
  Future<void> _loadExpense() async {
    if (isNewExpense) return;
    final value = await expenseDatabase.read(widget.expenseId!);
    setState(() {
      expense = value;
      titleController.text = value.title;
      amountController.text = value.amount.toStringAsFixed(2);
      category = value.category;
      selectedDate = value.createdTime;
    });
  }

  /// Crea o actualiza el gasto según corresponda.
  Future<void> _saveExpense() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => isLoading = true);

    final model = ExpenseModel(
      title: titleController.text.trim(),
      amount: double.parse(amountController.text.replaceAll(',', '.')),
      category: category,
      createdTime: selectedDate,
    );

    if (isNewExpense) {
      await expenseDatabase.create(model);
    } else {
      model.id = expense!.id;
      await expenseDatabase.update(model);
    }

    if (!mounted) return;
    Navigator.pop(context);
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => selectedDate = DateTime(
            picked.year,
            picked.month,
            picked.day,
            selectedDate.hour,
            selectedDate.minute,
          ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(isNewExpense ? 'Nuevo gasto' : 'Editar gasto'),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildAmountField(),
                      const SizedBox(height: 24),
                      _label('Descripción'),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: titleController,
                        decoration: _inputDecoration('Ej. Café, Uber, Súper...'),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Ingresa una descripción'
                            : null,
                      ),
                      const SizedBox(height: 24),
                      _label('Categoría'),
                      const SizedBox(height: 8),
                      _buildCategorySelector(),
                      const SizedBox(height: 24),
                      _label('Fecha'),
                      const SizedBox(height: 8),
                      _buildDatePicker(),
                      const SizedBox(height: 36),
                      _buildSaveButton(),
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  Widget _buildAmountField() {
    return Center(
      child: Column(
        children: [
          const Text('Monto (S/)',
              style: TextStyle(color: AppColors.textSecondary)),
          const SizedBox(height: 8),
          IntrinsicWidth(
            child: TextFormField(
              controller: amountController,
              textAlign: TextAlign.center,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
              ],
              style: const TextStyle(
                color: AppColors.accent,
                fontSize: 44,
                fontWeight: FontWeight.bold,
              ),
              decoration: const InputDecoration(
                prefixText: 'S/ ',
                prefixStyle: TextStyle(
                  color: AppColors.accent,
                  fontSize: 44,
                  fontWeight: FontWeight.bold,
                ),
                hintText: '0.00',
                hintStyle:
                    TextStyle(color: AppColors.textSecondary, fontSize: 44),
                border: InputBorder.none,
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return 'Ingresa un monto';
                final parsed = double.tryParse(v.replaceAll(',', '.'));
                if (parsed == null || parsed <= 0) return 'Monto inválido';
                return null;
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategorySelector() {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: ExpenseCategories.all.map((c) {
        final selected = c == category;
        return GestureDetector(
          onTap: () => setState(() => category = c),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: selected ? AppColors.accent : AppColors.surface,
              borderRadius: BorderRadius.circular(30),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(categoryIcon(c),
                    size: 16,
                    color: selected ? Colors.black : AppColors.textSecondary),
                const SizedBox(width: 6),
                Text(
                  c,
                  style: TextStyle(
                    color: selected ? Colors.black : AppColors.textPrimary,
                    fontWeight:
                        selected ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildDatePicker() {
    return InkWell(
      onTap: _pickDate,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            const Icon(Icons.calendar_today_outlined,
                size: 18, color: AppColors.accent),
            const SizedBox(width: 12),
            Text(
              DateFormat('EEEE d \'de\' MMMM, y', 'es').format(selectedDate),
              style: const TextStyle(color: AppColors.textPrimary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSaveButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.accent,
          foregroundColor: Colors.black,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(30)),
        ),
        onPressed: _saveExpense,
        child: Text(
          isNewExpense ? 'Guardar gasto' : 'Actualizar gasto',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
      ),
    );
  }

  Widget _label(String text) => Text(
        text,
        style: const TextStyle(
          color: AppColors.textSecondary,
          fontWeight: FontWeight.w600,
        ),
      );

  InputDecoration _inputDecoration(String hint) => InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: AppColors.textSecondary),
        filled: true,
        fillColor: AppColors.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      );
}

/// Devuelve un ícono representativo para cada categoría.
IconData categoryIcon(String category) {
  switch (category) {
    case 'Comida':
      return Icons.restaurant;
    case 'Transporte':
      return Icons.directions_bus;
    case 'Compras':
      return Icons.shopping_bag;
    case 'Ocio':
      return Icons.sports_esports;
    case 'Salud':
      return Icons.favorite;
    case 'Servicios':
      return Icons.receipt_long;
    default:
      return Icons.category;
  }
}
