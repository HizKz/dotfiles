import { createHash } from "node:crypto";
import { readFileSync } from "node:fs";
import { isAbsolute, resolve } from "node:path";
import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

const readOnly = new Set(["scout", "reviewer"]);
const inspect = new Set(["status", "list", "guide", "doctor", "children.list", "stop"]);

export default function delegation(pi: ExtensionAPI) {
  let workerRunning = false;
  let readersRunning = 0;
  pi.on("tool_result", (event) => {
    if (event.toolName === "subagent" && event.input.agent === "worker" && !event.input.action) {
      workerRunning = false;
    }
    if (event.toolName === "subagent" && Array.isArray(event.input.tasks)) readersRunning = 0;
    if (event.toolName === "subagent" && readOnly.has(String(event.input.agent)) && !event.input.action) {
      readersRunning = Math.max(0, readersRunning - 1);
    }
  });
  pi.on("agent_settled", () => {
    workerRunning = false;
    readersRunning = 0;
  });

  pi.on("tool_call", async (event, ctx) => {
    if (event.toolName !== "subagent") return;
    const { agent, action, task, worktree, tasks } = event.input;
    if (Array.isArray(tasks) && tasks.length > 0 && tasks.length <= 2 &&
      !workerRunning && !readersRunning && Object.keys(event.input).every((key) =>
        ["tasks", "async", "label"].includes(key)) &&
      tasks.every((item) => item && typeof item === "object" &&
        Object.keys(item).every((key) => ["agent", "task", "cwd"].includes(key)) &&
        readOnly.has(item.agent) && typeof item.task === "string" &&
        (item.cwd === undefined || item.cwd === ctx.cwd))) {
      event.input.async = false;
      readersRunning = tasks.length;
      return;
    }
    if (typeof action === "string" && inspect.has(action)) return;
    if (action === undefined && typeof task === "string" &&
      typeof agent === "string" && Object.keys(event.input).every((key) =>
        ["agent", "task", "worktree", "async", "label", "cwd", "output"].includes(key)) &&
      (event.input.output === undefined || event.input.output === false) &&
      (event.input.cwd === undefined || event.input.cwd === ctx.cwd)) {
      if (readOnly.has(agent) && event.input.async !== true && worktree !== true && readersRunning < 2 && !workerRunning) {
        readersRunning++;
        return;
      }
      if (agent === "worker" && worktree === true && event.input.async !== true && ctx.hasUI) {
        if (workerRunning || readersRunning) return { block: true, reason: "Wait for the active children to finish." };
        workerRunning = true;
        try {
          const status = await pi.exec("git", ["status", "--porcelain", "--untracked-files=normal"], { cwd: ctx.cwd });
          if (status.code === 0 && !status.stdout.trim() &&
            await ctx.ui.confirm("Launch worker in a separate Git worktree?", task)) return;
          workerRunning = false;
          return { block: true, reason: "Worker needs a clean Git checkout and explicit approval." };
        } catch (error) {
          workerRunning = false;
          throw error;
        }
      }
    }
    return { block: true, reason: "Use scout/reviewer for read-only work or an approved worktree worker. Launch each child individually." };
  });

  pi.registerCommand("apply-worker-patch", {
    description: "Review and confirm a worker patch before applying it",
    handler: async (args, ctx) => {
      await ctx.waitForIdle();
      try {
        const lastPlan = ctx.sessionManager.getBranch().findLast((entry) =>
          entry.type === "custom" && entry.customType === "plan-mode");
        if (lastPlan?.type === "custom" && lastPlan.data?.enabled) {
          throw new Error("Leave plan mode before applying a patch.");
        }
        const path = args.trim();
        if (!isAbsolute(path)) throw new Error("Provide the absolute path to the reviewed patch.");
        const file = resolve(path);
        const sha256 = () => createHash("sha256").update(readFileSync(file)).digest("hex");
        const expected = sha256();
        const git = async (args: string[]) => {
          const result = await pi.exec("git", args, { cwd: ctx.cwd });
          if (result.code !== 0) throw new Error(result.stderr.trim() || "Git failed");
          return result.stdout.trim();
        };
        const status = () => git(["status", "--porcelain", "--untracked-files=normal"]);
        const base = await git(["rev-parse", "HEAD"]);
        if (await status()) throw new Error("The parent checkout has local changes.");
        const summary = await git(["apply", "--stat", "--", file]);
        await git(["apply", "--check", "--", file]);
        if (!await ctx.ui.confirm("Apply reviewed worker patch?", `${file}\n${summary}`)) return;
        if (await status() || await git(["rev-parse", "HEAD"]) !== base || sha256() !== expected) {
          throw new Error("The checkout or patch changed during confirmation.");
        }
        await git(["apply", "--check", "--", file]);
        await git(["apply", "--", file]);
        ctx.ui.notify("Patch applied. Run the task checks again in this checkout.", "info");
      } catch (error) {
        ctx.ui.notify(String(error), "error");
      }
    },
  });
}
