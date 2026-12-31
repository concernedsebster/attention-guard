# Attention Guard

A Mac app that blocks sites with feeds, all the time. To unblock one, you earn it in one of three ways:

- **Say it.** Say "I'm being naughty, and I want to use LinkedIn" on camera. This works only on a public network,
  because at home nobody hears you.
- **Write it.** Answer a question in at least 800 characters.
- **Build it.** Take the next lesson of a Python course, and solve its challenge. The 110 lessons go from `print` to backends
  and AI. The editor has live output, checks and hints.

You then get up to 60 minutes. Download the app for free at
[attentionguard.quireapp.fyi](https://attentionguard.quireapp.fyi), or build it yourself. The license is MIT.

## How it works

| Part | Location | Job |
| --- | --- | --- |
| App | `Sources/AttentionGuard` | The windows, the three challenges and the journal |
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

The app opens the site as soon as the challenge is passed, for at most 5 minutes. The last click only sets the time that you
chose. If you close the window without a choice, the site is blocked again.

The daemon also counts the saved time: the time that someone uses the Mac while every site on the list is
blocked. It stops after 5 minutes without input, during sleep, and while a site is open.

The daemon knows a network by the hardware address of its router. It asks nothing of location services. You say once for
each network if it is home or public. "Home" is always accepted. To change it back to public, you must write or code.

The lessons are plain text in the files `Course01…` to `Course10…`. `Lessons.swift` explains the format and has the order. The code
runs with all checks shortly after each key, so the result is ready before you ask for it. The checks decide if code is correct. The language model of macOS only adds a
remark. For a post, the rules check the length and the words. The model then says which kind
of text it is, and finds the question that it answers among four. This works better than to ask a small model if a text is good. The model needs
macOS 26 and Apple Intelligence. Without it, only the rules apply.

The code of a lesson runs with the Python of the Mac (3.9 or later, from python.org, Homebrew or the developer tools), in a
sandbox without network and without writing files. It is stopped after 5 seconds. `PythonLibraries.swift` has small stand-ins for FastAPI and Pydantic, so those
lessons need no installation. macOS has no Python of its own.

`VoiceGate.minimum` sets how loud the sentence must be. It is relative to the microphone, not a true
sound pressure level, because a Mac does not know that.

## Security and privacy

- Speech recognition and face detection run on the Mac. Video and audio are not saved and not sent anywhere.
- The language model runs on the Mac too. Posts, code and drafts are saved as files in
  `~/Library/Application Support/Attention Guard/Journal`, and are not sent anywhere.
- The answers about networks are in a file that only the administrator can read.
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
AG_JOURNAL="$PWD/build/check/journal" AG_CHECK="$PWD/build/check" "build/Attention Guard.app/Contents/MacOS/AttentionGuard"
```

To run every lesson with its examples, its start and its answer, and to see what the language model says about a few texts:

```bash
AG_SOLVE=1 AG_JOURNAL="$PWD/build/check/journal" "build/Attention Guard.app/Contents/MacOS/AttentionGuard"
```

`AG_SOLVE=model` runs only the part with the language model.

`AG_JOURNAL` keeps checks away from your real journal. To test clicks, the mouse drag and the trackpad swipe, start the test daemon, and then:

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
