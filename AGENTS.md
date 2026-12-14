# Project context

- Start each new task by reading section 1 ("Start here") of `BUILD_PLAN.md`.
  Read other sections and source files only as needed for the user's request.
- Treat the plan as project context and status, not authorization to execute its
  backlog. Follow the current user request and keep changes focused.
- After project work, update the relevant status/issues, verification notes, and
  brief session entry in `BUILD_PLAN.md`; keep its opening summary current.
- Distinguish historical tests, source-review findings, and checks actually run.
  Do not mark untested UI/database behavior as verified.
- Avoid scanning `node_modules`, `build`, and `.dart_tool` for general context.
  Keep credentials out of documentation and tool output.
