# Attention Guard

A Mac app that blocks sites with feeds, all the time. To unblock one, you say
"I'm being naughty, and I want to use LinkedIn" on camera. You then get up to 60 minutes.

Buy the finished app for $1.99 at [attentionguard.quireapp.fyi](https://attentionguard.quireapp.fyi), or build it
yourself for free. The license is MIT.

## How it works

| Part | Location | Job |
| --- | --- | --- |
| App | `Sources/AttentionGuard` | The window, and the camera and microphone challenge |
| Daemon | `Sources/attention-guardd` | Runs as root, starts with the Mac, keeps the block in place |
| Rules | `Sources/GuardCore` | Block list, sentence check, hosts file and firewall rules |
| Speech | `Sources/GuardSpeech` | On-device speech recognition, and the voice gate that turns quiet speech into silence |

The daemon blocks each site in three ways:

1. It lists the site's host names in a marked section of `/etc/hosts`.
2. It blocks the site's own network addresses in the macOS firewall (`pf`). This applies only to
   networks that belong to that one company, such as Meta. LinkedIn, X, Substack and YouTube use
   shared networks, and a permanent block there would break other sites.
3. When an unblock ends, it blocks all known addresses of that site for 20 seconds. This closes pages
   that are still connected.

Slow system tools, such as the DNS cache and the firewall, run in the background. The daemon answers the app at once.

The daemon sleeps until something happens. macOS wakes it when the hosts file changes, and it repairs the file in
less than a second. It also checks everything every 10 seconds, and the firewall every 60 seconds. When nobody uses
the Mac, it checks the hosts file every 30 seconds and leaves the firewall check out.
Unblock times are kept in memory only, so a restart blocks everything again.

The daemon also counts the saved time: the time that someone uses the Mac while every site on the list is
blocked. It stops after 5 minutes without input, during sleep, and while a site is open.

`VoiceGate.minimum` sets how loud the sentence must be. It is relative to the microphone, not a true
sound pressure level, because a Mac does not know that.

## Security and privacy

- Speech recognition and face detection run on the Mac. Video and audio are not saved and not sent anywhere.
- The app has no accounts and no analytics. The daemon asks the DNS server for the addresses of the sites on the list.
- The daemon runs as root. It accepts orders only from the app that installed it, which macOS checks by signature.
  The hardened runtime stops other programs from loading code into the app.
- The daemon checks every site name again before it writes to a system file.
- The block is a promise to yourself, not a wall against an attacker. An administrator can remove it, and a changed
  copy of the app can skip the challenge.
- To report a security problem, use "Report a vulnerability" in the Security tab on GitHub.

## Build

You need Xcode. The release build also downloads `dmgbuild`, a tool that makes the disk image. It needs Python 3.10 or later.

```bash
swift test                      # rules and engine
scripts/build-app.sh            # release app, and build/AttentionGuard.dmg
```

To work on the app without blocking anything on your Mac:

```bash
scripts/build-app.sh --debug
scripts/dev-daemon.sh start     # uses a copy of the hosts file in build/test-root
open -n "build/Attention Guard.app" --env AG_TEST_ROOT="$PWD/build/test-root"
scripts/dev-daemon.sh stop
```

To save a picture of every screen, in light and dark:

```bash
mkdir -p build/check
# Add AG_SCREENS=blocked,open to draw only some of them.
AG_CHECK="$PWD/build/check" "build/Attention Guard.app/Contents/MacOS/AttentionGuard"
```

To test clicks, the mouse drag and the trackpad swipe, start the test daemon, and then:

```bash
AG_TEST_ROOT="$PWD/build/test-root" AG_CHECK=none AG_TOUCH="$PWD/build/check" \
  "build/Attention Guard.app/Contents/MacOS/AttentionGuard"
```

The design is black and white with system fonts and controls. It uses Liquid Glass on macOS 26 and later,
and standard controls on macOS 14 and 15 (`Sources/AttentionGuard/Style.swift`). Open `scripts/AppIcon.icon` in Icon Composer to
change the icon. `swift scripts/make-sounds.swift` makes the lock sounds in `scripts/sounds`.

Change the version in `Sources/GuardCore/Constants.swift` for each release. After an update, the app
asks people to reconnect, because the daemon accepts only the exact app that installed it.

## Remove the warning at first open

Join the Apple Developer Program, create a "Developer ID Application" certificate, then build with
`SIGN_IDENTITY="Developer ID Application: ..." scripts/build-app.sh`, and notarize the disk image with
`xcrun notarytool submit --wait` and `xcrun stapler staple`.

## Emergency removal

Use this only if the app cannot remove itself. It needs an administrator.

```bash
sudo launchctl bootout system/app.attentionguard.daemon
sudo rm -f /Library/LaunchDaemons/app.attentionguard.daemon.plist /Library/PrivilegedHelperTools/app.attentionguard.daemon
sudo sed -i '' '/^# BEGIN ATTENTION GUARD/,/^# END ATTENTION GUARD/d' /etc/hosts
sudo pfctl -a com.apple/AttentionGuard -F rules
sudo rm -rf "/Library/Application Support/Attention Guard"
```
