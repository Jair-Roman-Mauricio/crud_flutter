import 'package:crud/models/expense.dart';
import 'package:crud/services/auth_service.dart';
import 'package:crud/services/currency_api.dart';
import 'package:crud/services/expense_database.dart';
import 'package:crud/services/settings_service.dart';
import 'package:crud/theme.dart';
import 'package:crud/views/auth_view.dart';
import 'package:crud/views/expense_details_view.dart';
import 'package:crud/views/wishlist_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

/// Vista principal: muestra el total del mes y la lista de transacciones.
class ExpensesView extends StatefulWidget {
  const ExpensesView({super.key});

  @override
  State<ExpensesView> createState() => _ExpensesViewState();
}

class _ExpensesViewState extends State<ExpensesView> {
  final ExpenseDatabase expenseDatabase = ExpenseDatabase.instance;
  final CurrencyApi currencyApi = CurrencyApi.instance;
  final SettingsService settingsService = SettingsService.instance;

  List<ExpenseModel> expenses = [];
  double monthlyLimit = 0.0;
  bool isLoading = true;
  String userEmail = '';

  /// Porcentaje del límite a partir del cual se avisa al usuario.
  static const double _warnThreshold = 0.8;

  final _money = NumberFormat.currency(locale: 'es_PE', symbol: 'S/ ');

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  /// Carga los gastos y el límite mensual.
  Future<void> _refresh() async {
    setState(() => isLoading = true);
    try {
      final value = await expenseDatabase.readAll();
      final limit = await settingsService.getMonthlyLimit();
      final email = await AuthService.instance.getLoggedUserEmail() ?? '';
      if (!mounted) return;
      setState(() {
        expenses = value;
        monthlyLimit = limit;
        userEmail = email;
        isLoading = false;
      });
    } catch (_) {
      // Si la base de datos no está disponible, mostramos la lista vacía
      // en lugar de dejar la app bloqueada.
      if (!mounted) return;
      setState(() {
        expenses = [];
        isLoading = false;
      });
    }
  }

  /// Total acumulado del mes en curso.
  double get _monthlyTotal {
    final now = DateTime.now();
    return expenses
        .where((e) =>
            e.createdTime.year == now.year &&
            e.createdTime.month == now.month)
        .fold(0.0, (sum, e) => sum + e.amount);
  }

  /// Proporción gastada respecto al límite (0.0 a 1.0+). 0 si no hay límite.
  double get _limitProgress =>
      monthlyLimit > 0 ? _monthlyTotal / monthlyLimit : 0.0;

  bool get _hasLimit => monthlyLimit > 0;
  bool get _isOverLimit => _hasLimit && _monthlyTotal > monthlyLimit;
  bool get _isNearLimit =>
      _hasLimit && !_isOverLimit && _limitProgress >= _warnThreshold;

