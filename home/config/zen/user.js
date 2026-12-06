user_pref("widget.use-xdg-desktop-portal.file-picker", 1);
user_pref("widget.use-xdg-desktop-portal.mime-handler", 1);
user_pref("widget.use-xdg-desktop-portal.open-uri", 1);
// tg:// links: hand out, NOT "unknown protocol"
user_pref("network.protocol-handler.external.tg", true);
user_pref("devtools.chrome.enabled", true);
user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);

// No telemetry, studies, crash reports
user_pref("toolkit.telemetry.enabled", false);
user_pref("toolkit.telemetry.unified", false);
user_pref("datareporting.healthreport.uploadEnabled", false);
user_pref("datareporting.policy.dataSubmissionEnabled", false);
user_pref("app.shield.optoutstudies.enabled", false);
user_pref("app.normandy.enabled", false);
user_pref("browser.tabs.crashReporting.sendReport", false);
user_pref("browser.discovery.enabled", false);
user_pref("extensions.getAddons.showPane", false);
user_pref("extensions.htmlaboutaddons.recommendations.enabled", false);

// DNS via system (Mullvad), NEVER browser DoH
user_pref("network.trr.mode", 5);
// No connections before a click: prefetch, predictor, speculative
user_pref("network.prefetch-next", false);
user_pref("network.dns.disablePrefetch", true);
user_pref("network.predictor.enabled", false);
user_pref("browser.urlbar.speculativeConnect.enabled", false);
user_pref("browser.places.speculativeConnect.enabled", false);
// WebRTC shows ONLY VPN address (calls still work)
user_pref("media.peerconnection.ice.default_address_only", true);
user_pref("media.peerconnection.ice.no_host", true);

// HTTPS only, strict tracking protection (per-site via shield icon)
user_pref("dom.security.https_only_mode", true);
user_pref("browser.contentblocking.category", "strict");
// Passwords in KeePassXC
user_pref("signon.rememberSignons", false);
// No search and form history
user_pref("browser.formfill.enable", false);
