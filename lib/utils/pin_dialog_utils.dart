import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../controllers/sound_controller.dart';
import '../services/pin_service.dart';

String firebaseMessage(Object error) =>
    error is FirebaseException && error.message != null ? error.message! : 'Please check your internet and try again.';

Widget pinField(TextEditingController controller, String hint, {ValueChanged<String>? onChanged}) {
  return TextField(
    controller: controller,
    obscureText: true,
    keyboardType: TextInputType.number,
    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
    maxLength: 4,
    decoration: InputDecoration(
      hintText: hint,
      border: const OutlineInputBorder(),
      counterText: "",
    ),
    onChanged: onChanged,
  );
}

/// Sets the PIN. With [askPassword] the parent first proves it is their account,
/// so a child cannot simply choose a new PIN. Returns true when a PIN was saved.
Future<bool> showParentalPinSetupDialog(BuildContext context, {bool askPassword = false}) async {
  final passwordController = TextEditingController();
  final pinController = TextEditingController();
  final confirmPinController = TextEditingController();
  String? errorMessage;
  bool isSaving = false;

  final saved = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setState) {
        void showError(String message) => setState(() {
              errorMessage = message;
              isSaving = false;
            });

        Future<void> save() async {
          if (pinController.text.length != 4 || confirmPinController.text.length != 4) {
            return showError('Both PIN fields must contain 4 digits.');
          }
          if (pinController.text != confirmPinController.text) {
            pinController.clear();
            confirmPinController.clear();
            return showError('PINs do not match.');
          }
          if (askPassword && passwordController.text.trim().isEmpty) {
            return showError('Please enter your account password.');
          }
          setState(() {
            errorMessage = null;
            isSaving = true;
          });
          try {
            if (askPassword && !await PinService.isAccountPassword(passwordController.text)) {
              if (dialogContext.mounted) showError('That is not your account password.');
              return;
            }
            await PinService.save(pinController.text);
            if (dialogContext.mounted) Navigator.of(dialogContext).pop(true);
          } catch (e) {
            if (dialogContext.mounted) showError('Failed to set PIN. ${firebaseMessage(e)}');
          }
        }

        return AlertDialog(
          title: const Text('Set Parental PIN'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const Text('Please set a 4-digit PIN for supervisor access to the dashboard.'),
                const SizedBox(height: 16),
                if (askPassword) ...[
                  TextField(
                    controller: passwordController,
                    obscureText: true,
                    decoration: const InputDecoration(
                      hintText: 'Your account password',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                pinField(pinController, 'Enter 4-digit PIN', onChanged: (value) {
                  if (value.length == 4) FocusScope.of(context).nextFocus();
                }),
                const SizedBox(height: 8),
                pinField(confirmPinController, 'Confirm 4-digit PIN'),
                if (errorMessage != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: Text(errorMessage!, style: const TextStyle(color: Colors.red, fontSize: 12)),
                  ),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: isSaving ? null : () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: isSaving ? null : save,
              child: const Text('Set PIN'),
            ),
          ],
        );
      },
    ),
  );

  if (saved == true && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Parental PIN set successfully!')),
    );
  }
  return saved == true;
}

/// Asks for the PIN. Returns true when the dashboard may open.
Future<bool> showPinPrompt(BuildContext context) async {
  final pinController = TextEditingController();
  String? errorMessage;
  bool isChecking = false;

  // 'open' = right PIN, 'reset' = no PIN yet, or forgotten
  final result = await showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setState) {
        void close([String? result]) {
          SoundController().playSfx(SoundController.clickSfx);
          Navigator.of(dialogContext).pop(result);
        }

        Future<void> check() async {
          setState(() {
            errorMessage = null;
            isChecking = true;
          });
          try {
            final storedPin = await PinService.read();
            if (!dialogContext.mounted) return;
            if (storedPin == null) return close('reset');
            if (pinController.text == storedPin) return close('open');
            pinController.clear();
            setState(() => errorMessage = 'Incorrect PIN!');
          } catch (e) {
            if (!dialogContext.mounted) return;
            setState(() => errorMessage = 'Could not check the PIN. ${firebaseMessage(e)}');
          }
          setState(() => isChecking = false);
        }

        return AlertDialog(
          title: const Text('Parental Access Required'),
          content: SingleChildScrollView(
            child: TextField(
              controller: pinController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              obscureText: true,
              maxLength: 4,
              decoration: InputDecoration(
                hintText: 'Enter 4-digit PIN',
                errorText: errorMessage,
                errorMaxLines: 3,
              ),
              onChanged: (_) => setState(() => errorMessage = null),
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: isChecking ? null : () => close('reset'),
              child: const Text('Forgot PIN?'),
            ),
            TextButton(
              onPressed: isChecking ? null : close,
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: isChecking ? null : check,
              child: const Text('Submit'),
            ),
          ],
        );
      },
    ),
  );

  if (result == 'reset' && context.mounted) {
    return showParentalPinSetupDialog(context, askPassword: true);
  }
  return result == 'open';
}
