{ host, ... }:

{
  time.timeZone = host.timeZone;

  i18n = {
    defaultLocale = host.locale;
    inherit (host) extraLocales;
  };
}
