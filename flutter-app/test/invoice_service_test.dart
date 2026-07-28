import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:besser_bahn/core/constants.dart';
import 'package:besser_bahn/models/db_invoice.dart';
import 'package:besser_bahn/services/db_account_service.dart';

String _fakeJwt() {
  String seg(Map<String, dynamic> m) =>
      base64Url.encode(utf8.encode(json.encode(m))).replaceAll('=', '');
  return '${seg({'alg': 'none'})}.${seg({'kundenkontoid': 'K123'})}.sig';
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({
      'db_access_token': _fakeJwt(),
      'db_refresh_token': 'fake_refresh_token',
      'db_expires_at': DateTime.now().add(const Duration(hours: 1)).toIso8601String(),
      'db_kundenkonto_id': 'K123',
    });
  });

  group('DbInvoiceAddress', () {
    test('serializes to JSON correctly', () {
      const address = DbInvoiceAddress(
        vorname: 'Max',
        nachname: 'Mustermann',
        strasse: 'Hauptstraße',
        hausnummer: '42',
        plz: '10115',
        ort: 'Berlin',
        land: 'DE',
        firmenname: 'Acme Corp',
      );

      expect(address.isValid, isTrue);
      final jsonMap = address.toJson();
      expect(jsonMap['vorname'], 'Max');
      expect(jsonMap['nachname'], 'Mustermann');
      expect(jsonMap['strasse'], 'Hauptstraße');
      expect(jsonMap['hausnummer'], '42');
      expect(jsonMap['plz'], '10115');
      expect(jsonMap['ort'], 'Berlin');
      expect(jsonMap['land'], 'DE');
      expect(jsonMap['firmenname'], 'Acme Corp');
    });

    test('deserializes from profile/server JSON', () {
      final jsonMap = {
        'vorName': 'Erika',
        'nachName': 'Musterfrau',
        'strasseName': 'Bahnhofstraße',
        'hausnummer': '1',
        'postleitzahl': '20095',
        'ortName': 'Hamburg',
      };

      final address = DbInvoiceAddress.fromJson(jsonMap);
      expect(address.vorname, 'Erika');
      expect(address.nachname, 'Musterfrau');
      expect(address.strasse, 'Bahnhofstraße');
      expect(address.plz, '20095');
      expect(address.ort, 'Hamburg');
      expect(address.isValid, isTrue);
    });

    test('isValid flags missing fields', () {
      const incomplete = DbInvoiceAddress(
        vorname: 'Max',
        nachname: '',
      );
      expect(incomplete.isValid, isFalse);
    });
  });

  group('DbAccountService.fetchInvoice & issueInvoice', () {
    test('fetchInvoice returns success when server responds with PDF binary', () async {
      final fakePdfBytes = Uint8List.fromList([0x25, 0x50, 0x44, 0x46, 0x31, 0x2E, 0x35]); // %PDF1.5

      final mockClient = MockClient((request) async {
        if (request.url.path.contains('/mob/rechnungen/auftrag/TEST123')) {
          expect(request.headers['accept'], DbAccountConstants.rechnungMedia);
          return http.Response.bytes(
            fakePdfBytes,
            200,
            headers: {'content-type': 'application/pdf'},
          );
        }
        return http.Response('Not Found', 404);
      });

      final service = DbAccountService(client: mockClient);
      final result = await service.fetchInvoice('TEST123');

      expect(result.isSuccess, isTrue);
      expect(result.pdfBytes, fakePdfBytes);
    });

    test('fetchInvoice decodes pdfDocument base64 string from JSON response', () async {
      final fakeB64 = base64Encode(Uint8List.fromList([0x25, 0x50, 0x44, 0x46, 0x31, 0x2E, 0x37])); // %PDF1.7

      final mockClient = MockClient((request) async {
        if (request.url.path.contains('/mob/rechnungen/auftrag/JSONPDF123')) {
          return http.Response(
            json.encode({
              'ausgestellt': true,
              'pdfDocument': fakeB64,
              'vorname': 'Max',
              'nachname': 'Mustermann',
              'strasse': 'Hauptstraße 1',
              'plz': '10115',
              'ort': 'Berlin',
            }),
            200,
            headers: {'content-type': 'application/x.db.vendo.mob.rechnung.v1+json'},
          );
        }
        return http.Response('Not Found', 404);
      });

      final service = DbAccountService(client: mockClient);
      final result = await service.fetchInvoice('JSONPDF123');

      expect(result.isSuccess, isTrue);
      expect(result.pdfBytes, equals(Uint8List.fromList([0x25, 0x50, 0x44, 0x46, 0x31, 0x2E, 0x37])));
    });

    test('fetchInvoice returns requiresConfirmation when address is missing or empty in JSON response', () async {
      final fakeB64 = base64Encode(Uint8List.fromList([0x25, 0x50, 0x44, 0x46, 0x31, 0x2E, 0x37]));

      final mockClient = MockClient((request) async {
        if (request.url.path.contains('/mob/rechnungen/auftrag/EMPTYADDR456')) {
          return http.Response(
            json.encode({'pdfDocument': fakeB64, 'vorname': '', 'nachname': ''}),
            200,
            headers: {'content-type': 'application/x.db.vendo.mob.rechnung.v1+json'},
          );
        }
        return http.Response('Not Found', 404);
      });

      final service = DbAccountService(client: mockClient);
      final result = await service.fetchInvoice('EMPTYADDR456');

      expect(result.isSuccess, isFalse);
      expect(result.requiresConfirmation, isTrue);
    });

    test('fetchInvoice returns requiresConfirmation when 404 or form needed', () async {
      final mockClient = MockClient((request) async {
        return http.Response('Not Found', 404);
      });

      final service = DbAccountService(client: mockClient);
      final result = await service.fetchInvoice('UNISSUED456');

      expect(result.isSuccess, isFalse);
      expect(result.requiresConfirmation, isTrue);
    });

    test('issueInvoice posts address and returns PDF', () async {
      final fakePdfBytes = Uint8List.fromList([0x25, 0x50, 0x44, 0x46, 0x31, 0x2E, 0x35]);

      final mockClient = MockClient((request) async {
        if (request.method == 'POST' && request.url.path.contains('/mob/rechnungen/auftrag/ORDER789')) {
          expect(request.headers['content-type'], DbAccountConstants.rechnungMedia);
          final body = json.decode(request.body) as Map<String, dynamic>;
          expect(body['vorname'], 'Max');
          return http.Response.bytes(
            fakePdfBytes,
            200,
            headers: {'content-type': 'application/pdf'},
          );
        }
        return http.Response('Bad Request', 400);
      });

      final service = DbAccountService(client: mockClient);
      const address = DbInvoiceAddress(
        vorname: 'Max',
        nachname: 'Mustermann',
        strasse: 'Gleis 1',
        plz: '10115',
        ort: 'Berlin',
      );

      final result = await service.issueInvoice(
        auftragsnummer: 'ORDER789',
        address: address,
      );

      expect(result.isSuccess, isTrue);
      expect(result.pdfBytes, fakePdfBytes);
    });

    test('GET response with ausgestellt: true and a valid address -> returns PDF directly', () async {
      final fakeB64 = base64Encode(Uint8List.fromList([0x25, 0x50, 0x44, 0x46]));
      final mockClient = MockClient((request) async {
        return http.Response(
          json.encode({
            'ausgestellt': true,
            'rechnungsausstellungErforderlich': false,
            'pdfDocument': fakeB64,
            'vorname': 'Max',
            'nachname': 'Mustermann',
            'strasse': 'Str 1',
            'plz': '12345',
            'ort': 'Berlin'
          }),
          200,
          headers: {'content-type': 'application/x.db.vendo.mob.rechnung.v1+json'},
        );
      });
      final service = DbAccountService(client: mockClient);
      final result = await service.fetchInvoice('TEST');
      expect(result.isSuccess, isTrue);
      expect(result.pdfBytes, isNotNull);
    });

    test('GET response with rechnungsausstellungErforderlich: true -> returns requiresConfirmation', () async {
      final mockClient = MockClient((request) async {
        return http.Response(
          json.encode({
            'ausgestellt': false,
            'rechnungsausstellungErforderlich': true,
            'vorname': 'Max',
            'nachname': 'Mustermann'
          }),
          200,
          headers: {'content-type': 'application/x.db.vendo.mob.rechnung.v1+json'},
        );
      });
      final service = DbAccountService(client: mockClient);
      final result = await service.fetchInvoice('TEST');
      expect(result.requiresConfirmation, isTrue);
      expect(result.prefilledAddress?.vorname, 'Max');
    });

    test('issueInvoice with an incomplete address is rejected client-side and never sent as a POST', () async {
      bool postCalled = false;
      final mockClient = MockClient((request) async {
        if (request.method == 'POST') postCalled = true;
        return http.Response('Bad', 400);
      });
      final service = DbAccountService(client: mockClient);
      const incomplete = DbInvoiceAddress(vorname: 'Max', nachname: '');
      
      final result = await service.issueInvoice(auftragsnummer: 'TEST', address: incomplete);
      expect(result.isSuccess, isFalse);
      expect(result.errorMessage, contains('Pflichtfelder'));
      expect(postCalled, isFalse);
    });

    test('POST returns 405 -> falls back to fetchInvoicePdf', () async {
      final fakePdfBytes = Uint8List.fromList([0x25, 0x50, 0x44, 0x46]);
      final mockClient = MockClient((request) async {
        if (request.method == 'POST') {
          return http.Response('Method Not Allowed', 405);
        }
        if (request.method == 'GET') {
          return http.Response.bytes(
            fakePdfBytes,
            200,
            headers: {'content-type': 'application/pdf'},
          );
        }
        return http.Response('Not Found', 404);
      });

      final service = DbAccountService(client: mockClient);
      const address = DbInvoiceAddress(
        vorname: 'Max',
        nachname: 'Mustermann',
        strasse: 'Str 1',
        plz: '12345',
        ort: 'Berlin',
      );

      final result = await service.issueInvoice(
        auftragsnummer: 'TEST',
        address: address,
      );

      expect(result.isSuccess, isTrue);
      expect(result.pdfBytes, fakePdfBytes);
    });
  });
}
