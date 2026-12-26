import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/models/movement.dart';
import '../transactions/movement_form.dart';

// Hoja de nuevo movimiento y de edición. Se abre en el navegador raíz, por encima de la barra flotante y del botón +, que quedan cubiertos y sin pulsar
// hasta que se cierra; por eso aquí no hay hueco que reservar para ellos, solo el área segura del sistema.
Future<void> showMovementSheet(BuildContext context, {Movement? editing, MovementType initialType = MovementType.expense}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    // La hoja dibuja su propia asa: la del tema quedaría flotando por encima de ella.
    showDragHandle: false,
    backgroundColor: Colors.transparent,
    elevation: 0,
    barrierColor: const Color(0x730A140F),
    builder: (sheetContext) => _MovementSheet(initialType: initialType, editing: editing),
  );
}

class _MovementSheet extends StatelessWidget {
  const _MovementSheet({required this.initialType, this.editing});

  final MovementType initialType;
  final Movement? editing;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final media = MediaQuery.of(context);
    final compact = media.size.height < 720;
    // Con el teclado abierto la hoja se queda con el alto que sobra por encima de él.
    final available = media.size.height - media.padding.top - 8 - media.viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: SizedBox(
        height: available.clamp(0.0, 740.0),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(36)),
            boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 40, offset: Offset(0, -12))],
          ),
          child: Column(
            children: [
              SizedBox(height: compact ? 8 : 12),
              Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 40,
                    height: 5,
                    decoration: BoxDecoration(color: c.line, borderRadius: BorderRadius.circular(3)),
                  ),
                  if (editing != null)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Padding(
                        padding: const EdgeInsets.only(left: 20, top: 14),
                        child: Text('Editar movimiento', style: displayStyle(18)),
                      ),
                    ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: IconButton(
                        tooltip: 'Cerrar',
                        icon: const Icon(Icons.close),
                        constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: compact ? 4 : 10),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: MovementForm(
                    editing: editing,
                    initialType: initialType,
                    // En pantallas altas la edición también cabe sin desplazar; en las bajas el cuerpo se desplaza y Guardar queda fijo.
                    expandKeypad: editing == null || media.size.height >= 720,
                    onDone: () => Navigator.of(context).pop(),
                    fillHeight: true,
                    // Sin barra flotante debajo: solo el área segura (o el teclado, que ya recorta la hoja) y 16 dp.
                    bottomReserve: media.viewPadding.bottom + 16,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
