# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

Zylis is an AI-powered platform for building business automation workflows through natural language. Users describe a workflow (e.g., "Build me a social media campaign manager"), and the platform generates:
- Multi-agent AI systems (using Google ADK)
- Custom React UIs
- Database schemas
- Complete executable workflows

**Key Difference from base44**: base44 generates web applications; Zylis generates business automation workflows with AI agents.

## Architecture Philosophy

### Monorepo Structure
All code lives in a single repository optimized for Claude Code's context window. The codebase is divided into:
- **Platform**: Core infrastructure (backend + frontend)
- **Packages**: Shared SDKs, types, components, agent templates
- **Runtime**: Agent server and orchestration
- **Generated**: User workflows (created by LLM, gitignored)
- **References**: External repos for pattern reference (gitignored)

### SDK-First Development
Minimize custom code by leveraging existing patterns:
- **base44**: Entity system, SDK abstraction, frontend structure, JWT auth
- **Google ADK**: Agent framework, tool integration, A2A protocol
- **a2a-samples**: AgentExecutor pattern, multi-agent hosting
- **FastAPI**: Dependency injection, async/await, JWT middleware

### Platform vs Generated Content
The platform provides infrastructure; LLMs generate workflow-specific code:

**Platform Provides**:
- FastAPI backend with MongoDB/Beanie
- React frontend with JavaScript
- Zylis SDK (like base44Client)
- Agent templates
- Orchestration layer

**Generated Per Workflow** (by LLM):
- ADK agents (Python)
- A2A wrappers
- Custom React UI (JavaScript)
- Entity schemas (JSON Schema)
- Tool integrations

## Critical Architectural Decisions

These foundational patterns MUST be followed:

### 1. Multi-Tenancy & Data Isolation
Every API endpoint MUST filter by `user_id` from JWT. Pattern:
```python
@router.get("/workflows")
async def list_workflows(current_user: User = Depends(get_current_user)):
    return await Workflow.find(
        Workflow.created_by_id == current_user.id
    ).to_list()
```
- Workflows belong to users
- Entities belong to workflows (which belong to users)
- Middleware enforces tenancy at every layer

### 2. Agent-Database Interaction (Read-Only + Artifacts)
Agents CANNOT write directly to the database. Pattern:
- Agents query DB with read-only SDK: `await self.sdk.entities.Lead.filter(...)`
- Agents return data as artifacts with metadata: `{'entity_type': 'Lead', 'action': 'bulk_create'}`
- Platform orchestrator writes to DB after validation

This is a security-first design that can be extended post-MVP.

### 3. Agent Runtime (Shared Process for MVP)
All agents run in a single Python process on different ports (9000-9099):
- No Docker for MVP (simplicity)
- ADK's BuiltInCodeExecutor provides sandboxing
- A2A protocol abstracts deployment (easy to upgrade to containers later)

### 4. Authentication (Custom JWT)
FastAPI built-in JWT using python-jose and passlib:
- Access tokens (15min) in localStorage
- Bcrypt password hashing
- No third-party auth services for MVP

## Code Generation Patterns

### Agent Generation Flow
1. LLM analyzes user prompt
2. LLM generates workflow plan (agents, entities, integrations)
3. For each agent, LLM codes agent from a template from `packages/agent-templates/`
4. Validator checks Python AST + imports
5. Files written to `generated/workflows/{id}/agents/{name}/`
6. Agent deployed via A2A (to_a2a wrapper)

### Agent Template Structure (Non-Negotiable)
```
{agent-name}/
├── agent.py          # ADK agent definition
├── prompt.py         # Instructions
├── tools.py          # Custom tools (optional)
└── agent_executor.py # A2A wrapper
```

### Agent Template Pattern
Every generated agent must:
- Import ZylisSDK for read-only database access
- Return artifacts with metadata for database writes
- Follow ADK patterns (LlmAgent, SequentialAgent, LoopAgent, etc.)
- Include A2A wrapper using AgentExecutor pattern

Example:
```python
from zylis_sdk import ZylisSDK

class ContentWriterAgent:
    def __init__(self, workflow_id: str):
        self.sdk = ZylisSDK(workflow_id, read_only=True)

    async def stream(self, query, context_id):
        # Query existing data
        topics = await self.sdk.entities.Topic.list(limit=5)

        # Do work
        results = generate_posts(topics)

        # Return as artifact (NOT writing to DB)
        yield {
            'is_task_complete': True,
            'content': json.dumps(results),
            'metadata': {
                'entity_type': 'SocialPost',
                'action': 'bulk_create'
            }
        }
```

### UI Generation Pattern
Generated UIs must:
- Use shadcn/ui components exclusively
- Use React Query for server state
- Use Zylis SDK for all API calls (NEVER fetch directly)
- Auto-generate entity queries based on workflow schema

Template pattern:
```javascript
import { zylis } from '@/lib/zylisClient';
import { useQuery, useMutation } from '@tanstack/react-query';

export default function WorkflowUI() {
  const { data: entities, refetch } = useQuery({
    queryKey: ['EntityName'],
    queryFn: () => zylis.entities.EntityName.list('-created_date', 50)
  });

  const executeMutation = useMutation({
    mutationFn: (input) => zylis.workflows.execute(workflowId, input),
    onSuccess: () => refetch()
  });

  return (/* shadcn/ui components */);
}
```

## Data Flow Architecture

