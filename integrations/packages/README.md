# Kanti in system package managers

The `kanti` command for Chocolatey, the Snap Store and the Arch User Repository. All three use the program files of the release [`cli-v1.0.1`](https://github.com/kantiai/kanti-sdk/releases/tag/cli-v1.0.1).

| Folder | Store | Build |
|---|---|---|
| `chocolatey` | [Chocolatey](https://community.chocolatey.org) | `choco pack` |
| `snap` | [Snap Store](https://snapcraft.io) | `snapcraft` |
| `aur` | [Arch User Repository](https://aur.archlinux.org) | `makepkg` |

The workflow `programs.yml` builds each package, installs it and speaks 50 reference sentences with it.
