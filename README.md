# Diary Pod - A Blogging Platform to Manage Your Diary Notes

[![Flutter](https://img.shields.io/badge/Flutter-%2302569B.svg?style=for-the-badge&logo=Flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/dart-%230175C2.svg?style=for-the-badge&logo=dart&logoColor=white)](https://dart.dev)

[![Github Docs](https://img.shields.io/badge/GitHub-Pages-green?logo=gitbook)](https://gjwgit.github.io/diarypod)
[![Github Repo](https://img.shields.io/badge/GitHub-Repo-blue?logo=github)](https://github.com/gjwgit/diarypod)
[![GitHub License](https://img.shields.io/github/license/gjwgit/diarypod)](https://raw.githubusercontent.com/gjwgit/diarypod/dev/LICENSE)
[![GitHub Version](https://img.shields.io/badge/dynamic/yaml?url=https://raw.githubusercontent.com/gjwgit/diarypod/dev/pubspec.yaml&query=$.version&label=version&logo=github)](https://github.com/gjwgit/diarypod/blob/dev/CHANGELOG.md)
[![GitHub Last Updated](https://img.shields.io/github/last-commit/gjwgit/diarypod?label=last%20updated)](https://github.com/gjwgit/diarypod/commits/dev/)
[![GitHub Commit Activity (dev)](https://img.shields.io/github/commit-activity/w/gjwgit/diarypod/dev)](https://github.com/gjwgit/diarypod/commits/dev/)
[![GitHub Issues](https://img.shields.io/github/issues/gjwgit/diarypod)](https://github.com/gjwgit/diarypod/issues)

[DiaryPod](https://gjwgit.github.io/diarypod/) allows you to record,
notate, and maintain your record of events. It is like a personal
blogging tool supporting note taking during meetings.  It can also
keep track of upcoming events. You can search your notes and you can
include tags for each note. All data is stored securely and privately
on your personal online data store
([Pod](https://solidproject.org/about)). A Pod is optional: you can
start using DiaryPod straight away, with your entries kept on your
device until you log in. The app is supported by
[Togaware](https://togaware.com) and implemented by [Graham
Williams](https://togaware.com/Graham.Williams.html) pair coding with
[Claude Code](https://claude.com/product/claude-code) using
[Flutter](https://flutter.dev)'s
[SolidUI](https://github.com/anusii/solidui) package for cross
platform development.

Solid Pods are a new approach to handling your personal data on the
World Wide Web and is the latest innovation from the inventor of the
WWW, Sir Tim Berners-Lee. Obtain a Pod for yourself on any Solid
server and link it to your app.

We make this project available for free so if you appreciate the app
then please show some ❤️ and tap on the star at
[GitHub](https://github.com/gjwgit/diarypod) to support our work.  See
the [AU Solid Community](https://solidcommunity.au) **showcase** for
many more apps using the Solid ecosystem.

The latest version of the app can be run online at
[diarypod.solidcommunity.au](https://diarypod.solidcommunity.au) with no
installation required (a Solid login is optional), or downloaded
and installed for your platform from the [Solid Community
AU](https://solidcommunity.au) repository:

<!-- markdownlint-disable MD036 -->
+ **Web**
  [solidcommunity](https://diarypod.solidcommunity.au/);
+ **Android**
  [apk](https://solidcommunity.au/installers/diarypod.apk);
+ **GNU/Linux**
  [deb](https://solidcommunity.au/installers/diarypod_amd64.deb) or
  [snap](https://solidcommunity.au/installers/diarypod_amd64.snap) or
  [zip](https://solidcommunity.au/installers/diarypod-linux.zip);
+ **macOS**
  [dmg](https://solidcommunity.au/installers/diarypod-macos.dmg) or
  [zip](https://solidcommunity.au/installers/diarypod-macos.zip);
+ **Windows**
  [exe](https://solidcommunity.au/installers/diarypod-windows-inno.exe) or
  [zip](https://solidcommunity.au/installers/diarypod-windows.zip).

[Installation
details](https://github.com/gjwgit/diarypod/blob/dev/installers/README.md)
are available for all platforms.

Contributions are welcome. Visit
[github](https://github.com/gjwgit/diarypod) to submit an issue or,
even better, fork the repository yourself, update the code, and submit
a Pull Request. The app is implemented in
[Flutter](https://flutter.dev) using
[solidui](https://pub.dev/packages/solidui). Thanks.

## Introduction

In old school we kept notes from meetings in a paper notebook that we
kept to ourselves for our own reference. Today we keep them in
electronic files, and often have them collected online.  But keeping
your notes online risks them being scanned or scammed for AI or for
fraud. We need to protect our notes. By storing all of our notes
securely and privately in personal online data stores (PODs) on Solid
servers on the cloud we can be free to collect our personal
information and store it securely while having access to it from any
where on any of our devices.

## Data and privacy

Your entries are stored in your Solid Pod, encrypted, as `diary.ttl`
in the app's `diarypod` directory. You log in to your Pod from the
login page or the status bar, and your security key is managed from
the status bar.

Until you log in to a Pod (or if you decline the security key) your
entries are kept on this device instead, unencrypted in the app's
private storage. On a device that has never been logged in to a Pod
DiaryPod opens straight into the app, and the close button on the
login page does the same. The first time you log in with your
security key, the entries on the device are added to those on the
Pod (an entry the Pod already has, by id, keeps its Pod copy), saved
to the Pod, and removed from the device. After that DiaryPod starts
with your Pod, showing the login page if the saved session has
expired.