Complete flow (user action → database → UI):
1. User executes workflow from UI
2. Frontend calls `zylis.workflows.execute(id, input)`
3. Backend `WorkflowOrchestrator` connects to entry agent via A2A
4. Agent processes request, returns artifacts
5. Platform sees `metadata.entity_type`, writes to `DynamicEntity[type]`
6. Platform saves execution record
7. Frontend `onSuccess()` triggers `refetch()`
8. UI queries `zylis.entities.EntityName.list()`
9. New data appears in UI

## File Organization

### Monorepo Layout (Planned)
```
zylis/
├── packages/
│   ├── shared-types/     # JS/Python shared types
│   ├── sdk/
│   │   ├── frontend/     # JavaScript SDK
│   │   └── python/       # Python SDK
│   ├── ui-components/    # Shared React components
│   └── agent-templates/  # ADK templates
├── platform/
│   ├── backend/          # FastAPI + MongoDB
│   └── frontend/         # React + JavaScript
├── runtime/
│   ├── agent_server/     # Multi-agent A2A server
│   └── orchestrator/     # Workflow execution
├── generated/            # User workflows (gitignored)
├── references/           # External repos (gitignored)
└── docs/
```

### Generated Workflow Structure
```
generated/workflows/{workflow-id}/
├── agents/
│   ├── orchestrator/     # Entry point
│   └── {agent-name}/
├── ui/
│   └── WorkflowUI.jsx    # Custom interface
├── config/
│   ├── workflow.json
│   └── agents.json
└── .env
```

## Technology Stack

### Backend
- Python 3.10+
- FastAPI (async API framework)
- MongoDB 5.0+ (database)
- Beanie (Pydantic + async ODM)
- python-jose (JWT)
- passlib (password hashing)

### Frontend
- JavaScript + React 18
- Vite (build tool)
- shadcn/ui (component library)
- React Query (server state)
- React Router v6
- react-hook-form + zod (forms)

### Agents
- Google ADK (adk-python)
- A2A Protocol
- Gemini 2.0 Flash (code generation)
- uvicorn (agent servers)

## Opinionated MVP Decisions

These choices are **non-negotiable for MVP** but have clear upgrade paths:

1. **No Docker**: Shared Python process (can add containers post-MVP)
2. **Read-Only Agents**: Security first (can enable write methods post-MVP)
3. **Custom JWT**: No third-party auth (can add OAuth post-MVP)
4. **Single LLM**: Gemini Flash only (can add routing post-MVP)
5. **Template-Based**: Use adk-samples patterns (ensures consistency)
6. **MongoDB Only**: No multi-database (keeps schema simple)
7. **shadcn/ui Only**: Single library (LLM knows patterns well)

## References Directory

The `references/` directory contains cloned external repos for pattern reference:
- `adk-python/` - ADK framework source
- `adk-samples/` - 30+ production agent examples
- `A2A/` - Protocol specification
- `a2a-samples/` - Agent wrapping patterns
- `base44/` - Platform patterns and SDK design

These are gitignored but should be cloned locally for development.

## Key Patterns to Follow

### SDK Pattern (base44)
Frontend ALWAYS uses SDK, NEVER direct fetch:
```javascript
// ✅ Correct
zylis.entities.EntityName.list()

// ❌ Wrong
fetch('/api/entities/EntityName')
```

### Agent Communication (A2A Protocol)
Agents NEVER call each other directly:
- Use RemoteA2aAgent in ADK
- Maintain context_id for continuity
- All communication via A2A endpoints

### Entity Operations (base44 Pattern)
Dynamic CRUD via SDK proxy:
```javascript
zylis.entities.{EntityName}.list(sort?, limit?, skip?, fields?)
zylis.entities.{EntityName}.filter(query, sort?, limit?, skip?, fields?)
zylis.entities.{EntityName}.get(id)
zylis.entities.{EntityName}.create(data)
zylis.entities.{EntityName}.update(id, data)
zylis.entities.{EntityName}.delete(id)
```

## Development Phases

**Current Status**: Repository initialized, documentation complete

**Phase 1** (Week 1-2): Platform infrastructure
- FastAPI + MongoDB setup
- Beanie models (User, Workflow, Agent, Execution)
- JWT authentication
- React frontend scaffold
- Zylis SDK implementation

**Phase 2** (Week 3-4): Agent generation
- LLM integration
- Agent template system
- Code validator
- File writer

**Phase 3** (Week 5): A2A integration
- Agent deployer
- Multi-agent server
- AgentCard generation

**Phase 4** (Week 6): Workflow execution
- Orchestrator
- Real-time updates (WebSocket)
- Artifact storage

**Phase 5** (Week 7-8): UI generation
- React code generator
- Component templates
- Dynamic UI loading

**Phase 6** (Week 9): Entity system
- Dynamic entity CRUD
- Schema validation
- Collection management

**Phase 7** (Week 10): MVP polish

## Important Files

- **PLAN.md**: Complete architecture (1,900+ lines) - read this first
- **TRANSCRIPT.md**: Design decisions and discussions
- **README.md**: Project overview
- **.gitignore**: Configured for generated/ and references/

## Success Criteria

MVP succeeds when:
1. User describes workflow in plain English
2. Platform generates working agents + UI in <2 minutes
3. User executes workflow and sees results
4. Generated code follows consistent patterns
5. Foundation supports post-MVP features without refactoring
