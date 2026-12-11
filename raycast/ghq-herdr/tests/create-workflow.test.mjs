import assert from "node:assert/strict";
import { mkdtemp, mkdir, rm, stat, symlink } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { test } from "node:test";
import { createRepository, getAccount, validName } from "../src/create-workflow.ts";

async function fixture(t, overrides = {}) {
  const base = await mkdtemp(join(tmpdir(), "raycast-create-test-"));
  t.after(() => rm(base, { recursive: true, force: true }));
  const root = join(base, "first");
  const second = join(base, "second");
  const destination = join(root, "github.com", "alice", "my-project");
  const listedAlias = join(base, "alias", "github.com", "alice", "my-project");
  const listedCase = join(root, "github.com", "ALICE", "my-project");
  const calls = [];
  const stages = [];
  const run = async (command, args) => {
    calls.push([command, ...args]);
    if (command === "/bin/zsh") {
      if (overrides.missingTool) throw new Error("Missing required command: herdr");
      return { stdout: "", stderr: "" };
    }
    if (command === "gh" && args[0] === "api") {
      if (overrides.authError) throw new Error("not authenticated");
      if (args.includes("user")) return { stdout: `${overrides.account ?? "alice"}\n`, stderr: "" };
      if (overrides.remoteExists) return { stdout: "alice/my-project\n", stderr: "" };
      if (overrides.apiError) throw Object.assign(new Error("api failed"), { stderr: "HTTP 403" });
      throw Object.assign(new Error("not found"), { stderr: "gh: Not Found (HTTP 404)" });
    }
    if (command === "ghq" && args[0] === "root") return { stdout: `${root}\n${second}\n`, stderr: "" };
    if (command === "gh" && args[0] === "repo") {
      if (overrides.createError) throw Object.assign(new Error("failed"), { stderr: "name already exists" });
      if (overrides.afterCreate) await overrides.afterCreate(destination);
      return { stdout: "", stderr: "" };
    }
    if (command === "ghq" && args[0] === "get") {
      if (overrides.cloneError) throw new Error("git authentication failed");
      await mkdir(join(destination, ".git"), { recursive: true });
      if (overrides.aliasList) await symlink(root, join(base, "alias"));
      return { stdout: "", stderr: "" };
    }
    if (command === "ghq" && args[0] === "list") return { stdout: overrides.unverified ? "" : `${overrides.aliasList ? listedAlias : overrides.caseList ? listedCase : destination}\n`, stderr: "" };
    throw new Error(`Unexpected command: ${command} ${args.join(" ")}`);
  };
  const open = async (path) => {
    calls.push(["open", path]);
    if (overrides.openError) throw new Error("Herdr unavailable");
  };
  const execute = (options = {}) => createRepository({ name: "my-project", account: "alice", run, open, onStage: (stage) => stages.push(stage), ...options });
  return { base, root, second, destination, listedAlias, listedCase, calls, stages, execute, run };
}

test("validates names without passing shell syntax through", () => {
  for (const name of ["a", "my-project", "a.b_c", "x".repeat(100)]) assert.equal(validName(name), true);
  for (const name of ["", ".", "..", ".git", "foo.git", "x".repeat(101), "../escape", "space name", "$(touch x)", "-x\n"]) assert.equal(validName(name), false);
});

test("creates privately, clones via ghq and opens the verified path", async (t) => {
  const f = await fixture(t);
  assert.equal(await f.execute(), f.destination);
  assert.deepEqual(f.stages, ["checking", "creating", "cloning", "opening"]);
  assert.equal(f.calls[0][0], "/bin/zsh");
  assert.deepEqual(f.calls.slice(1), [
    ["gh", "api", "--hostname", "github.com", "user", "--jq", ".login"],
    ["gh", "api", "--hostname", "github.com", "repos/alice/my-project", "--jq", ".full_name"],
    ["ghq", "root", "--all"],
    ["gh", "repo", "create", "alice/my-project", "--private"],
    ["ghq", "get", "https://github.com/alice/my-project"],
    ["ghq", "list", "--full-path"],
    ["open", f.destination],
  ]);
});

