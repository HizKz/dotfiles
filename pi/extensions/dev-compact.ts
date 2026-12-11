import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

const developmentFocus = [
  "Preserve the information needed to resume the current development task:",
  "- The user's goal, latest instructions, scope, and constraints.",
  "- Decisions already made and the reasons that affect the remaining work.",
  "- What changed, with exact paths, symbols, and relevant commands.",
  "- Verification already run and its actual results. Distinguish passed, failed, and unrun checks.",
  "- Unresolved failures, blockers, and the next concrete step.",
  "Omit stale detail and never invent work, results, or decisions.",
].join("\n");

export default function (pi: ExtensionAPI) {
  pi.registerCommand("dev-compact", {
    description: "Compact context while preserving development decisions, checks, and next steps",
    handler: async (args, ctx) => {
      const focus = args.trim();
      ctx.compact({
        customInstructions: focus
          ? `${developmentFocus}\nUser-requested emphasis: ${focus}`
          : developmentFocus,
        onComplete: () => ctx.ui.notify("Development compaction complete", "info"),
        onError: (error) => ctx.ui.notify(`Compaction failed: ${error.message}`, "error"),
      });
    },
  });
}
