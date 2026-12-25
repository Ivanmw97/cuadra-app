import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/art/art_painter.dart';
import '../../core/art/art_specs.dart';
import '../../core/format/money.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/icons.dart';
import '../../core/ui/page.dart';
import '../../core/ui/widgets.dart';
import '../../domain/models/goal.dart';
import '../../providers/providers.dart';
import 'goal_form.dart';

class GoalsScreen extends ConsumerWidget {
  const GoalsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final goals = ref.watch(goalsProvider).items;
    final saved = goals.fold(0, (s, g) => s + g.savedCents);
    final target = goals.fold(0, (s, g) => s + g.targetCents);

    Widget total(String label, String value, {Color? color}) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 12, color: c.muted)),
          const SizedBox(height: 2),
          Text(
            value,
            style: displayStyle(19, weight: FontWeight.w600, color: color),
          ),
        ],
      ),
    );

    return PageScaffold(
      title: 'Ahorros',
      subtitle: 'Metas con nombre y cuánto llevas de cada una.',
      trailing: RoundButton(icon: Icons.add, tooltip: 'Nueva meta', primary: true, onTap: () => showGoalForm(context)),
      children: [
        if (goals.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 40),
            child: Column(
              children: [
                const EmptyState(
                  icon: Icons.savings_outlined,
                  title: 'Aún no tienes metas de ahorro',
                  text: 'Crea una meta, como un viaje, un colchón o un regalo, y ve sumando lo que apartas. Es opcional.',
                ),
                AppButton(label: 'Crear la primera', icon: Icons.add, onPressed: () => showGoalForm(context)),
              ],
            ),
          )
        else ...[
          AppCard(
            child: Row(
              children: [
                total('Ahorrado', formatMoney(saved), color: c.accent),
                total('Objetivo', formatMoney(target)),
                total('Progreso', '${target > 0 ? (saved / target * 100).round() : 0} %'),
              ],
            ),
          ),
          for (final goal in goals) _GoalCard(goal: goal),
        ],
      ],
    );
  }
}

class _GoalCard extends StatelessWidget {
  const _GoalCard({required this.goal});

  final Goal goal;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final skin = goal.skin ?? artByKey(ArtSet.goal, goal.id).id;
    return Container(
      padding: const EdgeInsets.fromLTRB(6, 6, 6, 8),
      decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(28), boxShadow: c.shadow),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ArtSurface(
            set: ArtSet.goal,
            id: skin,
            radius: 22,
            height: 140,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(color: const Color(0x33FFFFFF), borderRadius: BorderRadius.circular(14)),
                      child: Icon(iconData(goal.icon ?? 'hucha'), size: 20),
                    ),
                    if (goal.reached)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: const Color(0x40FFFFFF), borderRadius: BorderRadius.circular(12)),
                        child: const Text('Conseguida', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                      ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      goal.name,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                    ),
                    Text(
                      '${goal.percent.round()} %',
                      style: displayStyle(34, weight: FontWeight.w600, color: DefaultTextStyle.of(context).style.color),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppProgressBar(percent: goal.percent),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        '${formatMoney(goal.savedCents)} de ${formatMoney(goal.targetCents)}',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 13, color: c.muted),
                      ),
                    ),
                    if (goal.targetCents > goal.savedCents) ...[
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'Faltan ${formatMoney(goal.targetCents - goal.savedCents)}',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                        ),
                      ),
                    ],
                  ],
                ),
                if (goal.monthlyCents != null && goal.monthlyCents! > 0) ...[
                  const SizedBox(height: 8),
                  Text(
                    '${formatMoney(goal.monthlyCents!)}/mes · día ${goal.contribDay ?? 1}',
                    style: TextStyle(fontSize: 12, color: c.muted),
                  ),
                ],
                const SizedBox(height: 4),
                Wrap(
                  alignment: WrapAlignment.end,
                  children: [
                    AppButton(
                      label: 'Editar',
                      kind: ButtonKind.ghost,
                      onPressed: () => showGoalForm(context, editing: goal),
                    ),
                    AppButton(
                      label: 'Retirar',
                      kind: ButtonKind.ghost,
                      onPressed: goal.savedCents == 0 ? null : () => showGoalMove(context, goal, deposit: false),
                    ),
                    AppButton(
                      label: 'Aportar',
                      kind: ButtonKind.secondary,
                      icon: Icons.add,
                      onPressed: () => showGoalMove(context, goal, deposit: true),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
