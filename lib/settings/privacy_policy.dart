import 'package:flutter/services.dart';

/// Where the privacy policy is published (site/privacy.html), as shown to
/// people. The scheme is left out on purpose: Moment never opens it itself.
const privacyPolicyAddress = 'moment.saranmahadev.in/privacy.html';

const _channel = MethodChannel('app.moment/links');

/// Hands the policy to the phone's browser; no connection is opened by
/// Moment. False when there is nothing on the phone to open it with.
Future<bool> openPrivacyPolicy() async {
  try {
    return await _channel.invokeMethod<bool>('openPrivacyPolicy') ?? false;
  } on PlatformException {
    return false;
  } on MissingPluginException {
    return false;
  }
}
