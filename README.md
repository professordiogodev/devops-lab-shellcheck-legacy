<p align="center"><img src="assets/banner.svg" alt="Shell: Rescue the Legacy Scripts" width="100%"></p>

| | |
|-|-|
| **Time** | 45-60 min |
| **Cost** | free |
| **You need** | Bash and `shellcheck` in your Ubuntu environment (`sudo apt install shellcheck`) |

## How this lab works

1. **Fork** this repository to your own GitHub account (button at the top right).
2. Clone **your fork** in your Ubuntu environment (WSL on Windows, your OrbStack machine on Mac).
3. Read the lab below (the same text is in [`LAB.md`](LAB.md)) and follow the mission. A word in angle brackets in a command, like `<handle>` or `<id>`, is a placeholder: replace it, brackets included, with your own value.
4. Answer the questions in [`SUBMISSION.md`](SUBMISSION.md). Where a question asks for output, paste it in a code block. No screenshots needed.
5. Commit and push. Open the **Actions** tab of your fork (click *I understand my workflows, go ahead and enable them* the first time). The **Lab check** shows what is still missing.
6. When the check is green, **submit the URL of your fork** in the course platform.

> [!NOTE]
> The check only looks at your answers and any files the lab asks you to commit. Your instructor reads your work and may ask you to explain any line.

<p align="center"><img src="assets/divider.svg" alt="" width="100%"></p>

**In short:** four old scripts run every night, and one of them just deleted a folder by accident. You run a checking tool called ShellCheck, break each script on purpose to see the danger, then fix all four so they are safe.

| You start with | You finish with |
|----------------|-----------------|
| four working but unsafe scripts in `scripts/` that nobody has read | the same four scripts doing the same job safely, with no ShellCheck warnings, and a green `verify.sh` |

## 🎬 The situation

<p align="center"><img src="assets/gifs/situation.gif?v=fecb6390" width="300" alt="A linter flagging unquoted variables in a script"></p>

On Wednesday night, `cleanup.sh` ran with an empty variable and removed a folder it should never have touched. Four scripts like it run every night from cron: a backup, a cache cleanup, a log rotation and a health check. Nobody has read them in years. Marta, the tech lead: *"Read them, find out what they really do, then make them safe."*

> [!IMPORTANT]
> **Your mission**
> - Run `shellcheck` and **understand** every finding, do not just silence it
> - Break the scripts yourself with hostile input before fixing them
> - Make each script safe and predictable, and prove it with tests

**Time:** 45-60 min | **Cost:** free | **You need:** Bash and `shellcheck` (`sudo apt install shellcheck`)

<p align="center"><img src="assets/divider.svg" alt="" width="100%"></p>

## Part 0 - Set the scene

Fork this repository, clone your fork, and run:

```bash
./setup.sh
```

Run it **without** `sudo`.

The four legacy scripts are in `scripts/`. Open each one and read it before you run anything. What does each do? Who calls it, with which arguments?

<p align="center"><img src="assets/divider.svg" alt="" width="100%"></p>

## Part 1 - Recon: let the linter talk

<p align="center"><img src="assets/gifs/recon.gif?v=2cd93e7f" width="640" alt="Terminal recording: shellcheck findings on the cleanup script, and the command that would run with empty variables"></p>

```bash
shellcheck scripts/*.sh
```

**You should see** a long list. Each finding looks like this (shortened):

```text
In scripts/backup.sh line 7:
         ^-------^ SC2045 (error): Iterating over ls output is fragile. Use globs.
             ^--^ SC2086 (info): Double quote to prevent globbing and word splitting.
```

shellcheck prints a code (like `SC2086`), a line and an explanation. Open the wiki page for each code (`https://www.shellcheck.net/wiki/SC2086`): it has "problematic code" and "correct code" examples.

1. How many findings does each script have? Make a small table: script, number of findings, codes.
2. Which codes repeat? What do they have in common?
3. Which findings are *only style* and which could cause **data loss or a wrong result**?

