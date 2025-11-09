# Zylis

**AI-Powered Business Automation Workflow Platform**

Zylis enables users to build sophisticated business automation workflows through natural language. Unlike traditional low-code platforms, Zylis generates multi-agent AI systems with custom UIs tailored to each workflow.

## What It Does

**Input**: "Build me a social media campaign manager that researches trending topics and generates posts"

**Output**:
- Multi-agent AI system (researcher, writer, validator, orchestrator)
- Custom React UI (post gallery, calendar, analytics)
- Database entities (SocialPost, Topic)
- Complete workflow ready to execute

## Core Features (MVP)

- 🤖 **LLM-Generated Agents**: ADK-based Python agents created from natural language
- 🎨 **Custom UI Generation**: React interfaces tailored to each workflow
- 🔗 **Multi-Agent Orchestration**: A2A protocol for agent collaboration
- 💾 **Dynamic Data Modeling**: base44-style entity system
- ⚡ **Real-Time Execution**: Live progress tracking and updates

## Architecture

- **Backend**: FastAPI + MongoDB + Beanie
- **Frontend**: React + TypeScript + shadcn/ui
- **Agents**: Google ADK (Python) + A2A Protocol
- **Code Generation**: Gemini 2.0 Flash

## Project Structure

```
zylis/
├── packages/           # Shared SDKs, types, components, templates
├── platform/           # Core platform (backend + frontend)
├── runtime/            # Agent server and orchestration
├── generated/          # User workflows (gitignored)
├── references/         # External repos (gitignored)
├── docs/              # Documentation
└── scripts/           # Development scripts
```

## Development Status

🚧 **MVP in Development** - See [PLAN.md](./PLAN.md) for complete architecture and roadmap.

## Quick Start

Coming soon - MVP Phase 1 in progress.

## Documentation

- [PLAN.md](./PLAN.md) - Complete architecture and implementation plan
- [TRANSCRIPT.md](./TRANSCRIPT.md) - Design discussions and decisions

## License

TBD
