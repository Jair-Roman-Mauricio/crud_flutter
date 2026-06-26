import 'package:crud/models/wish.dart';
import 'package:crud/services/wish_database.dart';
import 'package:crud/theme.dart';
import 'package:crud/views/wish_details_view.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Lista de Deseos / Simulador de Gastos.
///
/// Permite anotar compras futuras (hipotéticas) para planificar el dinero.
/// Estos deseos NO afectan los balances reales y se pueden eliminar libremente.
class WishlistView extends StatefulWidget {
  const WishlistView({super.key});

  @override
  State<WishlistView> createState() => _WishlistViewState();
}

class _WishlistViewState extends State<WishlistView> {
  final WishDatabase wishDatabase = WishDatabase.instance;

  List<WishModel> wishes = [];
  bool isLoading = true;

  final _money = NumberFormat.currency(locale: 'es_PE', symbol: 'S/ ');

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  /// Carga todos los deseos desde la base de datos.
  Future<void> _refresh() async {
    setState(() => isLoading = true);
    try {
      final value = await wishDatabase.readAll();
      if (!mounted) return;
      setState(() {
        wishes = value;
        isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        wishes = [];
        isLoading = false;
      });
    }
  }

  /// Total estimado de todos los deseos.
  double get _estimatedTotal =>
      wishes.fold(0.0, (sum, w) => sum + w.price);

  /// Navega a la vista de detalle (crear o editar) y refresca al volver.
  Future<void> _openDetails({int? id}) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => WishDetailsView(wishId: id)),
    );
    _refresh();
  }

  /// Elimina un deseo directamente (deslizar para borrar).
  Future<void> _deleteWish(WishModel wish) async {
    await wishDatabase.delete(wish.id!);
    await _refresh();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('"${wish.title}" eliminado de tu lista'),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lista de deseos'),
      ),
      body: SafeArea(
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  _buildTotalCard(),
                  Expanded(
                    child: wishes.isEmpty
                        ? _buildEmptyState()
                        : RefreshIndicator(
                            onRefresh: _refresh,
                            color: AppColors.accent,
                            child: ListView.builder(
                              padding: const EdgeInsets.only(bottom: 90),
                              itemCount: wishes.length,
                              itemBuilder: (context, index) =>
                                  _buildWishTile(wishes[index]),
                            ),
                          ),
                  ),
                ],
              ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openDetails(),
        icon: const Icon(Icons.add),
        label: const Text('Nuevo deseo',
            style: TextStyle(fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildTotalCard() {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.surfaceAlt, AppColors.surface],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.accent.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Costo estimado de mis deseos',
              style: TextStyle(color: AppColors.textSecondary)),
          const SizedBox(height: 10),
          Text(
            _money.format(_estimatedTotal),
            style: const TextStyle(
              color: AppColors.accent,
              fontSize: 40,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${wishes.length} cosas que quieres comprar',
            style: const TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 10),
          const Text(
            'Son compras hipotéticas: no afectan tus gastos reales.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildWishTile(WishModel wish) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      child: Dismissible(
        key: ValueKey(wish.id),
        direction: DismissDirection.endToStart,
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 24),
          decoration: BoxDecoration(
            color: AppColors.danger,
            borderRadius: BorderRadius.circular(18),
          ),
          child: const Icon(Icons.delete, color: Colors.white),
        ),
        onDismissed: (_) => _deleteWish(wish),
        child: Material(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => _openDetails(id: wish.id),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceAlt,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.shopping_cart_outlined,
                        color: AppColors.accent),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          wish.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          wish.note?.isNotEmpty == true
                              ? wish.note!
                              : 'Compra deseada',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: AppColors.textSecondary, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    _money.format(wish.price),
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.card_giftcard,
              size: 64, color: AppColors.textSecondary.withValues(alpha: 0.5)),
          const SizedBox(height: 16),
          const Text(
            'Tu lista de deseos está vacía',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 16),
          ),
          const SizedBox(height: 4),
          const Text(
            'Anota lo que quieres comprar para planificar tu dinero',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
        ],
      ),
    );
  }
}
