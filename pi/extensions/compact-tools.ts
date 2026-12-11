import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";
import { Text } from "@earendil-works/pi-tui";

// Change presentation only: retain each tool's execution and expanded renderer.
export default function compactTools(pi: ExtensionAPI) {
  const labels: Record<string, string> = {
    bash: "Ran", read: "Read", edit: "Edited", write: "Wrote",
    grep: "Search", find: "Find", ls: "List",
  };
  pi.registerToolRenderer((name, next) => {
    const original = next();
    if (!(name in labels) || !original) return original;
    return {
      ...original,
      renderShell: "self",
      renderCall(args, theme) {
        const value = name === "bash" ? args.command :
          name === "grep" || name === "find" ? args.pattern : args.path;
        const detail = typeof value === "string" && value ? value : "…";
        const label = theme.fg("text", theme.bold(`• ${labels[name]} `));
        return new Text(label + theme.fg("accent", detail), 0, 0);
      },
      renderResult(result, options, theme, context) {
        // Preserve the native renderer for expanded views and errors, including diffs and warnings.
        if ((options.expanded || context.isError) && original.renderResult) {
          return original.renderResult(result, options, theme, context);
        }
        if (options.isPartial) return new Text("", 0, 0);
        const detail = result.details as { diff?: string; truncation?: { truncated?: boolean } } | undefined;
        if (name === "edit" && detail?.diff) {
          const lines = detail.diff.split("\n");
          const added = lines.filter(line => line.startsWith("+") && !line.startsWith("+++")).length;
          const removed = lines.filter(line => line.startsWith("-") && !line.startsWith("---")).length;
          return new Text(theme.fg("muted", `  └ +${added} / -${removed} (${context.keyHint("app.tools.expand", "to expand")})`), 0, 0);
        }
        const output = result.content.filter(item => item.type === "text").map(item => item.text).join("\n").trimEnd();
        if (!output) return new Text("", 0, 0);
        const lines = output.split("\n");
        const preview = name === "bash" ? lines.slice(0, 3) : [];
        let text = preview.map((line, i) => theme.fg("muted", `  ${i === 0 ? "└" : " "} ${line}`)).join("\n");
        const hidden = lines.length - preview.length;
        if (hidden || detail?.truncation?.truncated) {
          const count = hidden ? `${hidden} more lines` : "truncated output";
          text += `${text ? "\n" : ""}${theme.fg("muted", `  + ${count} (${context.keyHint("app.tools.expand", "to expand")})`)}`;
        }
        return new Text(text, 0, 0);
      },
    };
  });
}
