import 'package:crud/models/wish.dart';
import 'package:crud/services/wish_database.dart';
import 'package:crud/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Vista de detalle de un deseo: crear, editar o eliminar una compra futura.
class WishDetailsView extends StatefulWidget {
  const WishDetailsView({super.key, this.wishId});

  /// Si es null, se crea un deseo nuevo; si no, se edita el existente.
  final int? wishId;

  @override
  State<WishDetailsView> createState() => _WishDetailsViewState();
}

class _WishDetailsViewState extends State<WishDetailsView> {
  final WishDatabase wishDatabase = WishDatabase.instance;
  final _formKey = GlobalKey<FormState>();

  final TextEditingController titleController = TextEditingController();
  final TextEditingController priceController = TextEditingController();
  final TextEditingController noteController = TextEditingController();

  WishModel? wish;
  bool isLoading = false;
  bool get isNewWish => widget.wishId == null;

  @override
  void initState() {
    super.initState();
    _loadWish();
  }

  @override
  void dispose() {
    titleController.dispose();
    priceController.dispose();
    noteController.dispose();
    super.dispose();
  }

  /// Carga el deseo desde la base de datos cuando se está editando.
  Future<void> _loadWish() async {
    if (isNewWish) return;
    final value = await wishDatabase.read(widget.wishId!);
    setState(() {
      wish = value;
      titleController.text = value.title;
      priceController.text = value.price.toStringAsFixed(2);
      noteController.text = value.note ?? '';
    });
  }

  /// Crea o actualiza el deseo según corresponda.
  Future<void> _saveWish() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => isLoading = true);

    final note = noteController.text.trim();
    final model = WishModel(
      title: titleController.text.trim(),
      price: double.parse(priceController.text.replaceAll(',', '.')),
      note: note.isEmpty ? null : note,
      createdTime: wish?.createdTime ?? DateTime.now(),
    );

    if (isNewWish) {
      await wishDatabase.create(model);
    } else {
      model.id = wish!.id;
      await wishDatabase.update(model);
    }

    if (!mounted) return;
    Navigator.pop(context);
  }

  /// Elimina el deseo. Es seguro: no afecta los balances reales.
  Future<void> _deleteWish() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Eliminar deseo'),
        content: const Text(
            '¿Quitar esta compra de tu lista de deseos? No afecta tus gastos reales.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Eliminar',
                style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );

    if (confirm != true) return;
    await wishDatabase.delete(wish!.id!);
    if (!mounted) return;
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(isNewWish ? 'Nuevo deseo' : 'Editar deseo'),
        actions: [
          if (!isNewWish)
            IconButton(
              tooltip: 'Eliminar',
              onPressed: _deleteWish,
              icon: const Icon(Icons.delete_outline, color: AppColors.danger),
            ),
        ],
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
                      _buildPriceField(),
                      const SizedBox(height: 24),
                      _label('¿Qué quieres comprar?'),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: titleController,
                        decoration: _inputDecoration(
                            'Ej. Laptop nueva, viaje, audífonos...'),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Ingresa una descripción'
                            : null,
                      ),
                      const SizedBox(height: 24),
                      _label('Nota (opcional)'),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: noteController,
                        maxLines: 3,
                        decoration: _inputDecoration(
                            'Ej. Esperar a las ofertas de fin de mes'),
                      ),
                      const SizedBox(height: 36),
                      _buildSaveButton(),
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  Widget _buildPriceField() {
    return Center(
      child: Column(
        children: [
          const Text('Precio estimado (S/)',
              style: TextStyle(color: AppColors.textSecondary)),
          const SizedBox(height: 8),
          IntrinsicWidth(
            child: TextFormField(
              controller: priceController,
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
                if (v == null || v.trim().isEmpty) return 'Ingresa un precio';
                final parsed = double.tryParse(v.replaceAll(',', '.'));
                if (parsed == null || parsed <= 0) return 'Precio inválido';
                return null;
              },
            ),
          ),
        ],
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
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        ),
        onPressed: _saveWish,
        child: Text(
          isNewWish ? 'Agregar a la lista' : 'Actualizar deseo',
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