  /// Navega a la vista de detalle (crear o editar) y refresca al volver.
  Future<void> _openDetails({int? id}) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ExpenseDetailsView(expenseId: id)),
    );
    await _refresh();
    _maybeWarnAboutLimit();
  }

  /// Muestra un aviso si tras registrar/editar un gasto el usuario está cerca
  /// de su límite mensual o ya lo superó.
  void _maybeWarnAboutLimit() {
    if (!mounted || !_hasLimit) return;

    String? message;
    Color color = AppColors.accent;
    if (_isOverLimit) {
      message =
          '¡Superaste tu límite mensual de ${_money.format(monthlyLimit)}!';
      color = AppColors.danger;
    } else if (_isNearLimit) {
      final pct = (_limitProgress * 100).round();
      message =
          'Cuidado: llevas $pct% de tu límite mensual. Modera tus gastos.';
      color = Colors.orange;
    }

    if (message == null) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message,
              style: const TextStyle(
                  color: Colors.black, fontWeight: FontWeight.w600)),
          backgroundColor: color,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 4),
        ),
      );
  }

  /// Diálogo para definir o editar el límite mensual de gasto.
  Future<void> _editMonthlyLimit() async {
    final controller = TextEditingController(
      text: _hasLimit ? monthlyLimit.toStringAsFixed(2) : '',
    );

    final result = await showDialog<double>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Límite mensual de gasto'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Define cuánto quieres gastar como máximo este mes. Te avisaremos cuando te acerques.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              autofocus: true,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
              ],
              decoration: const InputDecoration(
                prefixText: 'S/ ',
                hintText: '0.00',
              ),
            ),
          ],
        ),
        actions: [
          if (_hasLimit)
            TextButton(
              onPressed: () => Navigator.pop(context, 0.0),
              child: const Text('Quitar límite',
                  style: TextStyle(color: AppColors.danger)),
            ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () {
              final parsed =
                  double.tryParse(controller.text.replaceAll(',', '.'));
              Navigator.pop(context, parsed ?? monthlyLimit);
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );

    if (result == null) return;
    await settingsService.setMonthlyLimit(result);
    await _refresh();
    _maybeWarnAboutLimit();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _refresh,
                color: AppColors.accent,
                child: CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(child: _buildHeader()),
                    SliverToBoxAdapter(child: _buildTotalCard()),
                    SliverToBoxAdapter(child: _buildListHeader()),
                    expenses.isEmpty
                        ? SliverFillRemaining(
                            hasScrollBody: false,
                            child: _buildEmptyState(),
                          )
                        : _buildList(),
                    const SliverToBoxAdapter(child: SizedBox(height: 90)),
                  ],
                ),
              ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openDetails(),
        icon: const Icon(Icons.add),
        label: const Text('Nuevo gasto',
            style: TextStyle(fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildHeader() {
    final displayName = userEmail.isNotEmpty
        ? '${userEmail.split('@')[0][0].toUpperCase()}${userEmail.split('@')[0].substring(1)}'
        : 'Usuario';

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Hola, $displayName',
                  style: const TextStyle(
                      color: AppColors.textSecondary, fontSize: 16)),
              const Text(
                'Mis gastos',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.card_giftcard, color: AppColors.accent),
                tooltip: 'Lista de deseos',
                onPressed: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const WishlistView()),
                  );
                },
              ),
              IconButton(
                icon: const Icon(Icons.logout_rounded, color: AppColors.danger),
                tooltip: 'Cerrar sesión',
                onPressed: () async {
                  await AuthService.instance.logout();
                  if (!mounted) return;
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(builder: (_) => const AuthView()),
                  );
                },
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.account_balance_wallet_outlined,
                    color: AppColors.accent),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Color que representa el estado del límite (verde / naranja / rojo).
  Color get _statusColor {
    if (_isOverLimit) return AppColors.danger;
    if (_isNearLimit) return Colors.orange;
    return AppColors.accent;
  }

  /// Tarjeta con el total del mes, el límite mensual y la conversión (API).
  Widget _buildTotalCard() {
    final monthName =
        DateFormat('MMMM y', 'es').format(DateTime.now());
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
        border: Border.all(color: _statusColor.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Total gastado · $monthName',
              style: const TextStyle(color: AppColors.textSecondary)),
          const SizedBox(height: 10),
          Text(
            _money.format(_monthlyTotal),
            style: TextStyle(
              color: _statusColor,
              fontSize: 40,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${expenses.length} transacciones registradas',
            style: const TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          _buildLimitSection(),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.accent,
                side: const BorderSide(color: AppColors.accent),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30)),
              ),
              onPressed: _monthlyTotal > 0 ? _showCurrencyConversion : null,
              icon: const Icon(Icons.currency_exchange, size: 18),
              label: const Text('Convertir a otra moneda'),
            ),
          ),
        ],
      ),
    );
  }

  /// Sección de límite mensual: barra de progreso + aviso, o invitación a
  /// configurarlo si aún no existe.
  Widget _buildLimitSection() {
    if (!_hasLimit) {
      return InkWell(
        onTap: _editMonthlyLimit,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: const [
              Icon(Icons.flag_outlined, size: 18, color: AppColors.accent),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Configura un límite mensual de gasto',
                  style: TextStyle(color: AppColors.accent),
                ),
              ),
              Icon(Icons.chevron_right, color: AppColors.accent),
            ],
          ),
        ),
      );
    }

    final pct = (_limitProgress * 100).clamp(0, 999).round();
    final remaining = monthlyLimit - _monthlyTotal;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Límite: ${_money.format(monthlyLimit)} · $pct% usado',
                style: const TextStyle(
                    color: AppColors.textSecondary, fontSize: 13),
              ),
            ),
            GestureDetector(
              onTap: _editMonthlyLimit,
              child: const Icon(Icons.edit,
                  size: 16, color: AppColors.textSecondary),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: _limitProgress.clamp(0.0, 1.0).toDouble(),
            minHeight: 10,
            backgroundColor: AppColors.background,
            valueColor: AlwaysStoppedAnimation(_statusColor),
          ),
        ),
        if (_isOverLimit || _isNearLimit) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(
                _isOverLimit ? Icons.error_outline : Icons.warning_amber_rounded,
                size: 18,
                color: _statusColor,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _isOverLimit
                      ? 'Superaste tu límite por ${_money.format(-remaining)}. ¡Ten cuidado!'
                      : 'Estás cerca del límite. Te quedan ${_money.format(remaining)}.',
                  style: TextStyle(
                      color: _statusColor,
                      fontSize: 13,
                      fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  /// Consulta la API externa y muestra el total convertido a otras monedas.
  Future<void> _showCurrencyConversion() async {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: FutureBuilder<Map<String, double>>(
            future: currencyApi.fetchRates(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const SizedBox(
                  height: 160,
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              if (snapshot.hasError) {
                return SizedBox(
                  height: 160,
                  child: Center(
                    child: Text(
                      'No se pudo conectar con la API de cambio.\n${snapshot.error}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.danger),
                    ),
                  ),
                );
              }

              final rates = snapshot.data!;
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Total del mes en otras monedas',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Total en soles (S/) convertido · datos de open.er-api.com',
                    style: TextStyle(
                        color: AppColors.textSecondary, fontSize: 12),
                  ),
                  const SizedBox(height: 16),
                  ...rates.entries.map((e) {
                    final converted = _monthlyTotal * e.value;
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.attach_money,
                                  size: 18, color: AppColors.accent),
                              const SizedBox(width: 6),
                              Text(e.key,
                                  style: const TextStyle(
                                      color: AppColors.textPrimary,
                                      fontWeight: FontWeight.bold)),
                            ],
                          ),
                          Text(
                            '${converted.toStringAsFixed(2)} ${e.key}',
                            style: const TextStyle(
                                color: AppColors.accent,
                                fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    );
                  }),
                  const SizedBox(height: 12),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildListHeader() {
    return const Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 8),
      child: Text(
        'Transacciones',
        style: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildList() {
    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, index) {
          final e = expenses[index];
          return _buildExpenseTile(e);
        },
        childCount: expenses.length,
      ),
    );
  }

  Widget _buildExpenseTile(ExpenseModel e) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => _openDetails(id: e.id),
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
                  child: Icon(categoryIcon(e.category),
                      color: AppColors.accent),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        e.title,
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
                        '${e.category} · ${DateFormat('d MMM', 'es').format(e.createdTime)}',
                        style: const TextStyle(
                            color: AppColors.textSecondary, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                Text(
                  '- ${_money.format(e.amount)}',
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
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.receipt_long,
              size: 64, color: AppColors.textSecondary.withValues(alpha: 0.5)),
          const SizedBox(height: 16),
          const Text(
            'Aún no hay gastos registrados',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 16),
          ),
          const SizedBox(height: 4),
          const Text(
            'Toca "Nuevo gasto" para empezar',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
        ],
      ),
    );
  }
}
