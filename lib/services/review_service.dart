import 'package:flutter/foundation.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Pide una sola vez la valoración en Google Play, cuando el usuario
/// genera su segundo plan.
///
/// Solo en Android: la app no se publica en otras tiendas. Google Play decide
/// si muestra el diálogo (tiene cuota), así que la petición puede no verse.
class ReviewService {
  ReviewService({
    Future<bool> Function()? isAvailable,
    Future<void> Function()? requestReview,
    bool Function()? isSupported,
    this.requestDelay = const Duration(seconds: 2),
  })  : _isAvailable = isAvailable ?? InAppReview.instance.isAvailable,
        _requestReview = requestReview ?? InAppReview.instance.requestReview,
        _isSupported = isSupported ?? _isAndroidApp;

  /// Instancia de la app. Los tests pueden sustituirla.
  static ReviewService instance = ReviewService();

  static const plansGeneratedKey = 'review_plans_generated';
  static const reviewRequestedKey = 'review_requested';
  static const plansBeforeReview = 2;

  final Future<bool> Function() _isAvailable;
  final Future<void> Function() _requestReview;
  final bool Function() _isSupported;

  /// Espera antes de pedir la valoración, para que el usuario vea su plan.
  final Duration requestDelay;

  static bool _isAndroidApp() =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Cuenta un plan generado y, si es el segundo, pide la valoración.
  /// Devuelve true si se ha pedido.
  Future<bool> onPlanGenerated() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(reviewRequestedKey) ?? false) return false;

      final plans = (prefs.getInt(plansGeneratedKey) ?? 0) + 1;
      await prefs.setInt(plansGeneratedKey, plans);
      if (plans < plansBeforeReview || !_isSupported()) return false;

      // Sin Google Play no se marca como pedida: se reintenta en el siguiente plan.
      if (!await _isAvailable()) return false;
      await prefs.setBool(reviewRequestedKey, true);

      await Future<void>.delayed(requestDelay);
      await _requestReview();
      return true;
    } catch (e) {
      debugPrint('In-app review request failed: $e');
      return false;
    }
  }
}
