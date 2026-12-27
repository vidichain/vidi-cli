# vidi-cli

One command to install, verify and drive the VIDI mining stack: a single
bash script that installs the release binaries, checksums every byte before
it is trusted, fetches the inference pack, mines solo or in a pool, and
answers chain questions — read-only.

## Quick start

```bash
curl -fsSL https://raw.githubusercontent.com/vidichain/vidi-cli/main/vidi-cli | bash
vidi install
vidi fetch
vidi mine
```

`bootstrap` installs the script as `vidi` in `~/.local/bin`. Every download
is checked against a published `SHA256SUMS` manifest before anything runs;
checksum failures refuse the install, loudly. Uninstall keeps your data by
default; `vidi uninstall --purge` removes everything (it asks twice).

## What it does

| verb | what it does |
|---|---|
| `install` | download + verify + smoke-test the miner release |
| `fetch` | fetch and re-verify the 8B inference pack |
| `wallet` | generate and show a VIDI key (ML-DSA-87) |
| `mine` | run the miner (solo or pool mode from config) |
| `pool` | configure pool mining and probe the pool |
| `chain` | query the chain (read-only faces) |
| `status` | show saved config and miner state |
| `bootstrap` | install vidi-cli itself |
| `uninstall` | remove the CLI (data kept without `--purge`) |
| `version` | print version |
| `help` | this text |

## Where things live

Everything under `~/.vidi`: `config.env`, downloads, keys, logs. Key files
are referenced by path only — no key material ever lands in argv, environment
variables or command output.

## Requirements

Linux amd64 or Windows (bash + curl + sha256sum), an NVIDIA GPU for mining,
and roughly 60 GB of disk for the model pack. The first `fetch` downloads
~39 GB and re-hashes all of it — patience is part of the design.

## License

Apache-2.0. See `LICENSE`.
