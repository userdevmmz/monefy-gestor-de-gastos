import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/app_theme.dart';
import '../core/monedas.dart';
import '../providers/moneda_provider.dart';

/// Abre la lista de monedas. Se puede llamar desde cualquier pantalla.
void mostrarSelectorMoneda(BuildContext context) {
  final proveedor = context.read<MonedaProvider>();
  final mensajero = ScaffoldMessenger.of(context);
  showModalBottomSheet(
    context: context,
    backgroundColor: context.superficie,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 16),
          Text('Elige tu moneda',
              style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final m in Moneda.todas)
                  ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppColors.primarySoft,
                      child: Text(m.simbolo,
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primary)),
                    ),
                    title: Text(m.nombre),
                    subtitle: Text(m.codigo),
                    trailing: m.codigo == Moneda.actual.codigo
                        ? Icon(Icons.check_circle, color: AppColors.primary)
                        : null,
                    onTap: () async {
                      Navigator.pop(ctx);
                      final error = await proveedor.cambiar(m);
                      if (error != null) mensajero.showSnackBar(SnackBar(content: Text(error)));
                    },
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}