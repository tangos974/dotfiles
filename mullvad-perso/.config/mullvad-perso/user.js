/* Mullvad Perso profile (default browsing profile) */

/* Enable userChrome.css */
user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);

/* Dark theme */
user_pref("ui.systemUsesDarkTheme", 1);
user_pref("layout.css.prefers-color-scheme.content-override", 0);

/* Disable letterboxing for regular browsing */
user_pref("privacy.resistFingerprinting.letterboxing", false);

/* Enable history */
user_pref("places.history.enabled", true);
user_pref("browser.privatebrowsing.autostart", false);

/* Session restore settings */
user_pref("browser.sessionstore.interval", 600000);

/* Memory/cache reduction (pairs with Auto Tab Discard) */
/* Explicit =true to undo a prior user.js that set these to false (prefs.js persists). */
user_pref("browser.cache.disk.enable", true);
user_pref("browser.cache.memory.enable", true);
user_pref("network.prefetch-next", false);
user_pref("browser.sessionhistory.max_total_viewers", 0);
user_pref("browser.sessionstore.max_tabs_undo", 5);

/* Encrypted DNS: the browser's built-in default (doh-mullvad.quad9.net) answers
   REFUSED to French IPs since 2026-11-24, and DoH mode 3 has no fallback, so
   nothing resolves. Pin Digitale Gesellschaft (Swiss non-profit, no logging,
   unfiltered); drop this block to return to the browser default. */
user_pref("network.trr.uri", "https://dns.digitale-gesellschaft.ch/dns-query");
