import {
	copyToClipboard,
	type ExtensionAPI,
	type ExtensionContext,
	type SessionEntry,
} from "@earendil-works/pi-coding-agent";

const SESSION_MARKER = "git-commit-session";

const COMMIT_PROMPT = `Generate a proper commit message based on the current uncommitted project changes. Prefix the first line with the current git branch name followed by ": ". Use this commit as pattern:

\`\`\`
<branch>: Refactor module to use batch processing and improve error handling

- Replace the individual save operation with batch update method
- Add file cleanup on failure
- Track and remove failed records from collection
- Update tests to reflect batch processing changes
\`\`\`

Only if the changes can be defined in one line use this pattern:

\`\`\`
<branch>: Add queue retry logic and update handler registration
\`\`\`

**Guidelines**
- Get the current branch name with \`git branch --show-current\` and use it as the \`<branch>\` prefix.
- Describe only code-level work: architecture decisions, refactors, types, interfaces, tests, performance, error handling.
- Never include business names, person or company names, product names, domain concepts, business rules, or feature/requirement descriptions.
- Use generic technical wording (module, handler, service, client, repository, store, record, entity, config, endpoint, parser, serializer).
- Don't do a deep review, just the uncommitted changes summary, be brief on the message.
- Don't do the commit by yourself.
- Don't copy the message to the clipboard; the user will choose what to do with it.
- Reply with ONLY the commit message, with no code fences, quotes, or extra commentary.`;

const REVIEW_PROMPT = `Review the current uncommitted changes again and generate an updated commit message following the same rules. Reply with ONLY the commit message.`;

const OPTIONS = ["Apply commit", "Add and commit", "Only copy message", "Review changes again"];

let pendingCommit = false;

function lastAssistantText(entries: SessionEntry[]): string | undefined {
	for (let i = entries.length - 1; i >= 0; i--) {
		const entry = entries[i];
		if (entry.type !== "message" || entry.message.role !== "assistant") continue;
		const content = entry.message.content;
		const text =
			typeof content === "string"
				? content
				: content
						.filter((part): part is { type: "text"; text: string } => part.type === "text")
						.map((part) => part.text)
						.join("\n");
		const cleaned = text
			.trim()
			.replace(/^```[a-zA-Z]*\n?/, "")
			.replace(/\n?```$/, "")
			.trim();
		if (cleaned) return cleaned;
	}
	return undefined;
}

function hasMarker(entries: SessionEntry[]): boolean {
	return entries.some((entry) => entry.type === "custom" && entry.customType === SESSION_MARKER);
}

async function gitCommit(pi: ExtensionAPI, ctx: ExtensionContext, message: string) {
	const result = await pi.exec("git", ["commit", "-m", message], { cwd: ctx.cwd });
	if (result.code === 0) {
		ctx.ui.notify("Commit created", "info");
	} else {
		const detail = (result.stderr || result.stdout).trim();
		ctx.ui.notify(`Commit failed: ${detail}`, "error");
	}
}

async function runAction(
	pi: ExtensionAPI,
	ctx: ExtensionContext,
	message: string,
	choice: string,
): Promise<"retry" | "done"> {
	if (choice === "Apply commit") {
		const add = await pi.exec("git", ["add", "-A"], { cwd: ctx.cwd });
		if (add.code !== 0) {
			ctx.ui.notify(`git add failed: ${(add.stderr || add.stdout).trim()}`, "error");
			return "done";
		}
		await gitCommit(pi, ctx, message);
		return "done";
	}

	if (choice === "Add and commit") {
		const files = await ctx.ui.input("Files to add (space separated):", "src/file.ts");
		if (!files || !files.trim()) return "done";
		const paths = files.match(/(?:"[^"]*"|'[^']*'|\S+)/g)?.map((p) => p.replace(/^["']|["']$/g, "")) ?? [];
		if (paths.length === 0) return "done";
		const add = await pi.exec("git", ["add", "--", ...paths], { cwd: ctx.cwd });
		if (add.code !== 0) {
			ctx.ui.notify(`git add failed: ${(add.stderr || add.stdout).trim()}`, "error");
			return "done";
		}
		await gitCommit(pi, ctx, message);
		return "done";
	}

	if (choice === "Only copy message") {
		await copyToClipboard(message);
		ctx.ui.notify("Commit message copied", "info");
		return "done";
	}

	if (choice === "Review changes again") {
		const extra = await ctx.ui.input("Additional instructions (optional):");
		if (extra === undefined) {
			ctx.ui.notify("Cancelled", "info");
			return "done";
		}
		const trimmed = extra.trim();
		pi.sendUserMessage(trimmed ? `${REVIEW_PROMPT}\n\nAdditional instructions: ${trimmed}` : REVIEW_PROMPT);
		return "retry";
	}

	return "done";
}

async function showCommitDialog(pi: ExtensionAPI, ctx: ExtensionContext, message: string) {
	const choice = await ctx.ui.select(`Commit message:\n\n${message}`, OPTIONS);
	if (!choice) {
		pendingCommit = false;
		ctx.ui.notify("Cancelled", "info");
		return;
	}

	const outcome = await runAction(pi, ctx, message, choice);
	if (outcome === "retry") {
		pendingCommit = true;
	} else {
		pendingCommit = false;
	}
}

export default function (pi: ExtensionAPI) {
	pi.on("session_start", async (event, ctx) => {
		pendingCommit = event.reason === "new" && hasMarker(ctx.sessionManager.getBranch());
	});

	pi.on("agent_settled", async (_event, ctx) => {
		if (!pendingCommit) return;
		const message = lastAssistantText(ctx.sessionManager.getBranch());
		if (!message) {
			ctx.ui.notify("No commit message generated", "error");
			pendingCommit = false;
			return;
		}
		await showCommitDialog(pi, ctx, message);
	});

	pi.registerCommand("git-commit", {
		description: "Generate and apply a commit for uncommitted changes in a fresh session",
		handler: async (args, ctx) => {
			const trimmed = args.trim();
			const prompt = trimmed ? `${COMMIT_PROMPT}\n\nAdditional instructions: ${trimmed}` : COMMIT_PROMPT;
			const result = await ctx.newSession({
				parentSession: ctx.sessionManager.getSessionFile(),
				setup: (sessionManager) => {
					sessionManager.appendCustomEntry(SESSION_MARKER, {});
					sessionManager.appendSessionInfo("git-commit");
				},
				withSession: async (replacementCtx) => {
					replacementCtx.ui.notify("Reviewing uncommitted changes...", "info");
					await replacementCtx.sendUserMessage(prompt);
				},
			});
			if (result.cancelled) ctx.ui.notify("New session cancelled", "info");
		},
	});
}
