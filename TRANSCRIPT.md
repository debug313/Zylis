Render.com (hosting/infra): Simple deploys, autoscaling, background processes, and services without a DevOps team. Supports isolating website, platform, and user apps for safer multi-tenant architecture.

MongoDB (database): Flexible schema handles evolving LLM-generated data where structures change often. Low friction during rapid iteration.

Cursor (LLM coding environment): Improves speed of coding with AI. Repo needs to be organized for LLMs, but payoff is faster feature work once structured.

Opinionated app infrastructure + SDK (codegen frame): Templates own CRUD, auth, and DB wiring so the LLM writes minimal code. Benefits: fewer errors, smaller context, lower token usage, faster iterations.

Monorepo (frontend + backend together): Gives the AI full project context across layers, improving code edits and reasoning.

Backend: Python. Adequate performance at scale and has held up under high traffic and DDoS attempts. Strong ecosystem for LLM workflows.

Frontend: Plain JavaScript + JSX (not TypeScript). Easier for models to generate correctly, fewer type-system failure modes, faster AI edits.

Model routing pipeline (per task):

Claude 4 for initial prompts and UI flows. Strong design and first-pass code.

Gemini for complex reasoning, algorithms, and breaking bug loops.

Smaller models (e.g., Flash, o4-mini) to apply targeted patches/diffs.
Why good: better accuracy per task, cost control, lower latency, and reduced token output by editing diffs instead of rewriting files.

Isolation pattern (website ↔ platform ↔ user apps): Clear boundaries improve security, stability, and scaling of a complex ecosystem.