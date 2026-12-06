import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Todos los emojis que usa la app (categorías, objetivo, sexo, variedad...).
///
/// Si se añade uno nuevo, hay que añadirlo aquí: lo comprueba
/// test/emoji_font_warmup_test.dart.
const appEmojis = '♀ ♂ ⚖️ ⚡ 🌱 🌾 🍎 🎲 🏃 🏋️ 🐟 💪 🔀 🔁 🔥 🚶 🥑 🥛 🥜 🥩 🥬 🦐 🧴 🪑 🫘';

/// En la web, Flutter descarga la fuente de emojis la primera vez que tiene
/// que colocar un texto con emojis, y mientras tanto se ven cuadros vacíos.
/// Este widget coloca todos los emojis de la app, sin pintarlos, para que la
/// descarga empiece durante la pantalla de inicio. Fuera de la web no hace nada.
class EmojiFontWarmup extends StatelessWidget {
  const EmojiFontWarmup({super.key, this.enabled = kIsWeb});

  /// Solo para tests: por defecto, activo únicamente en la web.
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    if (!enabled) return const SizedBox.shrink();
    return const ExcludeSemantics(
      child: Offstage(child: Text(appEmojis)),
    );
  }
}
