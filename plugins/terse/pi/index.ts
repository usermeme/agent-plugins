import { readFileSync } from "node:fs";
import type { ExtensionAPI } from "@mariozechner/pi-coding-agent";

const rules = readFileSync(new URL("../rules/AGENTS.md", import.meta.url), "utf8").trim();

export default function (pi: ExtensionAPI) {
  pi.on("before_agent_start", async (event) => {
    const base = event.systemPrompt ?? "";
    return {
      systemPrompt: base ? `${base}\n\n${rules}` : rules,
    };
  });
}
