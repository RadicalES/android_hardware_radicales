# tailscaled prebuilt

| | |
|---|---|
| Version | 1.106.4 |
| Source | `https://pkgs.tailscale.com/stable/tailscale_1.106.4_arm64.tgz` (Tailscale's static Linux build) |
| Tarball SHA-256 | `60f9338104b1fef6cb1a9bfc2343ada46af245f31ec725851df267b8fa4d987d` |
| `arm64/tailscaled` SHA-256 | `0fff30f0670b294fe2715bef5c985f116db7c466c95605c652e646b5281e9a2a` (after `llvm-strip`) |
| License | BSD-3-Clause, [LICENSE](LICENSE) (Tailscale Inc & contributors) |

The static Linux build runs on Android unchanged: it needs no libc, and in userspace networking mode
no tun device. Only `tailscaled` is shipped; the device is controlled through its LocalAPI socket
(Settings), not the `tailscale` CLI.

Update with `../tools/update-tailscaled <version>`, then update this table.
