import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_flutter/core/utils/api_service.dart';
import 'package:mobile_flutter/features/parametres_vitaux/data/models/parametre_vital_model.dart';
import 'package:mobile_flutter/features/parametres_vitaux/data/repositories/parametre_vital_repository.dart';

void main() {
  const sample = {
    'type': {'valeur': 'frequence_cardiaque'},
    'mesure_a': '2026-01-01T05:00:00Z',
    'valeur_primaire': 72,
  };

  test('API and dashboard readings retain the value and timestamp', () {
    final fromApi = ParametreVitalModel.fromJson(sample);
    final fromDashboard = ParametreVitalModel.fromJson({
      'type': 'frequence_cardiaque',
      'valeur': 72,
      'mesure_a': sample['mesure_a'],
    });
    expect(fromApi.type, fromDashboard.type);
    expect(fromApi.valeurPrimaire, 72);
    expect(fromApi.valeurPrimaire, fromDashboard.valeurPrimaire);
    expect(fromApi.mesureA, fromDashboard.mesureA);
    expect(fromApi.mesureA.isUtc, isTrue);
  });

  test('missing timestamps and malformed values are never invented', () {
    for (final field in ['mesure_a', 'valeur_primaire']) {
      expect(
        () => ParametreVitalModel.fromJson({...sample, field: null}),
        throwsFormatException,
      );
      expect(
        () => ParametreVitalModel.fromJson({...sample, field: 'invalid'}),
        throwsFormatException,
      );
    }
  });

  test(
    'a disconnected request never returns the previous account history',
    () async {
      final http = Dio(BaseOptions(baseUrl: 'https://example.test/api/'));
      final requested = <String>[];
      http.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            expect(options.uri.path, '/api/parametres-vitaux');
            requested.add(options.queryParameters['patient_id'] as String);
            if (requested.length == 1) {
              return handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: {
                    'succes': true,
                    'donnees': [sample],
                  },
                ),
              );
            }
            handler.reject(
              DioException(
                requestOptions: options,
                type: DioExceptionType.connectionError,
              ),
            );
          },
        ),
      );
      final repository = ParametreVitalRepositoryImpl(client: http);
      expect(
        (await repository.getHistorique('account-a')).single.valeurPrimaire,
        72,
      );
      await expectLater(
        repository.getHistorique('account-b'),
        throwsA(isA<ApiException>()),
      );
      expect(requested, ['account-a', 'account-b']);
      http.close();
    },
  );
}
