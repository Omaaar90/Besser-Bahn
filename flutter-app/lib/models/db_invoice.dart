import 'dart:typed_data';

import 'db_account.dart';

/// Invoice recipient address (Rechnungsempfänger) for DB ticket invoices.
class DbInvoiceAddress {
  final String vorname;
  final String nachname;
  final String? strasse;
  final String? hausnummer;
  final String? plz;
  final String? ort;
  final String land;
  final String? firmenname;

  const DbInvoiceAddress({
    required this.vorname,
    required this.nachname,
    this.strasse,
    this.hausnummer,
    this.plz,
    this.ort,
    this.land = 'DE',
    this.firmenname,
  });

  bool get isValid =>
      vorname.trim().isNotEmpty &&
      nachname.trim().isNotEmpty &&
      (strasse ?? '').trim().isNotEmpty &&
      (plz ?? '').trim().isNotEmpty &&
      (ort ?? '').trim().isNotEmpty;

  Map<String, dynamic> toJson() => {
        'vorname': vorname.trim(),
        'nachname': nachname.trim(),
        if (strasse != null && strasse!.isNotEmpty) 'strasse': strasse!.trim(),
        if (hausnummer != null && hausnummer!.isNotEmpty)
          'hausnummer': hausnummer!.trim(),
        if (plz != null && plz!.isNotEmpty) 'plz': plz!.trim(),
        if (ort != null && ort!.isNotEmpty) 'ort': ort!.trim(),
        'land': land.isNotEmpty ? land : 'DE',
        if (firmenname != null && firmenname!.isNotEmpty)
          'firmenname': firmenname!.trim(),
      };

  factory DbInvoiceAddress.fromJson(Map<String, dynamic> json) {
    return DbInvoiceAddress(
      vorname: (json['vorname'] ?? json['vorName'] ?? '').toString(),
      nachname: (json['nachname'] ?? json['nachName'] ?? '').toString(),
      strasse: (json['strasse'] ?? json['strasseName'] ?? '').toString(),
      hausnummer: json['hausnummer']?.toString(),
      plz: (json['plz'] ?? json['postleitzahl'] ?? '').toString(),
      ort: (json['ort'] ?? json['ortName'] ?? '').toString(),
      land: (json['land'] ?? 'DE').toString(),
      firmenname: json['firmenname']?.toString(),
    );
  }

  /// Create initial address from a loaded DB profile ([DbProfile]).
  factory DbInvoiceAddress.fromProfile(DbProfile p) {
    final addr = p.adresse;
    return DbInvoiceAddress(
      vorname: p.vorname,
      nachname: p.nachname,
      strasse: addr?.strasse,
      plz: addr?.plz,
      ort: addr?.ort,
      land: (addr?.land != null && addr!.land!.isNotEmpty) ? addr.land! : 'DE',
    );
  }

  factory DbInvoiceAddress.fromProfileName({
    required String vorname,
    required String nachname,
    String? strasse,
    String? hausnummer,
    String? plz,
    String? ort,
    String? land,
  }) {
    return DbInvoiceAddress(
      vorname: vorname,
      nachname: nachname,
      strasse: strasse,
      hausnummer: hausnummer,
      plz: plz,
      ort: ort,
      land: land ?? 'DE',
    );
  }
}

/// Result of an invoice fetch or issuance request.
class DbInvoiceResult {
  /// Raw binary PDF bytes if the invoice was fetched/issued successfully.
  final Uint8List? pdfBytes;

  /// Prefilled address returned by DB backend if invoice confirmation is needed.
  final DbInvoiceAddress? prefilledAddress;

  /// Error description if the call failed.
  final String? errorMessage;

  const DbInvoiceResult.success(this.pdfBytes)
      : prefilledAddress = null,
        errorMessage = null;

  const DbInvoiceResult.requiresConfirmation(this.prefilledAddress)
      : pdfBytes = null,
        errorMessage = null;

  const DbInvoiceResult.failure(this.errorMessage)
      : pdfBytes = null,
        prefilledAddress = null;

  bool get isSuccess => pdfBytes != null && pdfBytes!.isNotEmpty;
  bool get requiresConfirmation =>
      pdfBytes == null && errorMessage == null;
}
