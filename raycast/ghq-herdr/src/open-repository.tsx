import { Action, ActionPanel, closeMainWindow, environment, Icon, List, showToast, Toast } from "@raycast/api";
import { execFile } from "node:child_process";
import { basename, join, sep } from "node:path";
import { promisify } from "node:util";
import { useEffect, useRef, useState } from "react";

const run = promisify(execFile);
const cliEnvironment = {
  ...process.env,
  PATH: [
    process.env.PATH,
    "/opt/homebrew/bin",
    "/usr/local/bin",
    "/usr/bin",
    "/bin",
  ]
    .filter(Boolean)
    .join(":"),
};

function errorMessage(error: unknown) {
  if (error && typeof error === "object" && "stderr" in error && typeof error.stderr === "string") {
    const lines = error.stderr.trim().split("\n");
    if (lines.at(-1)) return lines.at(-1);
  }
  return error instanceof Error ? error.message : String(error);
}

export default function Command() {
  const [repositories, setRepositories] = useState<string[]>();
  const [loadError, setLoadError] = useState<string>();
  const opening = useRef(false);

  useEffect(() => {
    const controller = new AbortController();
    void run("ghq", ["list", "--full-path"], {
      env: cliEnvironment,
      signal: controller.signal,
      timeout: 5000,
    }).then(
      ({ stdout }) => setRepositories([...new Set(stdout.split("\n").filter(Boolean))]),
      (error: NodeJS.ErrnoException) => {
        if (controller.signal.aborted) return;
        setLoadError(
          error.code === "ENOENT" ? "Install ghq with Homebrew." : errorMessage(error),
        );
      },
    );
    return () => controller.abort();
  }, []);

  async function openRepository(repository: string) {
    if (opening.current) return;
    opening.current = true;
    try {
      const toast = await showToast({
        style: Toast.Style.Animated,
        title: `Opening ${basename(repository)} in Herdr`,
      });
      try {
        await run("/bin/zsh", [join(environment.assetsPath, "open-repository-in-herdr.sh"), repository], {
          env: cliEnvironment,
        });
      } catch (error) {
        toast.style = Toast.Style.Failure;
        toast.title = "Could not open repository";
        toast.message = errorMessage(error);
        return;
      }
      await toast.hide();
      await closeMainWindow();
    } finally {
      opening.current = false;
    }
  }

  return (
    <List isLoading={!repositories && !loadError} searchBarPlaceholder="Search repository folders…">
      {loadError ? <List.EmptyView title="Could not list repositories" description={loadError} /> : null}
      {repositories?.length === 0 ? <List.EmptyView title="No ghq repositories found" /> : null}
      {repositories?.map((repository) => {
        const location = repository.split(sep).slice(-3, -1).join("/");
        return (
          <List.Item
            key={repository}
            icon={Icon.Folder}
            title={basename(repository)}
            subtitle={location}
            keywords={[location, repository]}
            actions={
              <ActionPanel>
                <Action title="Open in Herdr" onAction={() => openRepository(repository)} />
              </ActionPanel>
            }
          />
        );
      })}
    </List>
  );
}
