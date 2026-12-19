# Translating niri-shell

Copy [desktop/locales/en.json](desktop/locales/en.json) to a file such as
`de.json` or `pt-BR.json` in the same folder. Keep the keys and translate the
values. Preserve placeholders such as `%1`. Omit untranslated entries to use
the base language, then English. Regional tags are case-insensitive.

The desktop, greeter and lock screen share these files. The desktop follows
the system locale by default. To try a language for the current desktop session,
run the following commands after deploying the new file.

```sh
qs -c niri ipc call language set de
qs -c niri ipc call language translations > translations.json
qs -c niri ipc call language set auto
```

The export contains shell catalogs and the messages of enabled service widgets.
Edit the individual locale files to change the shell. Widget providers supply
their own messages. Authentication messages from PAM and application names
from desktop entries are supplied by their respective providers.