test("resolves filesystem aliases and opens the exact path returned by ghq", async (t) => {
  const f = await fixture(t, { aliasList: true });
  assert.equal(await f.execute(), f.listedAlias);
  assert.deepEqual(f.calls.at(-1), ["open", f.listedAlias]);
});

test("matches differently cased paths on case-insensitive filesystems", async (t) => {
  const f = await fixture(t, { caseList: true });
  await mkdir(join(f.base, "casecheck"));
  try {
    await stat(join(f.base, "CASECHECK"));
  } catch (error) {
    if (error.code !== "ENOENT") throw error;
    t.skip("filesystem is case-sensitive");
    return;
  }
  assert.equal(await f.execute(), f.listedCase);
  assert.deepEqual(f.calls.at(-1), ["open", f.listedCase]);
});

test("invalid name and authentication failure never create anything", async (t) => {
  const f = await fixture(t, { authError: true });
  await assert.rejects(f.execute({ name: "../bad" }), /Invalid repository name/);
  assert.equal(f.calls.length, 0);
  await assert.rejects(f.execute(), /Preflight failed: not authenticated/);
  assert.deepEqual(f.calls.map((call) => call.slice(0, 2)), [["/bin/zsh", "-c"], ["gh", "api"]]);
});

test("rejects changed account before creation", async (t) => {
  const f = await fixture(t, { account: "bob" });
  await assert.rejects(f.execute(), /authenticated account changed/);
  assert.equal(f.calls.length, 2);
  await assert.rejects(getAccount(async () => ({ stdout: "../bad\n", stderr: "" })), /Could not determine/);
});

test("rejects existing destinations in any root including broken symlinks", async (t) => {
  const f = await fixture(t);
  const other = join(f.second, "github.com", "alice", "my-project");
  await mkdir(join(f.second, "github.com", "alice"), { recursive: true });
  await symlink(join(f.second, "missing"), other);
  await assert.rejects(f.execute(), /Local destination already exists/);
  assert.equal(f.calls.some((call) => call[1] === "repo"), false);
});

test("preflight rejects existing remote, API errors, and missing commands", async (t) => {
  for (const [overrides, expected] of [[{ remoteExists: true }, /GitHub repository already exists/], [{ apiError: true }, /HTTP 403/], [{ missingTool: true }, /Missing required command/]]) {
    const f = await fixture(t, overrides);
    await assert.rejects(f.execute(), expected);
    assert.equal(f.calls.some((call) => call[1] === "repo" || call[1] === "get"), false);
  }
});

test("reports a GitHub conflict without cloning or deleting", async (t) => {
  const f = await fixture(t, { createError: true });
  await assert.rejects(f.execute(), (error) => /name already exists/.test(error.message) && /Check https:\/\/github.com\/alice\/my-project/.test(error.recovery));
  assert.equal(f.calls.some((call) => call[1] === "get" || call[0] === "open"), false);
});

test("checks again for a destination appearing during creation", async (t) => {
  const f = await fixture(t, { afterCreate: (path) => mkdir(path, { recursive: true }) });
  await assert.rejects(f.execute(), (error) => /GitHub repository created, but cloning or verification failed/.test(error.message) && /appeared/.test(error.message) && /ghq get/.test(error.recovery));
  assert.equal(f.calls.some((call) => call[1] === "get"), false);
});

test("clone failures and unverifiable clones explain recovery and never open", async (t) => {
  for (const overrides of [{ cloneError: true }, { unverified: true }]) {
    const f = await fixture(t, overrides);
    await assert.rejects(f.execute(), (error) => /GitHub repository created, but cloning or verification failed/.test(error.message) && /ghq get https:\/\/github.com\/alice\/my-project/.test(error.recovery));
    assert.equal(f.calls.some((call) => call[0] === "open"), false);
  }
});

test("Herdr failure reports the completed clone and recovery", async (t) => {
  const f = await fixture(t, { openError: true });
  await assert.rejects(f.execute(), (error) => /created and cloned/.test(error.message) && error.recovery.includes(f.destination) && /Open Repository in Herdr/.test(error.recovery));
});
