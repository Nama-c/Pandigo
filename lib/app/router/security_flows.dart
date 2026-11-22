import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../features/security/presentation/pin_flow_page.dart';
import 'app_router.dart';

/// Code d'accès (E20) depuis E19 ; ce qu'il a fait, ou `null`.
Future<PinFlowResult?> openPinFlow(BuildContext context, PinFlowMode mode) =>
    context.push<PinFlowResult>(AppRoutes.pin(mode));

/// Activation de la biométrie (E21) ; `true` si elle a été activée.
Future<bool?> openBiometricEnroll(
  BuildContext context, {
  required bool afterSetup,
}) => context.push<bool>(AppRoutes.biometric(afterSetup: afterSetup));
