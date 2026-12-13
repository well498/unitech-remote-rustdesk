// UNITECH Remote: product constants used by the UI (see src/unitech.rs for the Rust side).
const String kUnitechProductName = 'UNITECH Remote Suporte';
const String kUnitechVersion = '0.1.4-alpha';
const String kUnitechSourceUrl =
    'https://github.com/well498/unitech-remote-rustdesk';

/// Keeps the home connection bar to "Connect" + "Transfer file"; the stock "more" menu
/// (camera, terminal, TCP tunneling, approval request) stays out of the simple UI.
const bool kUnitechSimpleConnectBar = true;

/// Android: true only in the "controle" build (accessibility service declared; Google Play or ADB
/// only). The default "suporte" build has no accessibility service, so the technician can view this
/// Android's screen but cannot control it. Set with --dart-define=UNITECH_CONTROLE_ANDROID=true.
const bool kUnitechControleAndroid =
    bool.fromEnvironment('UNITECH_CONTROLE_ANDROID', defaultValue: false);