> [!NOTE]
> **Predict** Which of the four scripts do you think is the most dangerous? Write it down before you test them.

<p align="center"><img src="assets/divider.svg" alt="" width="100%"></p>

## Part 2 - Break them on purpose

Do these in a **scratch directory** (`/tmp/lab`), never against real data. First, from the root of this repo, remember where the scripts are: `export S="$PWD/scripts"` (this gives the name `S` to the scripts folder, so the commands below can say `"$S"/backup.sh`). Each block below starts by moving into `/tmp/lab`, so you can run the blocks in any order. For each hostile input, **write your prediction first**, then run it and compare.

**backup.sh**

```bash
mkdir -p /tmp/lab/src && cd /tmp/lab
echo hello > "src/my file.txt"; echo hi > src/plain.txt
"$S"/backup.sh src "dest dir"
```

What happens to `my file.txt`? How many files does the final message report?

<details>
<summary>Show what happens</summary>

You get `cp: target 'dir/my.bak': No such file or directory` and similar lines: the name `my file.txt` was cut at the space into `my` and `file.txt`, and `"dest dir"` was cut into `dest` and `dir`, so the copies went to the wrong places (look at `ls /tmp/lab`: there are now folders called `dest` and `dir`). The script then says `Backed up 2 files`, although there are 3 inputs and none was copied correctly: it reports success while failing.

</details>

**cleanup.sh**

```bash
mkdir -p /tmp/lab/data/cache /tmp/lab/data/precious; touch /tmp/lab/data/precious/keepme
DATA_DIR=/tmp/lab/data "$S"/cleanup.sh ""
ls /tmp/lab/data/precious
```

What happened to `keepme`?

<details>
<summary>Show what happens</summary>

`keepme` is gone, and so is the whole `precious` folder: with an empty argument the command became `rm -rf /tmp/lab/data//*`, which deletes **everything** under `data`, not just the cache. The script printed `done`, as if all was well.

</details>

Now think about what the same script does when `DATA_DIR` is unset **and** the argument is `cache`. Do **not** run that one: write down, from the code, which path `rm -rf` would receive.

**rotate.sh**

```bash
cd /tmp/lab && mkdir "my logs" && cd "my logs"
for i in 1 2 3 4 5; do touch app$i.log; done
"$S"/rotate.sh "/tmp/lab/my logs"
"$S"/rotate.sh /tmp/lab/does-not-exist
```

What does the second call do to the current directory?

<details>
<summary>Show what happens</summary>

The first call fails to enter the folder (the name has a space, so `cd` gets two words), but the script carries on and deletes logs **in the folder you were standing in**: after it only `app1.log`, `app2.log` and `app5.log` are left. The second call, with a folder that does not exist, does the same: `cd` fails, nothing stops the script, and it prints `kept 3 logs` and exits `0`. A cleanup script that silently works on the wrong folder is how data is lost.

</details>

**health.sh**

```bash
"$S"/health.sh http://127.0.0.1:9 1; echo "exit: $?"
"$S"/health.sh; echo "exit: $?"
```

<details>
<summary>Show what health.sh does</summary>

With a dead address it prints `fail: http://127.0.0.1:9` and exits 1, which is acceptable. With no argument it should print a usage message and exit 2, but it runs `curl` with nothing, prints `curl: no URL specified` and a `[: ==: unary operator expected` error, loops, and ends with `fail:` and exit 1: the problem is hidden behind a wrong message.

</details>

> [!WARNING]
> **Break it** For the worst bug, write a one-sentence incident report: what input, what the script did, what it should have done.

<p align="center"><img src="assets/divider.svg" alt="" width="100%"></p>

## Part 3 - Fix them

**Start with the worked example.** `examples/health.fixed.sh` is `health.sh`, already fixed, with a comment on every change (`FIX 1` to `FIX 8`). Open both side by side and compare them line by line:

```bash
cat scripts/health.sh
cat examples/health.fixed.sh
```

When every `FIX` makes sense, copy it over the original, and check that ShellCheck is now silent for that script:

