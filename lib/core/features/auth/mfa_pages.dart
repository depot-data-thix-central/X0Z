// lib/core/features/auth/mfa_pages.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:sonathix_cyber_console/core/auth/auth_gate.dart';
import 'package:sonathix_cyber_console/core/i18n/strings.dart';
import 'package:sonathix_cyber_console/core/supabase/supabase_providers.dart';

class _CodeField extends StatelessWidget {
  const _CodeField({required this.controller, required this.label, this.onDone});
  final TextEditingController controller;
  final String label;
  final VoidCallback? onDone;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      autofocus: true,
      keyboardType: TextInputType.number,
      textAlign: TextAlign.center,
      style: const TextStyle(fontSize: 24, letterSpacing: 8),
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(6),
      ],
      decoration:
          InputDecoration(labelText: label, border: const OutlineInputBorder()),
      onChanged: (v) {
        if (v.length == 6) onDone?.call();
      },
    );
  }
}

class _MfaScaffold extends StatelessWidget {
  const _MfaScaffold({required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(title,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 16),
                  ...children,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class MfaEnrollPage extends ConsumerStatefulWidget {
  const MfaEnrollPage({super.key});

  @override
  ConsumerState<MfaEnrollPage> createState() => _MfaEnrollPageState();
}

class _MfaEnrollPageState extends ConsumerState<MfaEnrollPage> {
  final _code = TextEditingController();
  String? _factorId;
  String? _uri;
  String? _secret;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    try {
      final mfa = ref.read(supabaseProvider).auth.mfa;
      final factors = await mfa.listFactors();
      for (final f in factors.all) {
        if (f.status == FactorStatus.unverified) await mfa.unenroll(f.id);
      }
      final res = await mfa.enroll(
        factorType: FactorType.totp,
        issuer: 'SONATHIX Cyber',
        friendlyName: 'auth-${DateTime.now().millisecondsSinceEpoch}',
      );
      if (!mounted) return;
      setState(() {
        _factorId = res.id;
        _uri = res.totp?.uri;
        _secret = res.totp?.secret;
      });
    } catch (_) {
      if (mounted) setState(() => _error = ref.t('network_error'));
    }
  }

  Future<void> _verify() async {
    if (_factorId == null || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(supabaseProvider)
          .auth
          .mfa
          .challengeAndVerify(factorId: _factorId!, code: _code.text);
      ref.read(authGateProvider.notifier).refresh();
    } on AuthException {
      _code.clear();
      setState(() => _error = ref.t('mfa_invalid'));
    } catch (_) {
      setState(() => _error = ref.t('network_error'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _MfaScaffold(
      title: ref.t('mfa_enroll_title'),
      children: [
        Text(ref.t('mfa_enroll_help'), textAlign: TextAlign.center),
        const SizedBox(height: 16),
        if (_uri == null && _error == null)
          const Center(child: CircularProgressIndicator())
        else if (_uri != null) ...[
          Center(
            child: Container(
              color: Colors.white,
              padding: const EdgeInsets.all(8),
              child: QrImageView(data: _uri!, size: 180),
            ),
          ),
          const SizedBox(height: 10),
          if (_secret != null)
            SelectableText('${ref.t('secret_key')} : $_secret',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 16),
          _CodeField(
              controller: _code, label: ref.t('mfa_code'), onDone: _verify),
        ],
        if (_error != null) ...[
          const SizedBox(height: 10),
          Text(_error!,
              textAlign: TextAlign.center,
              style: TextStyle(color: Theme.of(context).colorScheme.error)),
        ],
        const SizedBox(height: 16),
        FilledButton(
            onPressed: _busy || _uri == null ? null : _verify,
            child: Text(ref.t('verify'))),
        TextButton(
            onPressed: () => ref.read(supabaseProvider).auth.signOut(),
            child: Text(ref.t('sign_out'))),
      ],
    );
  }
}

class MfaVerifyPage extends ConsumerStatefulWidget {
  const MfaVerifyPage({super.key});

  @override
  ConsumerState<MfaVerifyPage> createState() => _MfaVerifyPageState();
}

class _MfaVerifyPageState extends ConsumerState<MfaVerifyPage> {
  final _code = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final mfa = ref.read(supabaseProvider).auth.mfa;
      final factors = await mfa.listFactors();
      final verified =
          factors.totp.where((f) => f.status == FactorStatus.verified).toList();
      if (verified.isEmpty) {
        ref.read(authGateProvider.notifier).refresh();
        return;
      }
      await mfa.challengeAndVerify(factorId: verified.first.id, code: _code.text);
      ref.read(authGateProvider.notifier).refresh();
    } on AuthException {
      _code.clear();
      setState(() => _error = ref.t('mfa_invalid'));
    } catch (_) {
      setState(() => _error = ref.t('network_error'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _MfaScaffold(
      title: ref.t('mfa_verify_title'),
      children: [
        _CodeField(
            controller: _code, label: ref.t('mfa_code'), onDone: _verify),
        if (_error != null) ...[
          const SizedBox(height: 10),
          Text(_error!,
              textAlign: TextAlign.center,
              style: TextStyle(color: Theme.of(context).colorScheme.error)),
        ],
        const SizedBox(height: 16),
        FilledButton(
            onPressed: _busy ? null : _verify, child: Text(ref.t('verify'))),
        TextButton(
            onPressed: () => ref.read(supabaseProvider).auth.signOut(),
            child: Text(ref.t('sign_out'))),
      ],
    );
  }
}
