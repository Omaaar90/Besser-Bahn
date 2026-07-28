import 'package:flutter/material.dart';

import '../../../models/db_invoice.dart';

/// Modal dialog for confirming or entering invoice recipient details
/// (Rechnungsempfänger) before generating/issuing a DB PDF invoice.
class InvoiceConfirmationDialog extends StatefulWidget {
  final DbInvoiceAddress? initialAddress;

  const InvoiceConfirmationDialog({
    super.key,
    this.initialAddress,
  });

  static Future<DbInvoiceAddress?> show(
    BuildContext context, {
    DbInvoiceAddress? initialAddress,
  }) {
    return showDialog<DbInvoiceAddress>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => InvoiceConfirmationDialog(initialAddress: initialAddress),
    );
  }

  @override
  State<InvoiceConfirmationDialog> createState() =>
      _InvoiceConfirmationDialogState();
}

class _InvoiceConfirmationDialogState
    extends State<InvoiceConfirmationDialog> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _vornameCtrl;
  late TextEditingController _nachnameCtrl;
  late TextEditingController _strasseCtrl;
  late TextEditingController _hausnummerCtrl;
  late TextEditingController _plzCtrl;
  late TextEditingController _ortCtrl;
  late TextEditingController _landCtrl;
  late TextEditingController _firmennameCtrl;

  @override
  void initState() {
    super.initState();
    final init = widget.initialAddress;
    _vornameCtrl = TextEditingController(text: init?.vorname ?? '');
    _nachnameCtrl = TextEditingController(text: init?.nachname ?? '');
    _strasseCtrl = TextEditingController(text: init?.strasse ?? '');
    _hausnummerCtrl = TextEditingController(text: init?.hausnummer ?? '');
    _plzCtrl = TextEditingController(text: init?.plz ?? '');
    _ortCtrl = TextEditingController(text: init?.ort ?? '');
    _landCtrl = TextEditingController(text: init?.land ?? 'DE');
    _firmennameCtrl = TextEditingController(text: init?.firmenname ?? '');
  }

  @override
  void dispose() {
    _vornameCtrl.dispose();
    _nachnameCtrl.dispose();
    _strasseCtrl.dispose();
    _hausnummerCtrl.dispose();
    _plzCtrl.dispose();
    _ortCtrl.dispose();
    _landCtrl.dispose();
    _firmennameCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState?.validate() ?? false) {
      final addr = DbInvoiceAddress(
        vorname: _vornameCtrl.text.trim(),
        nachname: _nachnameCtrl.text.trim(),
        strasse: _strasseCtrl.text.trim(),
        hausnummer: _hausnummerCtrl.text.trim(),
        plz: _plzCtrl.text.trim(),
        ort: _ortCtrl.text.trim(),
        land: _landCtrl.text.trim().isEmpty ? 'DE' : _landCtrl.text.trim(),
        firmenname: _firmennameCtrl.text.trim().isEmpty
            ? null
            : _firmennameCtrl.text.trim(),
      );
      Navigator.of(context).pop(addr);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.receipt_long, color: Colors.red),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Fahrkarten-Beleg (Rechnung)',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Für die Erstellung der offiziellen Rechnung benötigt die Deutsche Bahn Ihren Rechnungsempfänger:',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _firmennameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Firma / Organisation (optional)',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _vornameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Vorname *',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Pflichtfeld' : null,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _nachnameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nachname *',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Pflichtfeld' : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: TextFormField(
                      controller: _strasseCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Straße *',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Pflichtfeld' : null,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 1,
                    child: TextFormField(
                      controller: _hausnummerCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nr.',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: TextFormField(
                      controller: _plzCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'PLZ *',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Pflichtfeld' : null,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 3,
                    child: TextFormField(
                      controller: _ortCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Ort *',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Pflichtfeld' : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _landCtrl,
                decoration: const InputDecoration(
                  labelText: 'Land (z.B. DE)',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: const Text('Abbrechen'),
        ),
        ElevatedButton.icon(
          onPressed: _submit,
          icon: const Icon(Icons.download),
          label: const Text('Rechnung ausstellen & laden'),
        ),
      ],
    );
  }
}