```bash
cp examples/health.fixed.sh scripts/health.sh
shellcheck scripts/health.sh
```

**Then fix the other three** (`backup.sh`, `cleanup.sh`, `rotate.sh`) the same way, with nano, for example `nano scripts/backup.sh` (`Ctrl+O`, `Enter` saves, `Ctrl+X` closes). After each one, run `shellcheck` on it until it prints nothing. The tools you need (the example uses several of them):

- `#!/usr/bin/env bash` and `set -euo pipefail`
- Quote every expansion: `"$var"`, `"${array[@]}"`
- Argument checks with a usage message and **exit code 2**
- Guards against empty variables: `${VAR:?message}` or an explicit test
- `cd -- "$dir" || exit` (never `cd` without checking)
- Loops over **globs** (`for f in "$dir"/*`), never `for f in $(ls ...)`
- `$( )` instead of backticks, `--` before filenames that might start with `-`

<details>
<summary>Show a hint for backup.sh</summary>

Loop over the files with a glob, not `ls`: `for f in "$src"/*; do`. Skip anything that is not a file (`[ -f "$f" ] || continue`), copy with quotes (`cp -- "$f" "$dest/$(basename -- "$f").bak"`), and count the files in the loop (`count=$((count + 1))`) instead of running `ls | wc -l` again.

</details>

<details>
<summary>Show a hint for cleanup.sh</summary>

This is the one that deleted the wrong folder. Refuse to run when `DATA_DIR` is not set (`: "${DATA_DIR:?DATA_DIR must be set}"`) or when the argument is empty (`[ -n "$subdir" ] || { echo usage...; exit 2; }`), check the folder exists (`[ -d "$target" ]`), and delete its contents with `find "$target" -mindepth 1 -delete` instead of `rm -rf $DATA_DIR/$SUBDIR/*`.

</details>

<details>
<summary>Show a hint for rotate.sh</summary>

`cd -- "$dir" || exit 1` before anything else. `shopt -s nullglob` makes `logs=(*.log)` an empty list when there are no logs, and `${#logs[@]}` is how many there are. ShellCheck does not accept `ls -t` to sort files, so list them oldest-last with `find`:

```bash
mapfile -t old < <(find . -maxdepth 1 -name '*.log' -printf '%T@ %f\n' | sort -rn | tail -n +$((keep + 1)) | cut -d' ' -f2-)
rm -- "${old[@]}"
```

`%T@` is the modification time as a number, so `sort -rn` puts the newest first; `tail -n +4` keeps everything after the first 3.

</details>

Rules of the game:

1. Keep each script's purpose and arguments. The tests call them exactly as before.
2. `shellcheck scripts/*.sh` must print **nothing**: do not add `# shellcheck disable` comments to hide a finding.
3. The scripts must behave on awkward input: spaces in names, empty arguments, missing folders.

> [!NOTE]
> **Think** When is a `# shellcheck disable=SCxxxx` comment actually acceptable? What must come with it?

<p align="center"><img src="assets/divider.svg" alt="" width="100%"></p>

## Part 4 - Prove it

<p align="center"><img src="assets/gifs/verify.gif?v=e013d842" width="640" alt="Terminal recording: verify.sh ending with ALL CHECKS PASSED 17 of 17"></p>

```bash
./verify.sh
```

It runs shellcheck on every script and then exercises each one with the hostile inputs from Part 2 inside a private temporary directory.

<!-- submission:start (generated by labs.py, do not edit) -->
## 📬 Submission

Answer the questions in `SUBMISSION.md` in **your fork** (paste output in code blocks where asked), push, then submit the **URL of your fork**.

**Files to commit**

- The four fixed scripts in `scripts/`, committed to the repo (no `shellcheck disable` comments)

**Questions to answer**

1. Describe the worst bug you found and the input that triggers it. What was the damage, and what is the one-line guard that prevents it?
2. Why does `for f in $(ls dir)` fail on a filename with a space, and what do you use instead?
3. Paste the output of `./verify.sh`. It must end with **ALL CHECKS PASSED**.
<!-- submission:end -->
