import { lstatSync, realpathSync } from "node:fs";
import { dirname, isAbsolute, relative, resolve, sep } from "node:path";
import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

export default function workerFiles(pi: ExtensionAPI) {
  pi.on("tool_call", (event, ctx) => {
    if (event.toolName !== "write" && event.toolName !== "edit") return;
    const inputPath = event.input.path;
    if (typeof inputPath !== "string") return { block: true, reason: "Missing file path." };
    const root = realpathSync(ctx.cwd);
    if (!lstatSync(resolve(root, ".git"), { throwIfNoEntry: false })?.isFile()) {
      return { block: true, reason: "The worker needs a linked Git worktree." };
    }
    const isWithin = (path: string) => {
      const difference = relative(root, path);
      return !isAbsolute(difference) && difference !== ".." && !difference.startsWith(".." + sep);
    };
    const canonicalInput = inputPath.replace(/^@/, "").replace(/[\u00a0\u2000-\u200a\u202f\u205f\u3000]/g, " ");
    if (canonicalInput.startsWith("~")) return { block: true, reason: "Use a worktree-relative path." };
    let path = resolve(root, canonicalInput);
    const target = path;
    if (isWithin(path) && !relative(root, path).toLowerCase().split(sep).includes(".git")) {
      while (true) {
        try {
          const info = lstatSync(path);
          const real = realpathSync(path);
          if (!info.isSymbolicLink() && (info.isDirectory() || info.nlink === 1) &&
            isWithin(real) && !relative(root, real).toLowerCase().split(sep).includes(".git")) {
            event.input.path = target;
            return;
          }
          break;
        } catch (error) {
          if ((error as NodeJS.ErrnoException).code !== "ENOENT") break;
          path = dirname(path);
        }
      }
    }
    return { block: true, reason: "Worker writes must stay inside its worktree." };
  });
}
