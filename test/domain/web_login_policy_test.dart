import 'package:biclou/domain/web_login_policy.dart';
import 'package:flutter_test/flutter_test.dart';

const _redirect = 'https://velotoulouse.tisseo.fr/openid_connect_login';
const _realm = 'https://iam.cyclocity.fr/realms/vls-default';

WebLoginNavigation _go(String url, {bool mainFrame = true}) =>
    webLoginNavigation(Uri.parse(url), redirectUri: _redirect, mainFrame: mainFrame);

void main() {
  test('the redirect URI ends the login, in any frame', () {
    expect(_go('$_redirect?state=s&code=c'), WebLoginNavigation.finish);
    expect(_go('$_redirect?error=invalid_scope', mainFrame: false), WebLoginNavigation.finish);
  });

  test("the operator's Keycloak realm stays in the web view", () {
    for (final path in [
      '/protocol/openid-connect/auth?client_id=vls-web-toulouse',
      '/login-actions/authenticate?session_code=x',
      '/login-actions/reset-credentials?client_id=vls-web-toulouse',
      '/login-actions/registration?client_id=vls-web-toulouse',
      '/broker/toulouse-tisseo/login?client_id=vls-web-toulouse',
      '/broker/toulouse-tisseo/endpoint?state=x',
    ]) {
      expect(_go('$_realm$path'), WebLoginNavigation.load, reason: path);
    }
  });

  test('the identity providers measured behind the brokers stay in the web view', () {
    expect(
      _go(
        'https://authentification-client.tisseo.fr/auth/realms/ceic/protocol/openid-connect/auth',
      ),
      WebLoginNavigation.load,
    );
    expect(
      _go('https://connect.ginko.voyage/realms/ginko/protocol/openid-connect/auth'),
      WebLoginNavigation.load,
    );
    expect(_go('https://appleid.apple.com/auth/authorize'), WebLoginNavigation.load);
    expect(_go('https://accounts.google.com/o/oauth2/v2/auth'), WebLoginNavigation.load);
  });

  test('any other page goes to the browser', () {
    for (final url in [
      'https://velotoulouse.tisseo.fr/cgu',
      'https://www.tisseo.fr/',
      'https://www.jcdecaux.com/',
      'https://iam.cyclocity.fr/admin/master/console/',
      'https://iam.cyclocity.fr/realms/vls-default-other/account',
      'https://iam.cyclocity.fr/realms/master/protocol/openid-connect/auth',
      'http://iam.cyclocity.fr/realms/vls-default/account',
      'https://iam.cyclocity.fr:8443/realms/vls-default/account',
      'https://iam.cyclocity.fr.example.org/realms/vls-default/account',
      'https://iam.cyclocity.fr@example.org/realms/vls-default/account',
      'https://apple.com/',
    ]) {
      expect(_go(url), WebLoginNavigation.outside, reason: url);
    }
  });

  test('mail and phone links go to their apps', () {
    expect(_go('mailto:contact@example.org'), WebLoginNavigation.outside);
    expect(_go('tel:+33500000000'), WebLoginNavigation.outside);
  });

  test("a blank page and the page's own frames load", () {
    expect(_go('about:blank'), WebLoginNavigation.load);
    expect(
      _go('https://www.google.com/recaptcha/api2/anchor', mainFrame: false),
      WebLoginNavigation.load,
    );
  });
}
