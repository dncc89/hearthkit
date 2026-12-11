"""Installs or updates Spoken and its English voice packs from Spoken's pack server, file by file.

Usage: python3 spoken.py <AddOns folder>   (install.sh runs it)

Spoken's own installer, Spoken Manager, reads the same channel: index-v2.json names each pack's
current rev, packs/<id>/<rev>.json lists its files by sha256, and blobs/<sha256> serves each file.
A rerun downloads only files that changed; an interrupted run resumes from the blobs it kept.
"""
import concurrent.futures
import hashlib
import json
import os
import shutil
import sys
import threading
import time
import urllib.request
import zipfile

BASE = "https://packs.spoken.quest/"
HEADERS = {"User-Agent": "Hearthkit-installer"}
PACKS = [
    "SpokenQuestsAudioAlliance",
    "SpokenQuestsAudioHorde",
    "SpokenQuestsAudioShared",
    "SpokenQuestsAudioGossip",
    "SpokenPlacesAudio",
    "SpokenReadablesAudio",
    "SpokenBossesAudio",
]
PARALLEL = 12


def say(message):
    print(message, flush=True)


def fetch(url):
    for attempt in range(4):
        try:
            with urllib.request.urlopen(urllib.request.Request(url, headers=HEADERS), timeout=60) as res:
                return res.read()
        except OSError:
            if attempt == 3:
                raise
            time.sleep(2 * (attempt + 1))


def signed(url):
    """The signed JSON text of an envelope ({"signed": "...", "sig": "..."})."""
    return json.loads(fetch(url))["signed"]


def sha256_file(path):
    digest = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            digest.update(chunk)
    return digest.hexdigest()


def matches(path, sha, size):
    try:
        return os.path.getsize(path) == size and sha256_file(path) == sha
    except OSError:
        return False


def download_blob(cache, sha, size, progress):
    """blobs/<sha> into the cache, checked against its hash; a blob kept from an earlier run is reused."""
    path = os.path.join(cache, sha)
    if matches(path, sha, size):
        progress(size)
        return path
    part = path + ".part"
    for attempt in range(4):
        try:
            digest = hashlib.sha256()
            req = urllib.request.Request(BASE + "blobs/" + sha, headers=HEADERS)
            with urllib.request.urlopen(req, timeout=60) as res, open(part, "wb") as out:
                for chunk in iter(lambda: res.read(1 << 16), b""):
                    out.write(chunk)
                    digest.update(chunk)
            if digest.hexdigest() != sha:
                raise OSError("hash mismatch for blob " + sha)
            os.replace(part, path)
            progress(size)
            return path
        except OSError:
            if attempt == 3:
                raise
            time.sleep(2 * (attempt + 1))


class Progress:
    def __init__(self, label, total):
        self.label, self.total, self.done, self.shown = label, total, 0, -1
        self.lock = threading.Lock()

    def __call__(self, size):
        with self.lock:
            self.done += size
            step = self.done * 20 // max(self.total, 1)
            if step == self.shown:
                return
            self.shown = step
            sys.stdout.write("\r  %s: %d / %d MB" % (self.label, self.done >> 20, self.total >> 20))
            if self.done >= self.total:
                sys.stdout.write("\n")
            sys.stdout.flush()


def safe_path(rel):
    parts = rel.split("/")
    return rel and not rel.startswith("/") and ".." not in parts and "" not in parts and ":" not in rel and "\\" not in rel


def version_tuple(v):
    return tuple(int(x) for x in v.split("."))


def toc_version(folder):
    toc = os.path.join(folder, os.path.basename(folder) + ".toc")
    try:
        with open(toc, encoding="utf-8", errors="replace") as f:
            for line in f:
                if line.startswith("## Version:"):
                    return line.split(":", 1)[1].strip()
    except OSError:
        pass
    return None


