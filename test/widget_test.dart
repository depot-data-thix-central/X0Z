// test/widget_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sonathix_cyber_console/app.dart';
import 'package:sonathix_cyber_console/core/features/ops/models.dart';
import 'package:sonathix_cyber_console/core/theme/app_theme.dart';
import 'package:sonathix_cyber_console/core/widgets/common.dart';

void main() {
  group('Modèles ops', () {
    test('Alert.fromMap parse correctement et isOpen', () {
      final a = Alert.fromMap({
        'id': 'a1',
        'org_id': 'o1',
        'title': 'Suspicion d\'exfiltration',
        'severity': 'critical',
        'status': 'new',
        'created_at': '2026-12-14T10:00:00Z',
      });
      expect(a.id, 'a1');
      expect(a.orgId, 'o1');
      expect(a.severity, 'critical');
      expect(a.isOpen, isTrue);
      expect(a.incidentId, isNull);
      expect(a.createdAt.isUtc, isTrue);
    });

    test('Alert résolue ou faux positif => fermée', () {
      Alert withStatus(String s) => Alert.fromMap({
            'id': 'a2',
            'org_id': 'o1',
            'title': 't',
            'severity': 'low',
            'status': s,
            'created_at': '2026-12-14T10:00:00Z',
          });
      expect(withStatus('resolved').isOpen, isFalse);
      expect(withStatus('false_positive').isOpen, isFalse);
      expect(withStatus('in_progress').isOpen, isTrue);
    });

    test('Incident.isOpen selon statut', () {
      Incident withStatus(String s) => Incident.fromMap({
            'id': 'i1',
            'org_id': 'o1',
            'title': 't',
            'severity': 'high',
            'status': s,
            'opened_at': '2026-12-14T10:00:00Z',
          });
      expect(withStatus('open').isOpen, isTrue);
      expect(withStatus('contained').isOpen, isTrue);
      expect(withStatus('closed').isOpen, isFalse);
      expect(withStatus('resolved').isOpen, isFalse);
    });

    test('Device.isStale / needsAttention', () {
      Device seen(DateTime? t, {String compliance = 'compliant'}) =>
          Device.fromMap({
            'id': 'd1',
            'hostname': 'srv-01',
            'os_family': 'linux',
            'criticality': 4,
            'compliance': compliance,
            'last_seen_at': t?.toUtc().toIso8601String(),
          });
      expect(seen(null).isStale, isTrue);
      expect(seen(DateTime.now().subtract(const Duration(minutes: 20))).isStale,
          isTrue);
      expect(seen(DateTime.now()).isStale, isFalse);
      expect(seen(DateTime.now(), compliance: 'non_compliant').needsAttention,
          isTrue);
      expect(seen(DateTime.now()).needsAttention, isFalse);
    });
  });

  group('Widgets communs', () {
    testWidgets('SeverityChip affiche la gravité en majuscules', (tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(body: SeverityChip('critical')),
      ));
      expect(find.text('CRITICAL'), findsOneWidget);
    });

    testWidgets('KpiCard affiche valeur et libellé', (tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
          body: KpiCard(
            label: 'Alertes',
            value: 42,
            icon: Icons.warning_amber_rounded,
            color: Colors.red,
          ),
        ),
      ));
      expect(find.text('42'), findsOneWidget);
      expect(find.text('Alertes'), findsOneWidget);
    });

    testWidgets('GlassCard rend son enfant', (tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(body: GlassCard(child: Text('contenu'))),
      ));
      expect(find.text('contenu'), findsOneWidget);
    });

    testWidgets('Sans --dart-define, écran de configuration manquante',
        (tester) async {
      // Env.isConfigured == false en test : aucune init Supabase requise.
      await tester.pumpWidget(const ProviderScope(child: CyberConsoleApp()));
      expect(find.textContaining('Configuration manquante'), findsOneWidget);
    });
  });
}
