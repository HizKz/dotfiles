import assert from "node:assert/strict";
import { execFile } from "node:child_process";
import { chmod, mkdir, mkdtemp, readFile, rm, writeFile } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
import { test } from "node:test";
import { promisify } from "node:util";

const exec = promisify(execFile);
const script = resolve("assets/open-repository-in-herdr.sh");

async function fixture(t, mode) {
  const base = await mkdtemp(join(tmpdir(), "raycast-open-test-"));
  t.after(() => rm(base, { recursive: true, force: true }));
  const home = join(base, "home");
  const bin = join(base, "bin");
  const repository = join(home, "ghq", "github.com", "alice", "project");
  const log = join(base, "calls");
  const state = join(base, "state");
  await mkdir(bin, { recursive: true });
  await mkdir(repository, { recursive: true });
  async function command(name, body) {
    const path = join(bin, name);
    await writeFile(path, `#!/bin/sh\n${body}\n`);
    await chmod(path, 0o755);
  }
  await command("ghq", 'printf "%s\\n" "$REPOSITORY"');
  await command("wezterm", 'printf "wezterm %s\\n" "$*" >> "$CALL_LOG"\nexit 0');
  await command("open", 'printf "open %s\\n" "$*" >> "$CALL_LOG"\nexit 0');
  await command("herdr", `
    printf "herdr %s\\n" "$*" >> "$CALL_LOG"
    if [ "$1 $2" = "workspace list" ]; then
      if [ "$MODE" = mismatch ]; then
        printf '%s\\n' '{"error":{"code":"protocol_mismatch","message":"client protocol 22 is newer than server protocol 16"}}'
        exit 1
      fi
      if [ "$MODE" = starting ] && [ ! -e "$STATE" ]; then
        : > "$STATE"
        printf '%s\\n' 'server is unavailable' >&2
        exit 1
      fi
      printf '%s\\n' '{"result":[]}'
      exit 0
    fi
    if [ "$1 $2" = "api snapshot" ]; then
      printf '%s\\n' '{"result":{"snapshot":{"panes":[]}}}'
      exit 0
    fi
    if [ "$1 $2" = "workspace create" ]; then exit 0; fi
    exit 1
  `);
  const env = { ...process.env, HOME: home, PATH: `${bin}:${process.env.PATH}`, REPOSITORY: repository, CALL_LOG: log, STATE: state, MODE: mode };
  const run = () => exec("/bin/zsh", [script, repository], { env, timeout: 10_000 });
  const calls = async () => (await readFile(log, "utf8")).trim().split("\n");
  return { repository, run, calls };
}

test("protocol mismatch reports the cause without launching or stopping a server", async (t) => {
  const f = await fixture(t, "mismatch");
  await assert.rejects(f.run(), (error) => /versions are incompatible/.test(error.stderr) && /stopping it ends pane processes/.test(error.stderr));
  assert.deepEqual(await f.calls(), ["herdr workspace list"]);
});

test("ready session creates and opens a workspace without starting another tab", async (t) => {
  const f = await fixture(t, "ready");
  await f.run();
  const calls = await f.calls();
  assert.ok(calls.some((call) => call.startsWith(`herdr workspace create --cwd ${f.repository} `)));
  assert.ok(calls.includes("open -a WezTerm"));
  assert.equal(calls.some((call) => call.startsWith("wezterm start")), false);
});

test("unavailable server can still be launched", async (t) => {
  const f = await fixture(t, "starting");
  await f.run();
  const calls = await f.calls();
  assert.ok(calls.some((call) => call.startsWith("wezterm start --new-tab")));
  assert.ok(calls.some((call) => call.startsWith(`herdr workspace create --cwd ${f.repository} `)));
});
