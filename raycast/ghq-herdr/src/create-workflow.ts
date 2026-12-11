import { lstat, stat } from "node:fs/promises";
import { isAbsolute, join } from "node:path";

export type Run = (command: string, args: string[]) => Promise<{ stdout: string; stderr: string }>;
export type Stage = "checking" | "creating" | "cloning" | "opening";

export class WorkflowError extends Error {
  readonly recovery: string;

  constructor(message: string, recovery: string) {
    super(message);
    this.recovery = recovery;
  }
}

function detail(error: unknown): string {
  if (error && typeof error === "object" && "stderr" in error && typeof error.stderr === "string") {
    const stderr = error.stderr.trim();
    if (stderr) return stderr;
  }
  return error instanceof Error ? error.message : String(error);
}

export function validName(name: string): boolean {
  return name.length > 0 && name.length <= 100 && /^[A-Za-z0-9_.-]+$/.test(name) && name !== "." && name !== ".." && !name.endsWith(".git");
}

export async function getAccount(run: Run): Promise<string> {
  const { stdout } = await run("gh", ["api", "--hostname", "github.com", "user", "--jq", ".login"]);
  const account = stdout.trim();
  if (!/^[A-Za-z0-9](?:[A-Za-z0-9-]{0,38})$/.test(account)) throw new Error("Could not determine the GitHub account.");
  return account;
}

async function pathExists(path: string): Promise<boolean> {
  try {
    await lstat(path);
    return true;
  } catch (error) {
    if ((error as NodeJS.ErrnoException).code === "ENOENT") return false;
    throw error;
  }
}

export async function createRepository(options: {
  name: string;
  account: string;
  run: Run;
  open: (path: string) => Promise<void>;
  onStage?: (stage: Stage) => void;
}): Promise<string> {
  const { name, account, run, open, onStage = () => {} } = options;
  if (!validName(name)) throw new WorkflowError("Invalid repository name.", "Use 1–100 letters, digits, dots, hyphens or underscores; . and .. and names ending in .git are not allowed.");
  if (!/^[A-Za-z0-9](?:[A-Za-z0-9-]{0,38})$/.test(account)) throw new WorkflowError("Invalid GitHub account.", "Reload the command and check GitHub CLI authentication.");
  const fullName = `${account}/${name}`;
  const url = `https://github.com/${fullName}`;
  const cloneHelp = `GitHub repository: ${url}\nTo clone manually: ghq get ${url}`;
  let destination: string;
  let listedPath: string;
  let roots: string[];

  onStage("checking");
  try {
    await run("/bin/zsh", ["-c", "for tool in gh ghq git herdr wezterm jq; do command -v $tool >/dev/null || { print -ru2 -- \"Missing required command: $tool\"; exit 1; }; done"]);
    const currentAccount = await getAccount(run);
    if (currentAccount.toLowerCase() !== account.toLowerCase()) throw new Error("The authenticated account changed. Reload the command.");
    let exists = false;
    try {
      await run("gh", ["api", "--hostname", "github.com", `repos/${fullName}`, "--jq", ".full_name"]);
      exists = true;
    } catch (error) {
      // GitHub can also return 404 for inaccessible repositories; creation remains authoritative.
      if (!/\(HTTP 404\)/.test(detail(error))) throw error;
    }
    if (exists) throw new Error(`GitHub repository already exists: ${url}`);
    // Check every configured root, not only the first; ghq may use any of them.
    const { stdout } = await run("ghq", ["root", "--all"]);
    roots = stdout.split("\n").map((root) => root.trim()).filter(Boolean);
    if (!roots.length || roots.some((root) => !isAbsolute(root))) throw new Error("Could not determine absolute ghq roots.");
    destination = join(roots[0], "github.com", account, name);
    for (const root of roots) {
      const candidate = join(root, "github.com", account, name);
      if (await pathExists(candidate)) throw new Error(`Local destination already exists: ${candidate}`);
    }
  } catch (error) {
    throw new WorkflowError(`Preflight failed: ${detail(error)}`, "Nothing was created. Check gh authentication, ghq configuration, and local destinations.");
  }

  onStage("creating");
  try {
    await run("gh", ["repo", "create", fullName, "--private"]);
  } catch (error) {
    // A failed or interrupted request may still have reached GitHub.
    throw new WorkflowError(`GitHub creation failed: ${detail(error)}`, `Check ${url} before retrying. A repository with this name may already exist or the request may have succeeded despite the error.`);
  }

  onStage("cloning");
  try {
    // Do not let ghq silently accept a destination that appeared after preflight.
    for (const root of roots) {
      const candidate = join(root, "github.com", account, name);
      if (await pathExists(candidate)) throw new Error(`Local destination appeared after creation: ${candidate}`);
    }
    await run("ghq", ["get", url]);
    // ghq's exact filter is case-sensitive and returns paths with the actual
    // filesystem spelling, which can differ on case-insensitive macOS volumes.
    const expected = await stat(destination, { bigint: true });
    const { stdout } = await run("ghq", ["list", "--full-path"]);
    let found: string | undefined;
    for (const candidate of stdout.split("\n").filter(Boolean)) {
      try {
        const actual = await stat(candidate, { bigint: true });
        if (actual.dev === expected.dev && actual.ino === expected.ino) {
          found = candidate;
          break;
        }
      } catch (error) {
        // A repository may have been removed since ghq produced the list.
        if ((error as NodeJS.ErrnoException).code !== "ENOENT") throw error;
      }
    }
    if (!found) throw new Error("The clone could not be verified in the expected ghq root.");
    // The Herdr script checks exact membership in the ghq list.
    listedPath = found;
  } catch (error) {
    throw new WorkflowError(`GitHub repository created, but cloning or verification failed: ${detail(error)}`, `${cloneHelp}\nThe clone may already exist; check the local destination before retrying.`);
  }

  onStage("opening");
  try {
    await open(listedPath);
  } catch (error) {
    throw new WorkflowError(`Repository created and cloned, but Herdr could not open it: ${detail(error)}`, `Local repository: ${listedPath}\nOpen it with Raycast's Open Repository in Herdr command.\nGitHub repository: ${url}`);
  }
  return listedPath;
}
