# JeDev — Linux builds

Experimental builds of JeDev, a Java IDE, for Linux x86_64. Personal project, not a product: no support,
and things may break between builds.

## Install or update

```bash
curl -fsSL https://prasenjithiwale.github.io/edge-notes-apt/exp-java-ide/install.sh | bash
```

No sudo needed: it installs into `~/.local` (the IDE in `~/.local/opt/exp-java-ide`, the launcher
`~/.local/bin/exp-java-ide`, a menu entry). Run the same command again to update; the previous version
is kept next to the new one.

Start **JeDev** from the app menu, or `exp-java-ide /path/to/project` (the command keeps this name).

Needs a graphical session (X11 or Wayland), Vulkan drivers (`mesa-vulkan-drivers` or the vendor
driver) and a JDK 21 for your projects. The installer lists missing system libraries.

## Logs

Each run writes `~/.local/state/exp-java-ide/ide.log` (the run before is `ide.log.1`). For more detail:
`RUST_LOG=debug exp-java-ide /path/to/project`.

## Remove

```bash
curl -fsSL https://prasenjithiwale.github.io/edge-notes-apt/exp-java-ide/install.sh | bash -s -- --uninstall
```

## Files

| File | What |
|---|---|
| `LATEST` | The newest version |
| `exp-java-ide-<version>-linux-x86_64.tar.gz` | The builds (the three newest are kept) |
| `SHA256SUMS` | Checksums of the builds |
| `install.sh` | The installer above |

This folder is published by hand from the IDE's source repository; it is not part of Ledge and Ledge's
release workflow does not touch it.
