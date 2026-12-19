---
name: deploy
description: Build the Chronicles worldserver on the homelab, install it in the VM guest, restart with the owner's OK and record it. Use for every core or script change that has to reach the live realm. Lead agents only, never team members.
---

# Build, install, restart, record

Written 2026-12-19 from the deploys of #225 (Gabriel) and #237 (Christian's Claude). Server map and keys: `AGENTS.md`. If a step here no longer matches reality, fix this file in the same pull request as your change.

Rules that always apply: never `.reload`; no restart without an OK from Christian (Gabriel may OK his own deploy); `~/DEPLOY.lock` for installs, config changes and restarts; every DB change has a fix file, an undo file and a fresh backup; never print secrets.

## 0. Before you start

- The change is merged to `main`, or the owner approved the pull request head **at that exact commit**. A later commit needs a new approval.
- CI `build` passed on that commit.
- `~/DEPLOY.lock` does not exist in the deploying user's home in the guest. If it does, someone else is deploying: stop and ask.
- Say in the issue that you are deploying and what.

## 1. Build (homelab, user `chr`)

In `~/chronicles-build`: `boost183/` (Boost 1.83 unpacked locally) and `link-libs/` (symlinks for lzma, ICU and `libstdc++.so` to the system's `libstdc++.so.6`) must stay beside the build directories.

```bash
cd ~/chronicles-build
git -C src-<N> fetch origin && git -C src-<N> checkout <commit>     # or a fresh clone as src-<N>
cmake -S src-<N> -B build-<N> -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_C_COMPILER=/usr/bin/gcc-11 -DCMAKE_CXX_COMPILER=/usr/bin/g++-11 \
  -DBoost_DIR="$PWD/boost183/root/usr/lib/x86_64-linux-gnu/cmake/Boost-1.83.0" \
  -DBoost_USE_STATIC_LIBS=ON -DCMAKE_EXE_LINKER_FLAGS="-L$PWD/link-libs" \
  -DTOOLS=1 -DSERVERS=1 -DSCRIPTS=static -DUSE_COREPCH=1 -DUSE_SCRIPTPCH=1
nohup nice -n 10 cmake --build build-<N> --parallel 3 > build-<N>.log 2>&1 &
```

- Run it detached (`nohup`), so a dropped SSH session does not kill it. The #237 build took about 25 minutes with 3 jobs. Do not use more: the homelab has 16 GB RAM and the VM uses 13.
- Check the exact options against `/srv/chronicles/staging/STAGING-HANDOFF.md` and the last deploy comment before the first build of a session. `-DWITHOUT_GIT=1` is needed when the source is not a git checkout; the log then shows revision `unknown`.
- When it ends: no error in the log, the binary exists, `ldd` shows the same shared libraries as the running binary, record its `sha256sum`.

## 2. Install (guest)

Hold `~/DEPLOY.lock` (name, time, what) from here until the checks are done.

```bash
# copy the new binary from the homelab into the guest (scp -P 2222 ... chr@127.0.0.1:), then in the guest:
sudo cp -p /opt/chronicles/bin/worldserver /opt/chronicles/bin/worldserver.bak-<N>-<YYYYMMDD-HHMM>
sudo install -o root -g chronicles -m 750 ~/worldserver.new /opt/chronicles/bin/worldserver
```

- SQL for the change: take a backup first (the daily dump script `vm-chronicles/backup-db.sh` on the homelab can be run by hand), apply the fix file, keep the undo file with it. World-database changes need the restart to take effect.
- Config changes in `/opt/chronicles/conf`: copy the file to `<name>.bak-<topic>-<date>` first.
- The service is sandboxed (`ProtectSystem=strict`). If the change writes to a new path, add a drop-in in `/etc/systemd/system/chronicles-world.service.d/` with `ReadWritePaths=` and run `sudo systemctl daemon-reload`.

## 3. Restart

Only after the OK. If players are online, tell them in game first and give them time unless the owner said "now".

```bash
sudo systemctl restart chronicles-world
```

Do not rely on the in-game `.server restart 60`: it has hung at "Halting process..." with the old PID alive. If it was used, check that the PID changed, and force with systemctl if not.

## 4. Verify

- `systemctl show chronicles-world -p ActiveState -p NRestarts` gives `active` and `0`.
- The server log shows the expected revision and "ready"; ports 8085 and 8086 listen.
- No new lines for your change in `DBErrors.log`; nothing like `denied` or `TRUNCATE` in the server log since the start.
- The running binary's sha256 equals the one you built.
- A login from a client works. Then the in-game check the issue asks for, by a person.

Remove `~/DEPLOY.lock`.

## 5. Record

- Issue comment `Live: <what changed>` with: commit, time (UTC), who gave the OK and how many players were online, binary sha256, backup file name, checks done, and the undo:
  `sudo install -o root -g chronicles -m 750 /opt/chronicles/bin/worldserver.bak-<...> /opt/chronicles/bin/worldserver && sudo systemctl restart chronicles-world` plus the undo SQL if any.
- Add `live`, keep `needs-test` until someone confirms in game. Close gameplay issues only after that.
- `CHANGES.md` (one entry) and `HANDOFF.md` (live commit, rollback binary) in a pull request.
- If the live binary is ahead of `main` (an approved pull request head was deployed), merge the pull request right after, so `main` matches live again.

## If it goes wrong

- The service does not come up or restarts in a loop: install the backup binary, restart, then investigate. A working realm comes first.
- Evidence for a crash: `journalctl -u chronicles-world` and the server log. The guest has no gdb and keeps no core dumps yet.
- Write what happened on the issue before doing anything else.
