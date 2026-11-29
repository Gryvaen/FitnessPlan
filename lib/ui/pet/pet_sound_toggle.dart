import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations_ext.dart';
import '../../providers/app_providers.dart';
import '../ink/ink_icon.dart';

/// 右上角的喇叭：点一下开 / 关动画音效（默认关）。
class PetSoundToggle extends ConsumerWidget {
  const PetSoundToggle({super.key, this.color});

  final Color? color;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final on = ref.watch(petSoundEnabledProvider);
    final l10n = context.l10n;
    return IconButton(
      key: const ValueKey('petSoundToggle'),
      tooltip: on ? l10n.petSoundTurnOff : l10n.petSoundTurnOn,
      onPressed: () => ref.read(petSoundEnabledProvider.notifier).toggle(),
      icon: InkIcon(
        on ? InkGlyph.speaker : InkGlyph.speakerOff,
        size: 22,
        color: color ?? IconTheme.of(context).color,
      ),
    );
  }
}
