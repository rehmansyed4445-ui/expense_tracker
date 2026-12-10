import 'package:flutter/material.dart';
import '../models/transaction.dart';
import '../state/expense_store.dart';
import 'account_setup_sheet.dart';
import 'accounts_sheet.dart';
import 'add_transaction_sheet.dart';
import 'transaction_detail_sheet.dart';

const Color _kTealDark = Color(0xFF083A33);

Future<T?> _showSpringSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.black.withValues(alpha: 0.45),
    transitionDuration: const Duration(milliseconds: 360),
    pageBuilder: (dialogContext, animation, secondaryAnimation) {
      final media = MediaQuery.of(dialogContext);
      return SafeArea(
        bottom: false,
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            // This route owns the keyboard lift. The sheet inside must not
            // apply it a second time.
            padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
            child: Material(
              color: Theme.of(dialogContext).colorScheme.surfaceContainerLowest,
              elevation: 12,
              shadowColor: _kTealDark.withValues(alpha: 0.28),
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              clipBehavior: Clip.antiAlias,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: media.size.height * 0.90,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 10, bottom: 4),
                      child: Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Theme.of(dialogContext)
                              .colorScheme
                              .onSurfaceVariant
                              .withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    Flexible(
                      // FIX: the sheet was already lifted by viewInsets above,
                      // and SheetFrame added viewInsets.bottom AGAIN inside its
                      // own padding. Two keyboard heights of empty white card
                      // covered the screen whenever a field was focused.
                      // Stripping the bottom inset here makes this route the
                      // single source of truth, for every sheet it hosts.
                      child: MediaQuery.removeViewInsets(
                        context: dialogContext,
                        removeBottom: true,
                        child: Builder(builder: builder),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
    transitionBuilder: (context, animation, secondaryAnimation, child) {
      final slideCurve = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      final popCurve = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutBack,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: slideCurve,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.14),
            end: Offset.zero,
          ).animate(slideCurve),
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.96, end: 1.0).animate(popCurve),
            child: child,
          ),
        ),
      );
    },
  );
}

Future<bool?> openAccountSetup(BuildContext context, ExpenseStore store) {
  return _showSpringSheet<bool>(
    context: context,
    builder: (_) => AccountSetupSheet(store: store),
  );
}

void openAccounts(BuildContext context, ExpenseStore store) {
  _showSpringSheet<void>(
    context: context,
    builder: (_) => AccountsSheet(store: store),
  );
}

/// Spent or Received. Asks for an account first when none exists yet.
Future<void> startAddFlow(
  BuildContext context,
  ExpenseStore store,
  TxType type,
) async {
  if (!store.hasAccounts) {
    final created = await openAccountSetup(context, store);
    if (created != true || !store.hasAccounts || !context.mounted) return;
  }
  if (!context.mounted) return;
  _openTxSheet(context, store, type: type);
}

/// Tapping a transaction opens its details, with Edit and Delete.
void openTransactionEditor(
  BuildContext context,
  ExpenseStore store,
  Transaction tx,
) {
  showTransactionDetail(context, store, tx);
}

void openTransfer(BuildContext context, ExpenseStore store) {
  _openTxSheet(context, store, type: TxType.transfer);
}

void _openTxSheet(
  BuildContext context,
  ExpenseStore store, {
  TxType type = TxType.expense,
}) {
  _showSpringSheet<void>(
    context: context,
    builder: (_) => AddTransactionSheet(store: store, initialType: type),
  );
}
