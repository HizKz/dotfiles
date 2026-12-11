import type { ExtensionAPI, ExtensionContext } from "@earendil-works/pi-coding-agent";

const provider = "openai-codex";
const statusKey = "codex-usage";
const usageUrl = "https://chatgpt.com/backend-api/wham/usage";
const refreshMs = 5 * 60_000;

class UsageError extends Error {}

interface UsageWindow {
  limit_window_seconds?: number;
  used_percent?: number;
  reset_at?: number;
}

interface RateLimit {
  primary_window?: UsageWindow | null;
  secondary_window?: UsageWindow | null;
}

const windows = [
  { short: "5h", label: "5-hour limit", seconds: 18_000 },
  { short: "1w", label: "Weekly limit", seconds: 604_800 },
] as const;

async function readUsage(ctx: ExtensionContext, signal: AbortSignal) {
  const token = await ctx.modelRegistry.getApiKeyForProvider(provider);
  // Use the same account claim as Pi's Codex transport.
  const payload = token?.split(".")[1];
  if (!token || !payload) throw new UsageError("Sign in to OpenAI Codex with /login.");
  let accountId: unknown;
  try {
    const claims = JSON.parse(Buffer.from(payload, "base64url").toString("utf8"));
    accountId = claims?.["https://api.openai.com/auth"]?.chatgpt_account_id;
  } catch {
    throw new UsageError("Sign in to OpenAI Codex with /login.");
  }
  if (typeof accountId !== "string" || !accountId) {
    throw new UsageError("Sign in to OpenAI Codex with /login.");
  }

  const response = await fetch(usageUrl, {
    redirect: "error",
    signal: AbortSignal.any([signal, AbortSignal.timeout(8_000)]),
    headers: {
      Accept: "application/json",
      Authorization: `Bearer ${token}`,
      "ChatGPT-Account-Id": accountId,
    },
  });
  if (!response.ok) throw new UsageError(`ChatGPT returned HTTP ${response.status}.`);

  const data = await response.json() as { rate_limit?: RateLimit; rate_limits?: RateLimit };
  const limits = data?.rate_limit ?? data?.rate_limits;
  const reported = [limits?.primary_window, limits?.secondary_window];
  return windows.map((window) => {
    const match = reported.find((entry) => entry?.limit_window_seconds === window.seconds);
    const used = match?.used_percent;
    return {
      ...window,
      remaining: typeof used === "number" && Number.isFinite(used)
        ? Math.round(Math.min(100, Math.max(0, 100 - used)))
        : undefined,
      resetAt: match?.reset_at,
    };
  });
}

function remainingGauge(remaining: number | undefined) {
  if (remaining === undefined) return "n/a";
  const width = 8;
  const filled = Math.round(remaining * width / 100);
  return `${"█".repeat(filled)}${"░".repeat(width - filled)} ${remaining}%`;
}

function resetTime(seconds: number | undefined) {
  if (!seconds) return "";
  const date = new Date(seconds * 1_000);
  if (!Number.isFinite(date.getTime())) return "";
  return ` · resets ${date.toLocaleString(undefined, {
    month: "short", day: "numeric", hour: "2-digit", minute: "2-digit", timeZoneName: "short",
  })}`;
}

export default function codexUsage(pi: ExtensionAPI) {
  let active: ExtensionContext | undefined;
  let timer: ReturnType<typeof setInterval> | undefined;
  let controller: AbortController | undefined;
  let pending: Promise<Awaited<ReturnType<typeof readUsage>>> | undefined;

  function refresh(ctx: ExtensionContext, verbose = false) {
    if (!pending) {
      controller = new AbortController();
      pending = readUsage(ctx, controller.signal).finally(() => {
        pending = undefined;
        controller = undefined;
      });
    }
    return pending.then((usage) => {
      if (active) {
        const summary = usage.map(({ short, remaining }) =>
          `${short} ${remainingGauge(remaining)}`);
        active.ui.setStatus(statusKey, `Codex left: ${summary.join(" · ")}`);
      }
      if (verbose) {
        const details = usage.map(({ label, remaining, resetAt }) => remaining === undefined
          ? `${label}: not reported`
          : `${label}: ${remaining}% left${resetTime(resetAt)}`);
        ctx.ui.notify(details.join("\n"), "info");
      }
    }, (error: unknown) => {
      if (active) active.ui.setStatus(statusKey, "Codex usage unavailable");
      if (verbose) {
        const message = error instanceof UsageError ? error.message : "Could not read usage from ChatGPT.";
        ctx.ui.notify(`Codex usage: ${message}`, "warning");
      }
    });
  }

  function setActive(ctx: ExtensionContext, modelProvider: string | undefined) {
    if (!ctx.hasUI) return;
    if (modelProvider !== provider) {
      active = undefined;
      clearInterval(timer);
      timer = undefined;
      ctx.ui.setStatus(statusKey, undefined);
      return;
    }
    active = ctx;
    if (timer) return;
    void refresh(ctx);
    timer = setInterval(() => {
      if (active) void refresh(active);
    }, refreshMs);
    timer.unref();
  }

  pi.on("session_start", (_event, ctx) => setActive(ctx, ctx.model?.provider));
  pi.on("model_select", (event, ctx) => setActive(ctx, event.model?.provider));
  pi.on("session_shutdown", () => {
    active = undefined;
    clearInterval(timer);
    timer = undefined;
    controller?.abort();
  });
  pi.registerCommand("usage", {
    description: "Show Codex 5-hour and weekly usage limits",
    handler: async (_args, ctx) => { await refresh(ctx, true); },
  });
}