def install_addon(addons, cache, index):
    copies = [c for c in index.get("addons", {}).get("spoken", []) if "-" not in c["version"]]
    newest = max(copies, key=lambda c: version_tuple(c["version"]))
    if toc_version(os.path.join(addons, "Spoken")) == newest["version"]:
        say("Spoken %s already installed" % newest["version"])
        return
    say("Spoken %s:" % newest["version"])
    blob = download_blob(cache, newest["sha256"], newest["size"], Progress("Spoken", newest["size"]))
    unpacked = os.path.join(cache, "spoken-addon")
    shutil.rmtree(unpacked, ignore_errors=True)
    with zipfile.ZipFile(blob) as z:
        z.extractall(unpacked)
    for name in sorted(os.listdir(unpacked)):
        target = os.path.join(addons, name)
        if os.path.islink(target):
            say("  skipped %s: it is a symlink" % name)
            continue
        shutil.rmtree(target, ignore_errors=True)
        shutil.move(os.path.join(unpacked, name), target)
    say("installed Spoken %s" % newest["version"])


def install_pack(addons, cache, pack_id, entry):
    text = signed("%spacks/%s/%s.json" % (BASE, pack_id, entry["rev"]))
    if hashlib.sha256(text.encode("utf-8")).hexdigest() != entry["manifestSha256"]:
        raise SystemExit("%s: manifest doesn't match the index; try again later" % pack_id)
    manifest = json.loads(text)
    files = manifest["files"]
    if not all(safe_path(f["path"]) for f in files):
        raise SystemExit("%s: manifest has an unsafe path" % pack_id)
    folder = os.path.join(addons, pack_id)

    def local(f):
        return os.path.join(folder, *f["path"].split("/"))

    needed = [f for f in files if not matches(local(f), f["sha256"], f["size"])]
    blobs = {f["sha256"]: f["size"] for f in needed}
    total = sum(blobs.values())
    free = shutil.disk_usage(addons).free
    if total + (64 << 20) > free:
        raise SystemExit("%s: needs about %d MB free, %d MB left" % (pack_id, total >> 20, free >> 20))
    if needed:
        progress = Progress(pack_id, total)
        with concurrent.futures.ThreadPoolExecutor(PARALLEL) as pool:
            for job in [pool.submit(download_blob, cache, sha, size, progress) for sha, size in blobs.items()]:
                job.result()
        uses = {}
        for f in needed:
            uses[f["sha256"]] = uses.get(f["sha256"], 0) + 1
        for f in needed:
            dest = local(f)
            os.makedirs(os.path.dirname(dest), exist_ok=True)
            blob = os.path.join(cache, f["sha256"])
            uses[f["sha256"]] -= 1
            # The cache sits in the AddOns folder, so the last use of a blob is a rename, not a copy.
            if uses[f["sha256"]] == 0:
                os.replace(blob, dest)
            else:
                shutil.copyfile(blob, dest)
    keep = {os.path.normcase(local(f)) for f in files}
    for root, dirs, names in os.walk(folder, topdown=False):
        for name in names:
            path = os.path.join(root, name)
            if os.path.normcase(path) not in keep:
                os.remove(path)
        if root != folder and not os.listdir(root):
            os.rmdir(root)
    say("installed %s (%d files, %d MB downloaded)" % (pack_id, len(files), total >> 20))


def main():
    addons = sys.argv[1]
    state_file = os.path.join(addons, ".hearthkit-spoken.json")
    cache = os.path.join(addons, ".hearthkit-spoken-cache")
    os.makedirs(cache, exist_ok=True)
    try:
        with open(state_file) as f:
            state = json.load(f)
    except (OSError, ValueError):
        state = {}

    index = json.loads(signed(BASE + "index-v2.json"))
    install_addon(addons, cache, index)
    for pack_id in PACKS:
        entry = index["packs"][pack_id]
        toc = os.path.join(addons, pack_id, pack_id + ".toc")
        if state.get(pack_id) == entry["rev"] and os.path.isfile(toc):
            say("%s already up to date" % pack_id)
            continue
        if os.path.islink(os.path.join(addons, pack_id)):
            say("skipped %s: it is a symlink" % pack_id)
            continue
        install_pack(addons, cache, pack_id, entry)
        state[pack_id] = entry["rev"]
        with open(state_file, "w") as f:
            json.dump(state, f, indent=1)
        # Blobs of a finished pack are in place; dropping them keeps the peak disk use to one pack.
        for name in os.listdir(cache):
            path = os.path.join(cache, name)
            if os.path.isfile(path):
                os.remove(path)
    shutil.rmtree(cache, ignore_errors=True)


if __name__ == "__main__":
    try:
        main()
    except OSError as err:
        raise SystemExit("\nSpoken: download failed (%s). Run the installer again to resume." % err)
