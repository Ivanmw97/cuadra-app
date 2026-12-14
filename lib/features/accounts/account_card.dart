import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';

import '../../core/banks.dart';
import '../../core/format/money.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/icons.dart';
import '../../domain/models/account.dart';

class AccountCard extends StatelessWidget {
  const AccountCard({super.key, required this.account, required this.balance, required this.onTap});

  final Account account;
  final int balance;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Opacity(
      opacity: account.archived ? 0.6 : 1,
      child: Material(
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(gradient: bankGradient(c, account.bank, account.color)),
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 150),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(12)),
                          child: Icon(iconData(account.icon ?? account.defaultIcon), color: Colors.white, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(account.name, overflow: TextOverflow.ellipsis, style: displayStyle(16, weight: FontWeight.w600, color: Colors.white)),
                              Text(
                                '${account.bank != null ? '${account.bank} · ' : ''}${account.kind.label}',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: 0.8)),
                              ),
                            ],
                          ),
                        ),
                        if (account.main) const _Badge('Principal', alpha: 0.25) else if (account.archived) const _Badge('Archivada', alpha: 0.25, dark: true),
                      ],
                    ),
                    const SizedBox(height: 26),
                    Text('Saldo', style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: 0.75))),
                    const SizedBox(height: 2),
                    Text(
                      formatMoney(balance),
                      style: displayStyle(28, color: Colors.white).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.label, {required this.alpha, this.dark = false});

  final String label;
  final double alpha;
  final bool dark;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: (dark ? Colors.black : Colors.white).withValues(alpha: alpha), borderRadius: BorderRadius.circular(99)),
        child: Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.white)),
      );
}
