user_pref("widget.use-xdg-desktop-portal.file-picker", 1);
user_pref("widget.use-xdg-desktop-portal.mime-handler", 1);
user_pref("widget.use-xdg-desktop-portal.open-uri", 1);
user_pref("devtools.chrome.enabled", true);
user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);

// no telemetry, studies, crash reports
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

// dns through the system (mullvad), never the browser's own DoH
user_pref("network.trr.mode", 5);
// no connections before a click: prefetch, predictor, speculative connects
user_pref("network.prefetch-next", false);
user_pref("network.dns.disablePrefetch", true);
user_pref("network.predictor.enabled", false);
user_pref("browser.urlbar.speculativeConnect.enabled", false);
user_pref("browser.places.speculativeConnect.enabled", false);
// webrtc shows only the vpn address, not local ones (calls still work)
user_pref("media.peerconnection.ice.default_address_only", true);
user_pref("media.peerconnection.ice.no_host", true);

// https only, strict tracking protection (per-site off via the shield icon)
user_pref("dom.security.https_only_mode", true);
user_pref("browser.contentblocking.category", "strict");
// passwords live in keepassxc
user_pref("signon.rememberSignons", false);
// no search and form history
user_pref("browser.formfill.enable", false);
