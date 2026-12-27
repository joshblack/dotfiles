# Copilot integration for Rex

Copy this directory to `~/.copilot/extensions/rex-status/` and enable Copilot's
experimental extensions (`copilot --experimental` or `/settings experimental on`).
The extension reports Copilot's activity and attention requests to Rex.

## Program status

In a Rex pane (`REX_BLOCK` is set), the extension uses the
[Rex Program Status Protocol (OSC 7501)](https://www.superlogical.com/rex/docs/build/program-status)
to report a single status for Copilot CLI (`app=copilot`).

| Rex report | When Copilot CLI reports it |
| --- | --- |
| `state=idle` | Copilot is waiting for a prompt, including after an idle resume or a cancellation. |
| `state=working` | Copilot receives a user message, starts a model turn or tool, or reports active work on resume. |
| `state=blocked:kind=permission` | An approval is pending, such as a tool permission, a request to exit plan mode, or a request to switch to Auto mode. |
| `state=blocked:kind=auth` | An MCP server requests OAuth credentials. |
| `state=blocked:kind=question` | Copilot needs an answer, including an MCP elicitation or a session-limit prompt. |
| `state=done` | The session emits `session.idle` after active work finishes. An individual model turn ending does not count as completion. |
| `state=error` | The main session emits `session.error`. |
| `state=clear` | The session shuts down or the extension exits. Rex removes the status record. |

Pending requests take precedence over activity. If several kinds are pending,
the extension reports permission first, then auth, then question. Requests from
subagents count, but subagent completion does not mark the main session done.

On resume, the extension checks Copilot's current activity after replay. The
`session.idle` event is transient, so replay alone can make old work look active.

## Program resume

In Rex terminals that provide `OSC7577_TOKEN`, it also reports local sessions using
the [program resume protocol](https://www.superlogical.com/rex/docs/build/program-resume).
Rex can restore the CLI with `copilot --experimental --resume=<session-id>` in the
session's working directory. Reports use the parent CLI's PID, update when the
session context changes, and clear on session shutdown or extension exit.
Older Rex versions without the token retain status reporting only.

If Copilot asks for access to `OSC7577_TOKEN`, approve it to enable resume reporting.
The token is used only to authenticate terminal reports; it is never logged.
Remote sessions are not reported because their connection context cannot be
reconstructed from a local session ID. Other command-line flags and environment
overrides are not saved; restored sessions use the current CLI configuration.

## Tests

Run the tests with `node --test .copilot/extensions/rex-status/*.test.mjs`.
