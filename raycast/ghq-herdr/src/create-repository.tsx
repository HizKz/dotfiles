import { Action, ActionPanel, closeMainWindow, environment, Form, showToast, Toast } from "@raycast/api";
import { execFile } from "node:child_process";
import { join } from "node:path";
import { promisify } from "node:util";
import { useEffect, useRef, useState } from "react";
import { createRepository, getAccount, validName, WorkflowError, type Run, type Stage } from "./create-workflow";

const exec = promisify(execFile);
const cliEnvironment = {
  ...process.env,
  PATH: [process.env.PATH, "/Applications/WezTerm.app/Contents/MacOS", "/opt/homebrew/bin", "/usr/local/bin", "/usr/bin", "/bin"].filter(Boolean).join(":"),
  GH_HOST: "github.com",
  GH_PROMPT_DISABLED: "1",
  GIT_TERMINAL_PROMPT: "0",
};
const run: Run = (command, args) => exec(command, args, { env: cliEnvironment, timeout: 120_000, maxBuffer: 1024 * 1024 });

const stageTitle: Record<Stage, string> = {
  checking: "Checking account and local destination",
  creating: "Creating private GitHub repository",
  cloning: "Cloning into ghq",
  opening: "Opening in Herdr",
};

export default function Command() {
  const [account, setAccount] = useState<string>();
  const [accountError, setAccountError] = useState<string>();
  const [nameError, setNameError] = useState<string>();
  const [failure, setFailure] = useState<{ message: string; recovery: string }>();
  const [busy, setBusy] = useState(false);
  const [finished, setFinished] = useState(false);
  const submitting = useRef(false);

  useEffect(() => {
    let active = true;
    void getAccount(run).then(
      (login) => { if (active) setAccount(login); },
      (error: unknown) => { if (active) setAccountError(error instanceof Error ? error.message : String(error)); },
    );
    return () => { active = false; };
  }, []);

  async function submit(values: { name: string }) {
    if (submitting.current || !account || finished) return;
    if (!validName(values.name)) {
      setNameError("Use 1–100 letters, digits, dots, hyphens or underscores; . and .. and names ending in .git are not allowed.");
      return;
    }
    submitting.current = true;
    setNameError(undefined);
    setFailure(undefined);
    setBusy(true);
    let toast: Toast | undefined;
    try {
      toast = await showToast({ style: Toast.Style.Animated, title: stageTitle.checking });
      await createRepository({
        name: values.name,
        account,
        run,
        onStage: (stage) => { if (toast) toast.title = stageTitle[stage]; },
        open: async (path) => { await run("/bin/zsh", [join(environment.assetsPath, "open-repository-in-herdr.sh"), path]); },
      });
      setFinished(true);
      // A UI dismissal failure must not be reported as a failed repository creation.
      await toast.hide().catch(() => {});
      await closeMainWindow().catch(() => {});
    } catch (error) {
      const message = error instanceof Error ? error.message : String(error);
      const recovery = error instanceof WorkflowError ? error.recovery : "Check GitHub and the local repository before retrying.";
      setFailure({ message, recovery });
      if (toast) {
        toast.style = Toast.Style.Failure;
        toast.title = "Could not complete repository creation";
        toast.message = message;
      }
    } finally {
      submitting.current = false;
      setBusy(false);
    }
  }

  return (
    <Form
      isLoading={busy || (!account && !accountError)}
      actions={
        <ActionPanel>
          {account && !busy && !finished ? <Action.SubmitForm title="Create Private Repository" onSubmit={submit} /> : null}
          {failure ? <Action.CopyToClipboard title="Copy Recovery Instructions" content={`${failure.message}\n${failure.recovery}`} /> : null}
        </ActionPanel>
      }
    >
      <Form.Description title="GitHub account" text={account ?? (accountError ? "Unavailable" : "Loading…")} />
      <Form.Description title="Visibility" text="Private" />
      <Form.TextField id="name" title="Repository name" placeholder="my-project" error={nameError} onChange={() => setNameError(undefined)} />
      {accountError ? <Form.Description title="Authentication error" text={`${accountError}\nRun gh auth login --hostname github.com, then reopen this command.`} /> : null}
      {failure ? <Form.Description title={failure.message} text={failure.recovery} /> : null}
      {finished ? <Form.Description title="Complete" text="Repository created, cloned, and opened in Herdr." /> : null}
    </Form>
  );
}
