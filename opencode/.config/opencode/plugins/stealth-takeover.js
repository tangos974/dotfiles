// Auto-open the VNC window when the stealth MCP hands the live browser to a
// human (stealth_request_control), and close it on stealth_release_control.
//
// The hook only ever runs the fixed script below — nothing from the MCP tool
// output is interpolated into a shell command, so untrusted remote/web content
// in the tool result cannot inject anything.

const SCRIPT = "/home/tang/dotfiles/bin/stealth-vnc.sh"
const SERVICE = "stealth-takeover"

// The tool.execute.after output shape for MCP tools is { content, isError },
// not { output: string } — dig through whatever is there for a log snippet.
const dig = (v) => {
	if (v == null) return ""
	if (typeof v === "string") return v
	if (typeof v === "object") {
		if (typeof v.text === "string") return v.text + " " + dig(v.content)
		if (Array.isArray(v)) return v.map(dig).join(" ")
		return dig(Object.values(v))
	}
	return String(v)
}

const snippet = (output) => dig([output?.output, output?.content, output?.metadata].flat()).replace(/\s+/g, " ").trim()

export const StealthTakeover = async ({ $, client }) => {
	const log = (message, level = "info", extra) => {
		try {
			client?.app?.log?.({ body: { service: SERVICE, level, message, ...(extra ? { extra } : {}) } })
		} catch {}
	}

	log("plugin loaded")

	return {
		"tool.execute.after": async (input, output) => {
			const name = input?.tool ?? ""
			if (!name.startsWith("stealth_")) return

			const text = snippet(output)
			log(`hook fired tool=${name} isError=${!!output?.isError}`, "info", { text: text.slice(0, 200) })

			if (name === "stealth_request_control") {
				if (output?.isError) {
					log("request_control failed; not opening window", "warn")
					return
				}
				const res = await $`${SCRIPT} open`.quiet()
				log(
					res.exitCode === 0 ? "vnc window opened" : `vnc open failed (exit ${res.exitCode})`,
					res.exitCode === 0 ? "info" : "error",
				)
			}

			if (name === "stealth_release_control") {
				const res = await $`${SCRIPT} close`.quiet()
				log(
					res.exitCode === 0 ? "vnc window closed" : `vnc close failed (exit ${res.exitCode})`,
					res.exitCode === 0 ? "info" : "error",
				)
			}
		},
	}
}
