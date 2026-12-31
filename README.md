# cici

**Cisco AnyConnect VPN from the macOS terminal, one-time code included.**

`cici connect` logs in with your username, password and one-time code, then brings the tunnel
up with [OpenConnect](https://www.infradead.org/openconnect/). No browser and no Cisco app.

![macOS](https://img.shields.io/badge/macOS-black?logo=apple)
![Shell](https://img.shields.io/badge/shell-zsh-informational)
![License](https://img.shields.io/badge/license-MIT-green)

It is for gateways that ask for the username and password **in the AnyConnect app itself**. If
yours opens a web login page, use the sibling project [anvpn](https://github.com/arastu/anvpn).

## Install

Needs [Homebrew](https://brew.sh).

```bash
curl -fsSL https://raw.githubusercontent.com/arastu/cici/main/install.sh | bash
```

Or from a clone: `bash install.sh`. Either way you get one script, `cici`, in Homebrew's `bin`.

## Use

```bash
nano ~/.cici.conf     # server and username
cici connect
cici status
cici disconnect
```

| Command | What it does |
| --- | --- |
| `cici connect` | Connect |
| `cici connect --full` | Send all IPv4 traffic through the VPN this time |
| `cici connect --debug` | Stay in the foreground and show OpenConnect's output |
| `cici disconnect` | Disconnect, restoring routes and DNS |
| `cici toggle` / `cici reconnect` | Switch the VPN on or off / restart it with the current config |
| `cici status` | Tunnel, routing and DNS |
| `cici test <host\|ip>` | Check whether traffic to a host uses the VPN |
| `cici env` | What the gateway pushed: routes, DNS, domain |
| `cici logs` | OpenConnect's output from the last connect |
| `cici launcher` | Write commands for Raycast or Tinycast |
| `cici sudoers` | Print a passwordless-sudo rule |

## Configure

`cici setup` (run by the installer) creates `~/.cici.conf`; [`cici.conf.example`](cici.conf.example)
shows what is in it. The file holds `key=value` lines, with no spaces around `=`. Values are read literally, so
a password can contain any character.

| Key | Meaning |
| --- | --- |
| `address` | Gateway, e.g. `vpn.example.com` or `vpn.example.com:8443` (required) |
| `user` | Username (required) |
| `password` or `password_cmd` | The password, or a command that prints it. With neither, cici asks |
| `totp` or `totp_cmd` | The TOTP secret (base32 or `otpauth://`), or a command that prints a code. With neither, cici asks |
| `otp=no` | The gateway wants no one-time code |
| `routes` | Networks to send through the VPN, e.g. `10.0.0.0/8 172.16.0.0/12` |
| `dns` | `split` (default) or `none` |
| `dns_domains` | More domains to resolve with the VPN's DNS servers |
| `authgroup`, `servercert` | Passed to OpenConnect, if your gateway needs them |

### Keeping secrets safe

A password and TOTP secret in the same file means anyone who can read that file can log in as
you. cici makes the file readable only by you, but these are safer:

- Leave `totp` out and type the code from your phone.
- Keep the secrets in the Keychain. `-w` at the end asks for the value, so it stays out of your
  shell history:

  ```bash
  security add-generic-password -U -a "$USER" -s cici-password -w
  ```
  ```
  password_cmd=security find-generic-password -w -s cici-password
  ```

Check that your organization allows storing the TOTP secret on your computer.

### Full or split tunnel

By default the gateway decides, and `cici status` shows the result. Set `routes` to send only
those networks through the VPN, or use `cici connect --full` to send all IPv4 traffic.

### DNS

The VPN's DNS servers answer only for the VPN's own domain and `dns_domains`, even with a full
tunnel. System Settings is never changed. To check an internal name use `cici test <host>`;
`dig` and `nslookup` do not see this kind of DNS setup.

### No Mac password on every connect

OpenConnect needs root, so `sudo` may ask for your Mac password. To skip that, which the launcher
commands need:

```bash
cici sudoers | sudo tee /etc/sudoers.d/cici >/dev/null && sudo chmod 440 /etc/sudoers.d/cici
```

OpenConnect runs scripts as root, so this effectively gives your account passwordless root.

## Troubleshooting

- **Login failed:** cici tries once, because repeated wrong passwords can lock an account. If the
  code was rejected, wait for the next one before trying again. See `cici logs`.
- **Code always rejected:** check that your Mac's clock is set automatically.
- **Internal name does not resolve:** add its domain to `dns_domains` and run `cici reconnect`.
- **Internal site times out:** run `cici test <host>`. If it does not use the VPN, add its network
  to `routes`.
- **Connection dropped:** cici does not log in again by itself. Run `cici connect`.

## Test

```bash
zsh tests/cici_test.zsh
```

The tests are offline and need no root.

## Uninstall

```bash
curl -fsSL https://raw.githubusercontent.com/arastu/cici/main/uninstall.sh | bash
```

## License

MIT. Not affiliated with Cisco; AnyConnect is a Cisco trademark.
