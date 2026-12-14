// lib/core/features/devices/devices_page.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sonathix_cyber_console/core/features/ops/models.dart';
import 'package:sonathix_cyber_console/core/features/ops/ops_providers.dart';
import 'package:sonathix_cyber_console/core/i18n/strings.dart';
import 'package:sonathix_cyber_console/core/widgets/common.dart';

class DevicesPage extends ConsumerStatefulWidget {
  const DevicesPage({super.key});

  @override
  ConsumerState<DevicesPage> createState() => _DevicesPageState();
}

class _DevicesPageState extends ConsumerState<DevicesPage> {
  String _query = '';

  IconData _icon(String os) => switch (os) {
        'windows' => Icons.window,
        'linux' => Icons.terminal,
        'macos' => Icons.laptop_mac,
        _ => Icons.memory,
      };

  Color _complianceColor(String c) => switch (c) {
        'compliant' => const Color(0xFF3DDC97),
        'non_compliant' => const Color(0xFFFF4D5E),
        _ => const Color(0xFF8A94A6),
      };

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(devicesProvider);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: TextField(
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: ref.t('search_host'),
              border: const OutlineInputBorder(),
            ),
            onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
          ),
        ),
        Expanded(
          child: AsyncBody<List<Device>>(
            value: async,
            onRetry: () => ref.invalidate(devicesProvider),
            builder: (list) {
              final f = list
                  .where((d) => d.hostname.toLowerCase().contains(_query))
                  .toList();
              if (f.isEmpty) return Center(child: Text(ref.t('no_data')));
              return RefreshIndicator(
                onRefresh: () async => ref.invalidate(devicesProvider),
                child: ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: f.length,
                  itemBuilder: (_, i) {
                    final d = f[i];
                    return Card(
                      child: ListTile(
                        leading: Icon(_icon(d.osFamily)),
                        title: Text(d.hostname),
                        subtitle: Text(
                            '${d.osFamily}${d.osVersion != null ? ' ${d.osVersion}' : ''} · ${ref.t('last_seen')} : ${d.lastSeenAt == null ? ref.t('never') : fmtDate(d.lastSeenAt)}'),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(ref.t(d.compliance),
                                style: TextStyle(
                                    color: _complianceColor(d.compliance),
                                    fontWeight: FontWeight.w600)),
                            if (d.isStale)
                              Text(ref.t('stale'),
                                  style: const TextStyle(
                                      color: Color(0xFFFFC24B), fontSize: 12)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
