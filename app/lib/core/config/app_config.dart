/// Cloudflare Worker that drives a real browser with Playwright (#53). It
/// can be overridden with --dart-define=FORM_FILLER_URL=...
const String formFillerUrl = String.fromEnvironment(
  'FORM_FILLER_URL',
  defaultValue:
      'https://dreamjob-form-filler.santiagoespinosagiraldo1.workers.dev',
);

/// Application form of a fictional company served by the same worker, used
/// in demos because real portals ask for logins and captchas.
const String demoApplicationFormUrl = '$formFillerUrl/demo';
