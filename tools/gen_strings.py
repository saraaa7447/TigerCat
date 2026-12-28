#!/usr/bin/env python3
"""Generate Tiger-compatible .strings files from RunCat Neo's .xcstrings catalogs.

Usage: gen_strings.py <RunCatNeo UserInterface/Resources dir> <output Resources dir>

Writes <lang>.lproj/Localizable.strings and RunnerNames.strings as UTF-16
with a BOM, the encoding every Mac OS X release (10.4 included) reads.
Language folders use the ISO codes Tiger understands (zh_CN / zh_TW
instead of zh-Hans / zh-Hant).
"""
import json
import os
import sys

LANGS = {
    "en": "en", "ja": "ja", "de": "de", "fr": "fr", "es": "es", "ko": "ko",
    "ru": "ru", "vi": "vi", "zh-Hans": "zh_CN", "zh-Hant": "zh_TW",
}

# Keys reused from RunCat Neo.
NEO_KEYS = [
    "runner", "cpuUsage", "memoryUsage", "flipHorizontally", "slowDownUnderLoad",
    "updateInterval", "%lldseconds", "launchAtLogin", "openActivityMonitor",
    "about%@", "quit%@", "customRunners", "oss",
]

# Strings that exist only in this port.
PORT_STRINGS = {
    "showCPUUsageInMenuBar": {
        "en": "Show CPU Usage in Menu Bar",
        "ja": "メニューバーにCPU負荷を表示",
    },
    "openCustomRunnersFolder": {
        "en": "Open Custom Runners Folder\u2026",
        "ja": "カスタムランナーのフォルダを開く\u2026",
    },
    "reloadCustomRunners": {
        "en": "Reload Custom Runners",
        "ja": "カスタムランナーを再読み込み",
    },
    "aboutPort": {
        "en": "An unofficial port of RunCat Neo, by SaraPPC (sarascafe.lenowo.org) for Mac OS 10.4 and later.",
        "ja": "RunCat Neo の非公式移植版。SaraPPC (sarascafe.lenowo.org) 作、Mac OS 10.4 以降に対応。",
    },
    "website": {
        "en": "Website",
        "ja": "ウェブサイト",
    },
    "donate": {
        "en": "Donate",
        "ja": "寄付",
    },
    "version%@%@": {
        "en": "Version %@ (%@)",
        "ja": "バージョン %@ (%@)",
    },
}


def escape(text):
    return text.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n")


def value_for(entry, lang):
    unit = entry.get("localizations", {}).get(lang, {}).get("stringUnit")
    return unit.get("value") if unit else None


def write_strings(path, pairs):
    lines = ['"%s" = "%s";' % (escape(k), escape(v)) for k, v in pairs]
    with open(path, "wb") as f:
        f.write(("\n".join(lines) + "\n").encode("utf-16"))  # BOM included


def main():
    src, out = sys.argv[1], sys.argv[2]
    neo = json.load(open(os.path.join(src, "Localizable.xcstrings"), encoding="utf-8"))["strings"]
    names = json.load(open(os.path.join(src, "RunnerNames.xcstrings"), encoding="utf-8"))["strings"]
    for lang, folder in LANGS.items():
        directory = os.path.join(out, folder + ".lproj")
        os.makedirs(directory, exist_ok=True)
        pairs = []
        for key in NEO_KEYS:
            value = value_for(neo[key], lang) or value_for(neo[key], "en")
            # The port is a different app; keep the RunCat Neo name only where
            # the sentence is about the original project.
            if key == "launchAtLogin":
                value = value.replace("RunCat Neo", "TigerCat")
            pairs.append((key, value))
        for key, table in PORT_STRINGS.items():
            if lang in table:
                pairs.append((key, table[lang]))
        write_strings(os.path.join(directory, "Localizable.strings"), pairs)
        runner_pairs = []
        for key, entry in names.items():
            value = value_for(entry, lang)
            if value:
                runner_pairs.append((key, value))
        write_strings(os.path.join(directory, "RunnerNames.strings"), runner_pairs)
        print("wrote", directory)


if __name__ == "__main__":
    main()
