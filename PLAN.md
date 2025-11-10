# ZYLIS PLATFORM - MVP IMPLEMENTATION PLAN

## EXECUTIVE SUMMARY

**Zylis** is an AI-powered platform for building business automation workflows through natural language. Unlike base44 (which builds web apps), Zylis focuses on creating intelligent automation agents that can execute complex business processes.

**User Experience**: "Build me a social media campaign manager" → Platform generates multi-agent workflow + custom UI

---

## MVP SIMPLIFICATIONS & OPINIONATED CHOICES

This MVP is designed for **speed and simplicity** while maintaining a **solid, extensible foundation**. We make strong opinions to reduce complexity:

### ✅ **What We're Building (MVP Scope)**
1. **User prompt** → **Generated ADK agents** → **Custom React UI**
2. Multi-agent workflows via A2A protocol
3. Dynamic entity system (base44 pattern)
4. Workflow execution tracking
5. Real-time UI updates

### ⚠️ **Opinionated Decisions (Non-Negotiable for MVP)**
1. **No Docker**: All agents run in shared Python process (upgrade path exists)
2. **Read-Only Agents**: Agents query DB, platform writes (security first, easy to change)
3. **Custom JWT Auth**: Simple FastAPI auth (no third-party services)
4. **Multi-LLM Support**: Gemini/Claude/GPT via ADK's native providers (user selects per workflow)
5. **Template-Based**: Use proven adk-samples patterns (consistency over creativity)
6. **MongoDB Only**: No multi-database support (keeps schema simple)
7. **shadcn/ui Only**: Single component library (LLM knows patterns)
8. **SSE Streaming**: Real-time event streaming for agent transparency (A2A protocol)

### 📦 **Patterns Borrowed (Stand on Shoulders)**
- **base44**: Entity system, SDK pattern, frontend structure, auth
- **ADK**: Agent types, tool integration, A2A wrapping
- **a2a-samples**: AgentExecutor pattern, multi-agent hosting
- **FastAPI**: JWT auth, dependency injection, async/await

### 🚀 **Post-MVP Extensions (Easy to Add)**
- Agent write permissions (just enable SDK methods)
- Docker containers (A2A abstracts deployment)
- OAuth providers (add to existing JWT system)
- Multi-LLM routing (LLM client already abstracted)
- Advanced integrations (registry is extensible)
- Team collaboration (add to User model)

### 🎯 **Success Criteria**
MVP succeeds if:
1. User describes workflow in plain English
2. Platform generates working agents + UI in <2 minutes
3. User can execute workflow and see results
4. Generated code follows consistent patterns (easy for LLM to maintain)
5. Foundation supports post-MVP features without major refactoring

---

## CORE ARCHITECTURE PHILOSOPHY

### 1. **Monorepo Structure** (Claude Code Optimized)
- All code in single repository for maximum context
- Shared types, utilities, and SDKs across frontend/backend
- Clear separation of concerns but unified codebase

### 2. **SDK-First Development** (Minimize Custom Code)
- Heavy reliance on existing SDKs: ADK, A2A, base44 patterns
- Opinionated templates and schemas
- Code generation over manual implementation

### 3. **Platform vs Generated Content**
```
Platform Provides:           Generated Per Workflow:
- Infrastructure            - ADK agents (Python)
- Agent Builder LLM         - Agent configurations
- Integration registry      - Custom UI (React)
- Orchestration layer       - Tool integrations
- Base UI components        - Workflow definitions
```

---

## MONOREPO STRUCTURE

```
zylis/
├── packages/                       # Shared packages
│   ├── shared-types/              # JavaScript/Python shared types
│   │   ├── entities.js            # Entity schemas
│   │   ├── workflows.js           # Workflow types
│   │   └── agents.js              # Agent metadata types
│   │
│   ├── sdk/                       # Zylis SDK (like base44Client)
│   │   ├── frontend/              # React SDK
│   │   │   ├── index.js           # Main export
│   │   │   ├── api/               # API client
│   │   │   ├── hooks/             # React Query hooks
│   │   │   └── types/             # Type definitions
│   │   │
│   │   └── python/                # Python SDK
│   │       ├── __init__.py
│   │       ├── client.py          # API client
│   │       ├── entities.py        # Entity operations
│   │       └── workflows.py       # Workflow operations
│   │
│   ├── ui-components/             # Shared React components
│   │   ├── workflow/              # Workflow-specific components
│   │   ├── agent/                 # Agent UI components
│   │   └── shadcn-ui/             # shadcn/ui presets
│   │
│   └── agent-templates/           # ADK agent templates
│       ├── base-agent/            # Base template
│       ├── sequential/            # Sequential workflow template
│       ├── coordinator/           # Coordinator pattern template
│       └── loop-validator/        # Loop + validation template
│
├── platform/                       # Core platform (like base44)
│   ├── backend/                   # FastAPI application
│   │   ├── main.py               # App entry point
│   │   ├── core/                 # Core functionality
│   │   │   ├── config.py         # Configuration
│   │   │   ├── security.py       # Auth/security
│   │   │   └── database.py       # MongoDB connection
│   │   │
│   │   ├── models/               # Beanie ODM models
│   │   │   ├── user.py           # User model
│   │   │   ├── workflow.py       # Workflow metadata
│   │   │   ├── agent.py          # Agent metadata
│   │   │   ├── entity.py         # Dynamic entities
│   │   │   └── execution.py      # Workflow executions
│   │   │
│   │   ├── api/                  # API routes
│   │   │   ├── auth.py           # Authentication endpoints
│   │   │   ├── workflows.py      # Workflow CRUD
│   │   │   ├── agents.py         # Agent management
│   │   │   ├── entities.py       # Entity CRUD (dynamic)
│   │   │   ├── executions.py     # Execution tracking
│   │   │   └── integrations.py   # MCP/API integrations
│   │   │
│   │   ├── services/             # Business logic
│   │   │   ├── agent_builder/    # LLM agent generation
│   │   │   │   ├── generator.py  # Main generator
│   │   │   │   ├── templates.py  # Template manager
│   │   │   │   ├── validator.py  # Code validation
│   │   │   │   └── deployer.py   # Agent deployment
│   │   │   │
│   │   │   ├── ui_builder/       # React UI generation
│   │   │   │   ├── generator.py  # UI code generator
│   │   │   │   ├── components.py # Component templates
│   │   │   │   └── validator.py  # React validation
│   │   │   │
│   │   │   ├── workflow_engine/  # Orchestration
│   │   │   │   ├── orchestrator.py # Main orchestrator
│   │   │   │   ├── executor.py   # Workflow execution
│   │   │   │   └── state.py      # State management
│   │   │   │
│   │   │   └── integration_registry/ # Available tools
│   │   │       ├── mcp_tools.py  # MCP tool catalog
│   │   │       ├── api_tools.py  # API integrations
│   │   │       └── registry.py   # Tool registry
│   │   │
│   │   └── utils/                # Utilities
│   │       ├── llm.py            # LLM client wrapper
│   │       ├── file_manager.py   # File operations
│   │       └── code_executor.py  # Safe code execution
│   │
│   └── frontend/                  # React application
│       ├── src/
│       │   ├── main.jsx          # Entry point
│       │   ├── App.jsx           # Root component
│       │   │
│       │   ├── pages/            # Platform pages
│       │   │   ├── Dashboard.jsx # User dashboard
│       │   │   ├── WorkflowBuilder.jsx # Create workflow
│       │   │   ├── WorkflowList.jsx # Workflow management
│       │   │   └── WorkflowDetail.jsx # Workflow details
│       │   │
│       │   ├── components/       # Platform components
│       │   │   ├── layout/       # Layout components
│       │   │   ├── workflow/     # Workflow UI
│       │   │   └── agent/        # Agent UI
│       │   │
│       │   ├── hooks/            # Custom React hooks
│       │   │   ├── useZylis.js   # Zylis SDK hook
│       │   │   ├── useWorkflow.js # Workflow operations
│       │   │   └── useAgent.js   # Agent operations
│       │   │
│       │   └── lib/              # Utilities
│       │       ├── zylisClient.js # API client (like base44Client)
│       │       └── utils.js      # Helper functions
│       │
│       ├── package.json
│       └── vite.config.js
│
├── generated/                      # Generated content (gitignored)
│   └── workflows/                 # User workflows
│       ├── {workflow-id}/         # Per-workflow directory
│       │   ├── agents/           # ADK agents
│       │   │   ├── orchestrator/ # Main orchestrator agent
│       │   │   │   ├── agent.py
│       │   │   │   ├── prompt.py
│       │   │   │   ├── tools.py
│       │   │   │   └── agent_executor.py # A2A wrapper
│       │   │   │
│       │   │   └── {agent-name}/ # Sub-agents
│       │   │       ├── agent.py
│       │   │       ├── prompt.py
│       │   │       ├── tools/
│       │   │       └── agent_executor.py
│       │   │
│       │   ├── ui/               # Custom React UI
│       │   │   ├── WorkflowUI.jsx # Main UI component
│       │   │   ├── components/   # Custom components
│       │   │   └── state.js      # Workflow state
│       │   │
│       │   ├── config/           # Workflow configuration
│       │   │   ├── workflow.json # Workflow metadata
│       │   │   ├── agents.json   # Agent registry
│       │   │   └── integrations.json # Tool configuration
│       │   │
│       │   └── .env              # Environment variables
│       │
│       └── {another-workflow-id}/
│
├── runtime/                        # Agent runtime
│   ├── agent_server/              # A2A agent hosting
│   │   ├── server.py             # Multi-agent server
│   │   ├── registry.py           # Agent registry
│   │   └── router.py             # Dynamic routing
│   │
│   └── orchestrator/              # Host agent
│       ├── host_agent.py         # Main orchestrator
│       └── connections.py        # RemoteA2aAgent connections
│
├── docs/                          # Documentation
│   ├── architecture/              # Architecture docs
│   ├── api/                       # API documentation
│   └── templates/                 # Template documentation
│
├── references/                     # External references (already exists)
│   ├── adk-python/
│   ├── adk-samples/
│   ├── A2A/
│   ├── a2a-samples/
│   └── base44/
│
├── scripts/                       # Development scripts
│   ├── setup.sh                  # Initial setup
│   ├── dev.sh                    # Run dev environment
│   └── generate-types.py         # Generate shared types
│
├── .env.example                   # Environment template
├── docker-compose.yml             # Local development
├── pyproject.toml                 # Python dependencies
├── package.json                   # Node workspace config
└── README.md                      # Main documentation
```

---

## HIGH-LEVEL COMPONENT ARCHITECTURE

### 1. **PLATFORM BACKEND** (FastAPI + MongoDB)

#### A. Core Models (Beanie ODM)

**User Model**:
```python
class User(Document):
    email: str
    full_name: str
    hashed_password: str
    role: Literal["admin", "user"]
    is_verified: bool
    created_date: datetime
    # base44 pattern
```

**Workflow Model**:
```python
class Workflow(Document):
    name: str
    description: str
    status: Literal["draft", "active", "inactive", "error"]

    # Generated content references
    agents: List[str]  # Agent IDs
    ui_component_path: str
    entry_agent_id: str  # Orchestrator

    # Configuration
    integrations: List[Dict]  # MCP tools, APIs
    entities: List[str]  # Custom entity schemas

    # Metadata
    created_by_id: str
    created_date: datetime
    last_execution: Optional[datetime]
```

**Agent Model**:
```python
class Agent(Document):
    workflow_id: str
    name: str
    type: Literal["llm", "sequential", "loop", "parallel"]

    # Agent code references
    code_path: str  # Path to agent.py
    a2a_endpoint: str  # http://localhost:PORT
    agent_card_url: str

    # Configuration
    sub_agents: List[str]  # Child agent IDs
    tools: List[Dict]  # Tool configurations
    model: str  # LLM model

    # Status
    status: Literal["generating", "ready", "error"]
    port: int  # Assigned port for A2A server
```

**Execution Model**:
```python
class Execution(Document):
    workflow_id: str
    trigger: Literal["manual", "scheduled", "webhook"]

    # Execution state
    status: Literal["running", "completed", "failed"]
    context_id: str  # A2A context ID
    task_ids: List[str]  # A2A task IDs

    # Results
    outputs: Dict  # Final outputs
    artifacts: List[Dict]  # Generated artifacts

    # Timing
    started_at: datetime
    completed_at: Optional[datetime]
```

**Entity Model** (Dynamic Schemas):
```python
class EntitySchema(Document):
    workflow_id: str
    name: str
    schema: Dict  # JSON Schema

    # Like base44's entity system
    # Generates CRUD endpoints dynamically
```

**DynamicEntity** (Runtime):
```python
# Generated at runtime based on EntitySchema
# Stored in workflow-specific collection
# Full CRUD operations via SDK
```

#### B. Agent Builder Service

**Generator Pseudocode**:
```python
class AgentGenerator:
    def __init__(self, llm_client, template_manager):
        self.llm = llm_client  # Gemini/Claude
        self.templates = template_manager

    async def generate_workflow(self, user_prompt: str, user_id: str):
        """
        Main entry point: User prompt → Complete workflow
        """
        # 1. Analyze prompt with LLM
        workflow_plan = await self.llm.generate_workflow_plan(
            prompt=user_prompt,
            available_integrations=get_integration_catalog(),
            reference_docs=load_adk_docs()
        )

        # 2. Create workflow record
        workflow = Workflow(
            name=workflow_plan["name"],
            description=workflow_plan["description"],
            status="draft",
            created_by_id=user_id
        )
        await workflow.save()

        # 3. Generate agents sequentially
        for agent_config in workflow_plan["agents"]:
            agent = await self.generate_agent(
                workflow_id=workflow.id,
                agent_config=agent_config,
                workflow_plan=workflow_plan
            )
            workflow.agents.append(str(agent.id))

        # 4. Generate UI
        ui_path = await self.ui_builder.generate_ui(
            workflow=workflow,
            workflow_plan=workflow_plan
        )
        workflow.ui_component_path = ui_path

        # 5. Deploy agents
        for agent_id in workflow.agents:
            await self.deployer.deploy_agent(agent_id)

        workflow.status = "active"
        await workflow.save()

        return workflow

    async def generate_agent(self, workflow_id, agent_config, workflow_plan):
        """
        Generate single ADK agent with A2A wrapper
        """
        # 1. Select template
        template = self.templates.get_template(agent_config["type"])

        # 2. Generate agent code via LLM
        agent_code = await self.llm.generate_agent_code(
            agent_config=agent_config,
            template=template,
            reference_examples=load_adk_sample(agent_config["type"]),
            workflow_context=workflow_plan
        )

        # 3. Validate generated code
        validation = await self.validator.validate_agent(agent_code)
        if not validation.success:
            # Retry with error feedback
            agent_code = await self.llm.fix_agent_code(
                original_code=agent_code,
                errors=validation.errors,
                max_retries=3
            )

        # 4. Write files to disk
        agent_path = f"generated/workflows/{workflow_id}/agents/{agent_config['name']}"
        await write_agent_files(agent_path, agent_code)

        # 5. Create agent record
        agent = Agent(
            workflow_id=workflow_id,
            name=agent_config["name"],
            type=agent_config["type"],
            code_path=agent_path,
            port=assign_free_port(),
            status="ready"
        )
        await agent.save()

        return agent
```

**Template Manager**:
```python
class TemplateManager:
    """
    Manages agent templates from adk-samples
    """
    def __init__(self):
        self.templates = {
            "llm": load_template("packages/agent-templates/base-agent"),
            "sequential": load_template("packages/agent-templates/sequential"),
            "coordinator": load_template("packages/agent-templates/coordinator"),
            "loop": load_template("packages/agent-templates/loop-validator")
        }

    def get_template(self, agent_type: str):
        """
        Returns template with placeholders:
        - {{AGENT_NAME}}
        - {{INSTRUCTION}}
        - {{TOOLS}}
        - {{SUB_AGENTS}}
        - {{MODEL}}
        """
        return self.templates[agent_type]
```

**LLM Prompt Pattern** (System Prompt):
```
You are an expert ADK agent developer. Generate production-ready ADK agents.

REFERENCE DOCUMENTATION:
{adk_docs}

AVAILABLE INTEGRATIONS:
{integration_catalog}

EXAMPLE AGENT (from adk-samples):
{reference_example}

TEMPLATE TO FILL:
{template}

USER REQUEST:
{user_prompt}

WORKFLOW CONTEXT:
{workflow_plan}

Generate the following files:
1. agent.py - Main agent using ADK patterns
2. prompt.py - Agent instructions
3. tools.py - Custom tool implementations (if needed)
4. agent_executor.py - A2A wrapper (use AgentExecutor pattern)

Follow these rules:
- Use ADK LlmAgent/SequentialAgent/LoopAgent as appropriate
- Import from google.adk.agents
- Use FunctionTool for Python functions
- Use AgentTool for sub-agent delegation
- Follow adk-samples structure exactly
- Include proper error handling
- Add type hints and docstrings

Output as JSON:
{
  "agent.py": "...",
  "prompt.py": "...",
  "tools.py": "...",
  "agent_executor.py": "..."
}
```

#### C. UI Builder Service

**Generator Pseudocode**:
```python
class UIGenerator:
    async def generate_ui(self, workflow: Workflow, workflow_plan: Dict):
        """
        Generate custom React UI for workflow
        """
        # 1. Analyze workflow requirements
        ui_requirements = await self.llm.analyze_ui_requirements(
            workflow_plan=workflow_plan,
            entities=workflow.entities
        )

        # 2. Generate React component
        ui_code = await self.llm.generate_react_component(
            requirements=ui_requirements,
            component_library=load_shadcn_components(),
            reference_examples=load_base44_patterns(),
            sdk_api=load_zylis_sdk_docs()
        )

        # 3. Validate React code
        validation = await self.validator.validate_react(ui_code)
        if not validation.success:
            ui_code = await self.llm.fix_react_code(ui_code, validation.errors)

        # 4. Write component file
        ui_path = f"generated/workflows/{workflow.id}/ui/WorkflowUI.jsx"
        await write_file(ui_path, ui_code)

        return ui_path
```

**UI Template Pattern** (base44 style):
```typescript
// WorkflowUI.jsx template
import React from "react";
import { zylis } from "@/lib/zylisClient";
import { useQuery, useMutation } from "@tanstack/react-query";
import { Button } from "@/components/ui/button";

export default function {{WORKFLOW_NAME}}UI() {
  // Entity queries
  {{ENTITY_QUERIES}}

  // Execution mutation
  const executeMutation = useMutation({
    mutationFn: (input) => zylis.workflows.{{WORKFLOW_ID}}.execute(input),
    onSuccess: (result) => {
      // Handle completion
    }
  });

  return (
    <div className="p-6">
      {{UI_COMPONENTS}}
    </div>
  );
}
```

#### D. Workflow Engine

**Orchestrator Pseudocode**:
```python
class WorkflowOrchestrator:
    """
    Manages workflow execution via A2A protocol
    """
    async def execute_workflow(self, workflow_id: str, user_input: Dict):
        """
        Execute workflow by calling entry agent
        """
        workflow = await Workflow.get(workflow_id)
        entry_agent = await Agent.get(workflow.entry_agent_id)

        # Create execution record
        execution = Execution(
            workflow_id=workflow_id,
            status="running",
            started_at=datetime.utcnow()
        )
        await execution.save()

        # Connect to entry agent via A2A
        agent_client = await A2AClient.from_url(entry_agent.a2a_endpoint)

        # Send message
        message = Message(
            role="user",
            parts=[Part(root=TextPart(text=json.dumps(user_input)))]
        )

        # Stream response
        async for event in agent_client.send_message_streaming(message):
            if isinstance(event, Task):
                execution.context_id = event.context_id
                execution.task_ids.append(event.id)

                if event.status.state == TaskState.completed:
                    execution.status = "completed"
                    execution.outputs = extract_outputs(event.artifacts)
                    execution.completed_at = datetime.utcnow()

                elif event.status.state == TaskState.failed:
                    execution.status = "failed"
                    execution.completed_at = datetime.utcnow()

                await execution.save()

                # Emit real-time updates via WebSocket
                await self.broadcast_update(execution)

        return execution
```

#### E. Integration Registry

**Registry Pattern**:
```python
class IntegrationRegistry:
    """
    Catalog of available MCP tools and API integrations
    """
    def __init__(self):
        self.mcp_tools = self.load_mcp_catalog()
        self.api_tools = self.load_api_catalog()

    def load_mcp_catalog(self):
        return {
            "database": {
                "name": "Database Query Tool",
                "description": "Query PostgreSQL/MySQL databases",
                "config_schema": {...},
                "adk_integration": "MCPToolset(server_params=...)"
            },
            "web_research": {
                "name": "Web Research Tool",
                "description": "Search and scrape web content",
                "config_schema": {...},
                "adk_integration": "MCPToolset(server_params=...)"
            },
            # ... more MCP tools
        }

    def load_api_catalog(self):
        return {
            "twilio": {
                "name": "Twilio Voice/SMS",
                "description": "Make calls and send SMS",
                "auth_type": "api_key",
                "endpoints": {
                    "make_call": {...},
                    "send_sms": {...}
                },
                "adk_integration": "FunctionTool(twilio_call)"
            },
            "sendgrid": {
                "name": "SendGrid Email",
                "description": "Send emails via SendGrid",
                "auth_type": "api_key",
                "adk_integration": "FunctionTool(send_email)"
            },
            # ... more API integrations
        }

    def get_integration_for_llm(self):
        """
        Format catalog for LLM consumption
        """
        return {
            "mcp_tools": [
                {
                    "id": key,
                    "name": tool["name"],
                    "description": tool["description"],
                    "how_to_use": tool["adk_integration"]
                }
                for key, tool in self.mcp_tools.items()
            ],
            "api_integrations": [...]
        }
```

---

### 2. **PLATFORM FRONTEND** (React + JavaScript)

#### Zylis SDK (like base44Client)

```typescript
// packages/sdk/frontend/index.js
class ZylisClient {
  private baseUrl: string;
  private token: string | null;

  // Workflow operations
  workflows = {
    list: () => this.get('/workflows'),
    get: (id: string) => this.get(`/workflows/${id}`),
    create: (prompt: string) => this.post('/workflows/generate', { prompt }),
    delete: (id: string) => this.delete(`/workflows/${id}`),

    // Execute workflow
    execute: (id: string, input: any) =>
      this.post(`/workflows/${id}/execute`, input),

    // Get executions
    executions: (id: string) => this.get(`/workflows/${id}/executions`),
  };

  // Agent operations
  agents = {
    list: (workflowId: string) => this.get(`/workflows/${workflowId}/agents`),
    get: (id: string) => this.get(`/agents/${id}`),
    logs: (id: string) => this.get(`/agents/${id}/logs`),
  };

  // Dynamic entity operations (like base44)
  entities = new Proxy({}, {
    get: (target, entityName: string) => ({
      list: (sort?, limit?, skip?, fields?) =>
        this.get(`/entities/${entityName}`, { sort, limit, skip, fields }),
      filter: (query, sort?, limit?, skip?, fields?) =>
        this.post(`/entities/${entityName}/filter`, { query, sort, limit, skip, fields }),
      get: (id: string) => this.get(`/entities/${entityName}/${id}`),
      create: (data: any) => this.post(`/entities/${entityName}`, data),
      update: (id: string, data: any) =>
        this.put(`/entities/${entityName}/${id}`, data),
      delete: (id: string) => this.delete(`/entities/${entityName}/${id}`),
    })
  });

  // Auth (base44 pattern)
  auth = {
    me: () => this.get('/auth/me'),
    isAuthenticated: () => !!this.token,
    login: (email: string, password: string) =>
      this.post('/auth/login', { email, password }),
    logout: () => { this.token = null; localStorage.removeItem('zylis_token'); },
  };
}

export const zylis = new ZylisClient();
```

#### Dashboard Page

```typescript
// platform/frontend/src/pages/Dashboard.jsx
export default function Dashboard() {
  const { data: workflows, isLoading } = useQuery({
    queryKey: ['workflows'],
    queryFn: () => zylis.workflows.list()
  });

  return (
    <div className="p-6">
      <div className="flex justify-between items-center mb-6">
        <h1 className="text-3xl font-bold">Workflows</h1>
        <Button onClick={() => navigate('/workflows/new')}>
          Create Workflow
        </Button>
      </div>

      <div className="grid grid-cols-3 gap-4">
        {workflows?.map(workflow => (
          <WorkflowCard key={workflow.id} workflow={workflow} />
        ))}
      </div>
    </div>
  );
}
```

#### Workflow Builder Page

```typescript
// platform/frontend/src/pages/WorkflowBuilder.jsx
export default function WorkflowBuilder() {
  const [prompt, setPrompt] = useState("");

  const generateMutation = useMutation({
    mutationFn: (prompt: string) => zylis.workflows.create(prompt),
    onSuccess: (workflow) => {
      navigate(`/workflows/${workflow.id}`);
    }
  });

  return (
    <div className="max-w-4xl mx-auto p-6">
      <h1 className="text-3xl font-bold mb-6">Create Workflow</h1>

      <Textarea
        value={prompt}
        onChange={(e) => setPrompt(e.target.value)}
        placeholder="Describe your workflow... e.g., 'Create a social media campaign manager that researches trending topics and generates posts'"
        rows={6}
        className="mb-4"
      />

      <Button
        onClick={() => generateMutation.mutate(prompt)}
        disabled={generateMutation.isPending}
      >
        {generateMutation.isPending ? "Generating..." : "Generate Workflow"}
      </Button>

      {generateMutation.isPending && (
        <div className="mt-4">
          <Progress value={progress} />
          <p className="text-sm text-gray-600 mt-2">{statusMessage}</p>
        </div>
      )}
    </div>
  );
}
```

#### Workflow Detail Page (with Dynamic UI)

```typescript
// platform/frontend/src/pages/WorkflowDetail.jsx
export default function WorkflowDetail({ id }: { id: string }) {
  const { data: workflow } = useQuery({
    queryKey: ['workflow', id],
    queryFn: () => zylis.workflows.get(id)
  });

  // Dynamically import generated UI component
  const WorkflowUI = useMemo(() => {
    return lazy(() => import(`@generated/workflows/${id}/ui/WorkflowUI`));
  }, [id]);

  return (
    <div className="p-6">
      <div className="mb-6">
        <h1 className="text-3xl font-bold">{workflow?.name}</h1>
        <p className="text-gray-600">{workflow?.description}</p>
      </div>

      <Tabs defaultValue="ui">
        <TabsList>
          <TabsTrigger value="ui">Workflow UI</TabsTrigger>
          <TabsTrigger value="agents">Agents</TabsTrigger>
          <TabsTrigger value="executions">Executions</TabsTrigger>
          <TabsTrigger value="settings">Settings</TabsTrigger>
        </TabsList>

        <TabsContent value="ui">
          <Suspense fallback={<Skeleton />}>
            <WorkflowUI />
          </Suspense>
        </TabsContent>

        <TabsContent value="agents">
          <AgentList workflowId={id} />
        </TabsContent>

        <TabsContent value="executions">
          <ExecutionHistory workflowId={id} />
        </TabsContent>
      </Tabs>
    </div>
  );
}
```

---

### 3. **RUNTIME ARCHITECTURE**

#### Agent Server (A2A Hosting)

```python
# runtime/agent_server/server.py
class MultiAgentServer:
    """
    Hosts multiple A2A agents on different ports
    """
    def __init__(self):
        self.agents: Dict[str, AgentInfo] = {}

    async def register_agent(self, agent_id: str, agent_path: str, port: int):
        """
        Load agent and start A2A server
        """
        # Dynamic import of generated agent
        agent_module = import_module_from_path(f"{agent_path}/agent.py")
        agent = agent_module.create_agent()

        # Wrap with A2A
        from google.adk.a2a.utils.agent_to_a2a import to_a2a
        app = to_a2a(agent, host="localhost", port=port)

        # Start server
        server = await start_server(app, port)

        self.agents[agent_id] = AgentInfo(
            agent=agent,
            server=server,
            port=port,
            endpoint=f"http://localhost:{port}"
        )

    async def unregister_agent(self, agent_id: str):
        """
        Stop and remove agent
        """
        agent_info = self.agents.pop(agent_id)
        await agent_info.server.shutdown()
```

---

## FOUNDATIONAL ARCHITECTURAL DECISIONS

These decisions are made NOW and cannot be easily changed later. They form the platform's foundation.

### 1. **Multi-Tenancy & Data Isolation**

**Decision**: Workflow-scoped isolation with automatic user filtering

**Implementation**:
- Every API endpoint validates `user_id` from JWT token
- All database queries automatically filter by `created_by_id`
- Workflows belong to users
- Entities belong to workflows (which belong to users)
- Middleware enforces tenancy at every layer

**Pattern** (Beanie ODM):
```python
# Every query auto-filters by user
@router.get("/workflows")
async def list_workflows(current_user: User = Depends(get_current_user)):
    # Only returns workflows created by this user
    return await Workflow.find(
        Workflow.created_by_id == current_user.id
    ).to_list()

# Entities filtered by workflow ownership
@router.get("/entities/{entity_name}")
async def list_entities(
    entity_name: str,
    workflow_id: str,
    current_user: User = Depends(get_current_user)
):
    # 1. Verify workflow belongs to user
    workflow = await Workflow.find_one(
        Workflow.id == workflow_id,
        Workflow.created_by_id == current_user.id
    )
    if not workflow:
        raise HTTPException(status_code=403, detail="Access denied")

    # 2. Return entities for this workflow only
    return await DynamicEntity[entity_name].find(
        DynamicEntity.workflow_id == workflow_id
    ).to_list()
```

**Security**: User A cannot access User B's workflows or data - enforced at API layer.

---

### 2. **Agent-to-Database Interaction Model**

**Decision**: Hybrid Model - Read-Only SDK + Write via Artifacts (MVP)

**Rationale**:
- **Security**: Agents cannot corrupt data or bypass validation
- **Flexibility**: Agents can query database for context
- **Auditability**: All writes logged and controlled by platform
- **Simplicity**: Easy to add write permissions later

**How Agents READ**:
```python
# Generated agent gets read-only SDK
from zylis_sdk import ZylisSDK

class MyAgent:
    def __init__(self, workflow_id: str):
        self.sdk = ZylisSDK(workflow_id, read_only=True)

    async def stream(self, query, context_id):
        # Agent can query existing data
        existing_leads = await self.sdk.entities.Lead.filter(
            status='new',
            limit=10
        )

        # Use data for context...
```

**How Agents WRITE**:
```python
# Agent returns structured data as artifact
async def stream(self, query, context_id):
    # Do work (research, generate content, etc.)
    results = await self.do_work(query)

    # Return data with metadata (NOT writing to DB)
    yield {
        'is_task_complete': True,
        'content': json.dumps(results),
        'metadata': {
            'entity_type': 'Lead',  # ← Tells platform where to save
            'action': 'bulk_create'
        }
    }
```

**How Platform WRITES**:
```python
# Platform orchestrator processes artifacts
class WorkflowOrchestrator:
    async def execute_workflow(self, workflow_id: str, user_input: Dict):
        # Stream agent responses
        async for event in agent_client.send_message_streaming(message):
            if isinstance(event, Task):
                if event.status.state == TaskState.completed:

                    # Process each artifact
                    for artifact in event.artifacts:
                        await self.write_artifact_to_db(
                            artifact,
                            workflow_id
                        )

    async def write_artifact_to_db(self, artifact, workflow_id):
        """Platform writes agent data to database"""
        metadata = artifact.metadata

        if metadata.get('entity_type'):
            entity_name = metadata['entity_type']
            data = json.loads(artifact.parts[0].text)

            # Platform adds workflow_id, timestamps automatically
            if metadata['action'] == 'bulk_create':
                await DynamicEntity[entity_name].bulk_create([
                    {
                        **item,
                        'workflow_id': workflow_id,
                        'created_date': datetime.utcnow()
                    }
                    for item in data
                ])
            elif metadata['action'] == 'create':
                await DynamicEntity[entity_name].create({
                    **data,
                    'workflow_id': workflow_id,
                    'created_date': datetime.utcnow()
                })
```

**Post-MVP**: Easy to add write permissions by enabling SDK methods:
```python
# Just uncomment these methods in ZylisSDK
# async def create(self, entity_name, data): ...
# async def update(self, entity_name, id, data): ...
```

**Pattern Borrowed From**: base44 (SDK abstraction) + ADK (artifact pattern)

---

### 3. **Agent Runtime & Security Sandbox**

**Decision**: Shared Python Process with ADK Built-in Sandboxing (MVP)

**Rationale**:
- **Simplicity**: No Docker, containers, or complex orchestration
- **Speed**: Agents communicate via localhost (fast A2A calls)
- **Safety**: ADK has built-in code execution sandboxing
- **Cost**: No container overhead
- **Extensible**: Can upgrade to Docker containers post-MVP without code changes

**Implementation**:
```python
# runtime/agent_server/server.py
class MultiAgentServer:
    """
    Hosts all agents in single Python process
    Each agent runs on different port via uvicorn
    """
    def __init__(self):
        self.agents: Dict[str, AgentInfo] = {}
        self.port_range = range(9000, 9100)  # 100 agents max

    async def register_agent(self, agent_id: str, agent_path: str):
        # Dynamic import of generated agent
        agent_module = import_module_from_path(f"{agent_path}/agent.py")
        agent = agent_module.create_agent()

        # Wrap with A2A (uses ADK's to_a2a)
        from google.adk.a2a.utils.agent_to_a2a import to_a2a

        port = self.assign_free_port()
        app = to_a2a(agent, host="localhost", port=port)

        # Start A2A server on unique port
        server = await start_uvicorn_server(app, port)

        self.agents[agent_id] = AgentInfo(
            agent=agent,
            server=server,
            port=port,
            endpoint=f"http://localhost:{port}"
        )
```

**Security via ADK**:
- ADK's `BuiltInCodeExecutor` already sandboxes code execution
- Agents can't access filesystem outside allowed paths
- Network requests can be restricted
- Resource limits (timeout, memory) enforced by ADK

**Post-MVP Upgrade Path**:
- Option 1: Separate process per workflow (multiprocessing)
- Option 2: Docker container per workflow
- A2A protocol means NO code changes to agents - just change how they're deployed

**Pattern Borrowed From**: ADK runtime + a2a-samples multi-agent hosting

---

### 4. **Authentication & Authorization**

**Decision**: Custom JWT with FastAPI

**Implementation**:
```python
# Using FastAPI's built-in dependencies
from fastapi import Depends, HTTPException
from fastapi.security import OAuth2PasswordBearer
from jose import JWTError, jwt
from passlib.context import CryptContext

# Dependencies
SECRET_KEY = os.getenv("SECRET_KEY")
ALGORITHM = "HS256"
ACCESS_TOKEN_EXPIRE_MINUTES = 15

pwd_context = CryptContext(schemes=["bcrypt"], deprecated="auto")
oauth2_scheme = OAuth2PasswordBearer(tokenUrl="token")

# Login endpoint
@router.post("/auth/login")
async def login(email: str, password: str):
    user = await User.find_one(User.email == email)
    if not user or not pwd_context.verify(password, user.hashed_password):
        raise HTTPException(status_code=401, detail="Invalid credentials")

    access_token = create_access_token(data={"sub": user.email})
    return {"access_token": access_token, "token_type": "bearer"}

# Protected routes
async def get_current_user(token: str = Depends(oauth2_scheme)):
    try:
        payload = jwt.decode(token, SECRET_KEY, algorithms=[ALGORITHM])
        email = payload.get("sub")
        user = await User.find_one(User.email == email)
        return user
    except JWTError:
        raise HTTPException(status_code=401, detail="Invalid token")

# Use in routes
@router.get("/workflows")
async def list_workflows(current_user: User = Depends(get_current_user)):
    return await Workflow.find(Workflow.created_by_id == current_user.id).to_list()
```

**Frontend Storage**:
```typescript
// packages/sdk/frontend/index.js
class ZylisClient {
  private token: string | null;

  constructor() {
    this.token = localStorage.getItem('zylis_token');
  }

  async login(email: string, password: string) {
    const response = await fetch('/auth/login', {
      method: 'POST',
      body: JSON.stringify({ email, password })
    });
    const { access_token } = await response.json();
    this.token = access_token;
    localStorage.setItem('zylis_token', access_token);
  }

  private async request(url: string, options: RequestInit) {
    return fetch(url, {
      ...options,
      headers: {
        ...options.headers,
        'Authorization': `Bearer ${this.token}`
      }
    });
  }
}
```

**Post-MVP**: Add OAuth providers (Google, GitHub), MFA, team management

**Pattern Borrowed From**: base44 auth system + FastAPI best practices

---

## AGENT OBSERVABILITY & TRANSPARENCY

**Critical for MVP**: Users need real-time visibility into what agents are doing. This section covers event streaming, task tracking, and agent monitoring.

### Event Streaming Architecture (A2A Protocol)

**File:** `references/A2A/docs/topics/streaming-and-async.md`

**SSE Streaming Pattern:**
```
Client → POST /workflows/{id}/execute/stream
Server → Content-Type: text/event-stream

data: {"kind":"task","id":"task-123","status":{"state":"submitted"}}
data: {"kind":"status-update","taskId":"task-123","status":{"state":"working"}}
data: {"kind":"artifact-update","taskId":"task-123","artifact":{...}}
data: {"kind":"status-update","taskId":"task-123","status":{"state":"completed"},"final":true}
```

### Task States

```typescript
enum TaskState {
  submitted,      // Queued for execution
  working,        // Active processing
  input_required, // Needs user input
  completed,      // Success (terminal)
  failed,         // Error (terminal)
  canceled        // User canceled (terminal)
}
```

### Real-Time UI Pattern

**File:** `references/a2a-samples/samples/python/agents/airbnb_planner_multiagent/host_agent/__main__.py`

```javascript
// Frontend workflow monitor
async function executeWorkflowStream(workflowId, input) {
  const response = await fetch(`/workflows/${workflowId}/execute/stream`, {
    method: 'POST',
    headers: {'Authorization': `Bearer ${token}`},
    body: JSON.stringify(input)
  });

  const reader = response.body.getReader();
  const decoder = new TextDecoder();

  while (true) {
    const {done, value} = await reader.read();
    if (done) break;

    const chunk = decoder.decode(value);
    for (const line of chunk.split('\n')) {
      if (line.startsWith('data: ')) {
        const event = JSON.parse(line.slice(6));

        // Update UI based on event type
        if (event.kind === 'status-update') {
          updateAgentStatus(event);
        } else if (event.kind === 'artifact-update') {
          updateArtifacts(event);
        }
      }
    }
  }
}
```

### ADK Runner Event Streaming

**File:** `references/adk-python/src/google/adk/runners.py`

```python
# Capture all agent execution events
async def stream_agent_events(runner, user_id, session_id, message):
    events_log = []

    async for event in runner.run_async(user_id, session_id, message):
        # Track every event
        events_log.append({
            'id': event.id,
            'timestamp': event.timestamp,
            'author': event.author,
            'partial': event.partial,
            'error': event.error_code
        })

        # Detect event types
        if event.get_function_calls():
            # Agent calling a tool
            for call in event.get_function_calls():
                print(f"Tool Call: {call.name}({call.args})")

        if event.is_final_response():
            # Agent finished
            final_text = ''.join([p.text for p in event.content.parts if p.text])
            print(f"Final Response: {final_text}")

    return events_log
```

### Multi-Agent Tracking Pattern

**File:** `references/a2a-samples/samples/python/agents/airbnb_planner_multiagent/host_agent/routing_agent.py`

```python
# State-based tracking
async def send_message(self, agent_name: str, task: str, tool_context: ToolContext):
    state = tool_context.state
    state['active_agent'] = agent_name  # Track which agent is running
    state['task_id'] = task_id
    state['context_id'] = context_id

    client = self.remote_agent_connections[agent_name]
    response = await client.send_message(...)

    # Log full A2A response
    print(f"Agent {agent_name} response:", response.model_dump_json(indent=2))

    return response
```

### OpenTelemetry Integration

**File:** `references/a2a-samples/samples/python/agents/a2a_telemetry/__main__.py`

```python
from opentelemetry import trace
from opentelemetry.instrumentation.fastapi import FastAPIInstrumentor
from opentelemetry.exporter.otlp.proto.grpc.trace_exporter import OTLPSpanExporter

# Setup tracing
tracer_provider = TracerProvider()
trace.set_tracer_provider(tracer_provider)
tracer_provider.add_span_processor(
    BatchSpanProcessor(OTLPSpanExporter(endpoint="http://localhost:4317"))
)

# Auto-instrument FastAPI
FastAPIInstrumentor().instrument_app(app)

# Custom spans
tracer = trace.get_tracer(__name__)
with tracer.start_as_current_span("workflow_execution") as span:
    span.set_attribute("workflow.id", workflow_id)
    span.set_attribute("task.id", task.id)
    result = await execute_workflow()
```

### Logging & Monitoring Requirements

**For MVP:**
1. **SSE Streaming** - Real-time task status updates to UI
2. **Session Storage** - Store execution history in MongoDB
3. **Console Logging** - Agent calls, responses, errors
4. **Event Timeline** - Visual timeline in UI showing agent activity

**Post-MVP:**
5. **OpenTelemetry** - Distributed tracing with Jaeger
6. **Metrics** - Prometheus metrics (task rate, latency, errors)
7. **Alerts** - PagerDuty/Slack for failures

**Pattern Files:**
- SSE Streaming: `OBSERVABILITY_PATTERNS.md` (Section 1)
- Multi-Agent Tracking: `OBSERVABILITY_PATTERNS.md` (Section 3)
- ADK Events: `OBSERVABILITY_PATTERNS.md` (Section 4)
- Production UI: `OBSERVABILITY_PATTERNS.md` (Section 5)

---

## DATA FLOW & ENTITY INTEGRATION

This section shows how data flows from agent → database → UI automatically.

### **Complete Flow Example: Social Media Campaign**

#### **1. User Creates Workflow**
```typescript
// Frontend
const { mutate } = useMutation({
  mutationFn: (prompt: string) => zylis.workflows.create(prompt)
});

mutate("Build a social media campaign manager");
```

#### **2. Platform Generates Everything**
```python
# Agent Builder generates:
# - trend_researcher agent
# - content_writer agent
# - post_validator agent
# - orchestrator agent

# UI Builder generates:
# - WorkflowUI.jsx with entity queries

# Entity Builder generates:
# - SocialPost entity schema
# - Topic entity schema
```

#### **3. Generated Agent Code**
```python
# generated/workflows/{id}/agents/content_writer/agent.py
from zylis_sdk import ZylisSDK

class ContentWriterAgent:
    def __init__(self, workflow_id: str):
        # Read-only SDK for querying context
        self.sdk = ZylisSDK(workflow_id, read_only=True)

    async def stream(self, query, context_id):
        # Read existing topics (if any)
        topics = await self.sdk.entities.Topic.list(limit=5)

        # Generate posts
        posts = []
        for topic in topics:
            post = await self.llm.generate_post(topic.name)
            posts.append({
                'title': topic.name,
                'content': post,
                'platform': 'twitter',
                'status': 'draft'
            })

        # Return as artifact (platform writes)
        yield {
            'is_task_complete': True,
            'content': json.dumps(posts),
            'metadata': {
                'entity_type': 'SocialPost',
                'action': 'bulk_create'
            }
        }
```

#### **4. Generated UI Code**
```typescript
// generated/workflows/{id}/ui/WorkflowUI.jsx
import { zylis } from '@/lib/zylisClient';
import { useQuery, useMutation } from '@tanstack/react-query';

export default function SocialMediaCampaignUI() {
  // Auto-generated entity queries
  const { data: posts, refetch } = useQuery({
    queryKey: ['SocialPost'],
    queryFn: () => zylis.entities.SocialPost.list('-created_date', 50)
  });

  // Execution mutation
  const executeMutation = useMutation({
    mutationFn: (input) => zylis.workflows.execute(workflowId, input),
    onSuccess: () => {
      refetch(); // Refresh posts after execution
    }
  });

  return (
    <div className="p-6">
      <Button onClick={() => executeMutation.mutate({ topic: 'AI trends' })}>
        Generate Posts
      </Button>

      <div className="grid grid-cols-3 gap-4 mt-6">
        {posts?.map(post => (
          <Card key={post.id}>
            <CardHeader>{post.title}</CardHeader>
            <CardContent>{post.content}</CardContent>
          </Card>
        ))}
      </div>
    </div>
  );
}
```

#### **5. Execution Flow**
```
User clicks "Generate Posts"
    ↓
Frontend: executeMutation.mutate({ topic: 'AI trends' })
    ↓
Backend: POST /workflows/{id}/execute
    ↓
WorkflowOrchestrator.execute_workflow()
    ↓
Connects to orchestrator agent via A2A
    ↓
Orchestrator delegates to content_writer agent
    ↓
content_writer returns artifact with posts data
    ↓
Platform sees metadata.entity_type = 'SocialPost'
    ↓
Platform writes to DynamicEntity['SocialPost']
    ↓
Platform saves execution record
    ↓
Returns 200 OK to frontend
    ↓
Frontend: onSuccess() → refetch()
    ↓
UI queries zylis.entities.SocialPost.list()
    ↓
New posts appear in UI
```

### **Key Patterns**

**Pattern 1: Agent Builder Auto-Generates Read SDK**
```python
# In agent template, always include:
from zylis_sdk import ZylisSDK

self.sdk = ZylisSDK(workflow_id="{{ WORKFLOW_ID }}", read_only=True)

# Agents can query:
# - self.sdk.entities.{EntityName}.list()
# - self.sdk.entities.{EntityName}.filter(query)
# - self.sdk.entities.{EntityName}.get(id)
```

**Pattern 2: Agent Builder Auto-Generates Artifact Metadata**
```python
# In agent template, always include metadata:
yield {
    'is_task_complete': True,
    'content': json.dumps(results),
    'metadata': {
        'entity_type': '{{ ENTITY_NAME }}',  # From workflow config
        'action': 'bulk_create'  # or 'create'
    }
}
```

**Pattern 3: UI Builder Auto-Generates Entity Queries**
```typescript
// For each entity in workflow, generate:
const { data: {{ entityName }}s } = useQuery({
  queryKey: ['{{ EntityName }}'],
  queryFn: () => zylis.entities.{{ EntityName }}.list('-created_date', 50)
});
```

**Pattern 4: Platform Orchestrator Auto-Processes Artifacts**
```python
# Always check artifacts for entity_type
if artifact.metadata.get('entity_type'):
    await self.write_artifact_to_db(artifact, workflow_id)
```

---

## DEVELOPMENT PHASES

### **PHASE 1: Foundation** (Week 1-2)

**Goal**: Platform infrastructure + minimal workflow creation

**Backend**:
- [ ] FastAPI app setup with MongoDB
- [ ] Beanie models (User, Workflow, Agent, Execution)
- [ ] Authentication system (JWT, base44 pattern)
- [ ] Basic API routes (CRUD for workflows/agents)
- [ ] File management for generated code

**Frontend**:
- [ ] Vite + React + JavaScript setup
- [ ] Zylis SDK implementation
- [ ] shadcn/ui integration
- [ ] Dashboard page
- [ ] Workflow list/detail pages

**Shared**:
- [ ] Monorepo setup with workspaces
- [ ] Shared types package
- [ ] Development scripts

**Deliverable**: Can create workflows manually, store in DB, view in UI

---

### **PHASE 2: Agent Generation** (Week 3-4)

**Goal**: LLM generates working ADK agents

**Backend**:
- [ ] LLM integration (Gemini/Claude)
- [ ] Agent template system
- [ ] Agent generator service
- [ ] Code validator
- [ ] File writer for generated agents
- [ ] Integration registry (MCP + API catalog)

**Agent Templates**:
- [ ] Base LlmAgent template
- [ ] Sequential agent template
- [ ] Coordinator agent template
- [ ] Loop + validator template

**Deliverable**: User prompt → Generated ADK agents written to disk

---

### **PHASE 3: A2A Integration** (Week 5)

**Goal**: Generated agents expose A2A endpoints

**Backend**:
- [ ] Agent deployer service
- [ ] Multi-agent server
- [ ] Port management
- [ ] AgentCard generation
- [ ] A2A client integration

**Runtime**:
- [ ] Agent server implementation
- [ ] Dynamic agent loading
- [ ] A2A endpoint registration

**Deliverable**: Generated agents running as A2A services, callable via protocol

---

### **PHASE 4: Workflow Execution** (Week 6)

**Goal**: Orchestrate multi-agent workflows

**Backend**:
- [ ] Workflow orchestrator
- [ ] Execution tracking
- [ ] Real-time updates (WebSocket)
- [ ] Artifact storage

**Frontend**:
- [ ] Execution UI
- [ ] Real-time status updates
- [ ] Artifact viewer

**Deliverable**: Can execute workflows, track progress, view results

---

### **PHASE 5: UI Generation** (Week 7-8)

**Goal**: Generate custom React UI for each workflow

**Backend**:
- [ ] UI generator service
- [ ] React code validator
- [ ] Component template system

**Frontend**:
- [ ] Dynamic component loading
- [ ] Workflow-specific UI rendering

**Shared**:
- [ ] UI component library
- [ ] Workflow UI templates

**Deliverable**: Each workflow has custom-generated UI

---

### **PHASE 6: Entity System** (Week 9)

**Goal**: Dynamic data modeling (base44 pattern)

**Backend**:
- [ ] EntitySchema model
- [ ] Dynamic entity CRUD
- [ ] Schema validation
- [ ] Collection management

**SDK**:
- [ ] Dynamic entity proxy
- [ ] Type generation

**Deliverable**: Workflows can define and use custom entities

---

### **PHASE 7: Polish & MVP** (Week 10)

**Goal**: Production-ready MVP

- [ ] Error handling and retry logic
- [ ] Logging and monitoring
- [ ] Agent regeneration
- [ ] Workflow editing
- [ ] Documentation
- [ ] Example workflows
- [ ] Deployment setup

---

## KEY TECHNICAL DECISIONS

**See "FOUNDATIONAL ARCHITECTURAL DECISIONS" section above for critical security/isolation choices.**

These are the technology stack choices that define the platform:

### 1. **Language Choices** (Simple, Opinionated)
- **Backend**: Python 3.10+ (ADK compatibility + FastAPI ecosystem)
- **Frontend**: JavaScript + React 18 (simpler for LLM, base44 pattern)
- **Generated Agents**: Python (ADK requirement)
- **Generated UI**: JavaScript React (same as platform frontend)

**Why**: ADK is Python-only. FastAPI + Beanie is proven. JavaScript for all frontend code keeps it simple and consistent for LLM generation.

---

### 2. **Database** (MongoDB)
- **Primary**: MongoDB 5.0+
- **ODM**: Beanie (Pydantic + async/await + Motor)
- **Schema**: Flexible for dynamic entities

**Why**: Dynamic entity system requires schema flexibility. Beanie provides Pydantic validation + async operations. MongoDB handles workflow-specific collections easily.

**Pattern Borrowed From**: base44 entity system

---

### 3. **Authentication** (Custom JWT)
- **Strategy**: FastAPI built-in JWT (python-jose, passlib)
- **Tokens**: Access token (15min) stored in localStorage
- **Security**: Bcrypt password hashing, JWT signing with HS256

**Why**: Simple, no vendor lock-in, FastAPI has excellent support, proven by base44.

**Post-MVP**: Add refresh tokens, OAuth providers

**Pattern Borrowed From**: base44 + FastAPI best practices

---

### 4. **Multi-Tenancy** (Workflow-Scoped)
- **Strategy**: Automatic user filtering on all queries
- **Enforcement**: JWT middleware → user_id → filter workflows/entities
- **Isolation**: Workflows belong to users, entities belong to workflows

**Why**: Database-level isolation without separate databases per user.

**See**: "FOUNDATIONAL ARCHITECTURAL DECISIONS" section for implementation

---

### 5. **Agent Runtime** (Shared Process, MVP)
- **Strategy**: All agents in single Python process, different ports
- **Security**: ADK built-in sandboxing (BuiltInCodeExecutor)
- **Deployment**: uvicorn servers per agent on localhost:9000-9099

**Why**: Simplest for MVP, fast local A2A calls, no Docker complexity. Can upgrade to containers post-MVP with zero code changes (A2A protocol abstracts deployment).

**See**: "FOUNDATIONAL ARCHITECTURAL DECISIONS" section for details

---

### 6. **Agent-Database Interaction** (Read-Only + Artifacts)
- **Strategy**: Agents query DB (read-only), return data as artifacts, platform writes
- **Security**: Agents cannot corrupt data or bypass validation
- **Extensibility**: Easy to add write permissions post-MVP

**Why**: Safe by default, auditable, simple to implement.

**See**: "DATA FLOW & ENTITY INTEGRATION" section for patterns

---

### 7. **LLM Provider** (Multi-LLM via ADK Native Support)
- **Providers**: Gemini (native), Claude (via Vertex AI), GPT/Azure/Others (via LiteLLM)
- **User Choice**: Users select LLM per workflow (Gemini 2.5 Flash, Claude 3.5 Sonnet, GPT-4o, etc.)
- **Implementation**: ADK's built-in `Gemini()`, `Claude()`, `LiteLlm()` classes
- **No Custom Abstraction**: ADK already has multi-provider support with unified interface

**Why**: ADK natively supports multiple providers via `BaseLlm` interface and registry pattern. No need to build custom LiteLLM wrapper - just use ADK's providers directly.

**Pattern**: See `references/adk-python/src/google/adk/models/` for provider implementations.

**File Paths**:
- Gemini: `references/adk-python/src/google/adk/models/google_llm.py`
- Claude: `references/adk-python/src/google/adk/models/anthropic_llm.py`
- LiteLLM: `references/adk-python/src/google/adk/models/lite_llm.py`

---

### 8. **Agent Framework** (Google ADK Only)
- **Framework**: Google ADK (adk-python)
- **Agent Types**: LlmAgent, SequentialAgent, LoopAgent, ParallelAgent
- **Protocol**: A2A for agent-to-agent communication
- **Wrapper**: AgentExecutor pattern from a2a-samples

**Why**: ADK is production-ready, has A2A support built-in, extensive tooling. No need to build agent framework from scratch.

**Pattern Borrowed From**: adk-samples + a2a-samples

---

### 9. **Code Generation Strategy** (Template-Based)
- **Templates**: Pre-built from adk-samples (base-agent, sequential, coordinator, loop)
- **LLM Role**: Fill templates with workflow-specific logic
- **Validation**: Python AST parsing + import checks
- **Retry**: 3 attempts with error feedback to LLM

**Why**: Templates ensure consistency. LLM fills in business logic. Validation catches syntax errors before deployment.

**Pattern Borrowed From**: base44 code generation approach

---

### 10. **Frontend Stack** (React + Vite + shadcn/ui)
- **Build Tool**: Vite (fast HMR, modern)
- **UI Library**: shadcn/ui (Radix + Tailwind, copy-paste components)
- **State**: React Query (server state) + React hooks (local state)
- **Routing**: React Router v6
- **Forms**: react-hook-form + zod

**Why**: Modern, fast, type-safe. shadcn/ui components are easy for LLM to generate (documented patterns).

**Pattern Borrowed From**: base44 frontend architecture

---

## OPINIONATED PATTERNS

### 1. **Agent Structure** (Non-Negotiable)
```
{agent-name}/
├── agent.py          # ADK agent definition
├── prompt.py         # Instructions
├── tools.py          # Custom tools (optional)
└── agent_executor.py # A2A wrapper
```

### 2. **Workflow Structure** (Non-Negotiable)
```
workflows/{workflow-id}/
├── agents/           # All agents
│   └── orchestrator/ # Entry point
├── ui/              # Custom UI
│   └── WorkflowUI.jsx
├── config/          # Configuration
│   ├── workflow.json
│   └── agents.json
└── .env             # Secrets
```

### 3. **UI Components** (base44 pattern)
- Use shadcn/ui exclusively
- React Query for state
- Zylis SDK for API calls
- No direct API calls in components

### 4. **Entity Operations** (base44 pattern)
```typescript
// ALWAYS use SDK
zylis.entities.EntityName.list()

// NEVER use fetch directly
fetch('/api/entities/EntityName') // ❌
```

### 5. **Agent Communication** (A2A only)
- Agents NEVER call each other directly
- All communication via A2A protocol
- Use RemoteA2aAgent in ADK
- Maintain context_id for continuity

---

## SUCCESS CRITERIA (MVP)

### User Journey Examples

#### **Example 1: Social Media Campaign Manager**

**User Input**: "Build me a social media campaign manager that researches trending topics and generates posts"

**Platform Generates**:
- **Agents**:
  - `trend_researcher` (LlmAgent) - Uses Google Search tool to find trending topics
  - `content_writer` (LlmAgent) - Generates posts based on trends
  - `post_validator` (LlmAgent) - Reviews content for brand compliance
  - `orchestrator` (SequentialAgent) - Coordinates the workflow
- **Custom UI**:
  - Topic input form
  - Generated posts gallery with edit/approve buttons
  - Publishing calendar
  - Analytics dashboard
- **Entities**:
  - `SocialPost` (title, content, platform, status, scheduled_date)
  - `Topic` (name, trend_score, researched_date)

**User Experience**:
1. Opens workflow UI
2. Enters topic or lets agent research trends
3. Clicks "Generate Campaign"
4. Sees real-time progress: "Researching trends..." → "Writing posts..." → "Validating content..."
5. Reviews 10 generated posts in gallery
6. Edits/approves posts
7. Schedules for publishing
8. Exports or sends to social media APIs

---

#### **Example 2: Sales Development Representative (SDR)**

**User Input**: "Create an SDR agent that researches leads, personalizes outreach emails, and tracks responses"

**Platform Generates**:
- **Agents**:
  - `lead_enrichment` (LlmAgent) - Web research + database lookup to enrich lead data
  - `email_personalizer` (LlmAgent) - Writes personalized cold emails
  - `followup_scheduler` (LoopAgent) - Manages follow-up sequences
  - `response_analyzer` (LlmAgent) - Analyzes email replies, categorizes sentiment
  - `orchestrator` (CoordinatorAgent) - Routes leads through pipeline
- **Custom UI**:
  - Lead upload (CSV import)
  - Pipeline kanban board (New → Contacted → Replied → Qualified → Dead)
  - Email preview and edit interface
  - Response inbox with AI categorization
  - Analytics (open rates, reply rates, conversion rates)
- **Entities**:
  - `Lead` (name, email, company, title, status, last_contacted, notes)
  - `EmailSequence` (lead_id, sequence_step, sent_date, opened, replied)
  - `Response` (lead_id, email_content, sentiment, category)
- **Integrations**:
  - SendGrid (email sending)
  - LinkedIn API (lead enrichment)
  - Database MCP tool (CRM sync)

**User Experience**:
1. Uploads CSV of 100 leads
2. Agent enriches each lead (company info, recent news, LinkedIn activity)
3. Reviews AI-generated personalized emails
4. Approves batch send
5. Agent automatically sends follow-ups based on rules (no reply in 3 days → send follow-up #2)
6. Monitors dashboard for responses
7. Agent categorizes replies: "Interested", "Not Now", "Unsubscribe"
8. User focuses only on "Interested" leads

---

#### **Example 3: Inbound/Outbound Voice Agent**

**User Input**: "Build me a voice agent that can answer customer support calls and qualify sales leads"

**Platform Generates**:
- **Agents**:
  - `call_router` (LlmAgent) - Determines intent (support vs sales)
  - `support_agent` (LlmAgent) - Handles support queries, accesses knowledge base
  - `sales_qualifier` (LlmAgent) - Asks qualifying questions, scores leads
  - `escalation_agent` (LlmAgent) - Decides when to transfer to human
  - `orchestrator` (CoordinatorAgent) - Routes calls dynamically
- **Custom UI**:
  - Live call dashboard (active calls, wait times)
  - Call history with transcripts
  - Lead scoring results
  - Knowledge base editor
  - Call analytics (avg duration, resolution rate, escalation rate)
- **Entities**:
  - `Call` (caller_number, duration, transcript, intent, resolution)
  - `Ticket` (call_id, issue, status, assigned_to)
  - `QualifiedLead` (caller_info, score, notes, next_action)
- **Integrations**:
  - Twilio (voice API)
  - Deepgram or Google Speech-to-Text (transcription)
  - OpenAI Realtime API or similar (voice model)
  - CRM API (lead sync)

**User Experience**:
1. Customer calls Twilio number
2. Voice agent answers: "Hi! I'm an AI assistant. How can I help you today?"
3. Customer: "I need help resetting my password"
4. Agent routes to support flow, walks through reset steps
5. Call transcript saved automatically
6. If customer says "I'm interested in your product", routes to sales qualifier
7. Agent asks budget, timeline, decision-maker questions
8. Creates qualified lead in CRM
9. Human sales rep sees notification: "Hot lead from AI call - 85/100 score"
10. Manager reviews call analytics dashboard

---

#### **Example 4: Content Approval Workflow**

**User Input**: "Create a workflow where my team submits content, AI reviews for compliance, and I approve/reject"

**Platform Generates**:
- **Agents**:
  - `compliance_checker` (LlmAgent) - Checks against brand guidelines, legal requirements
  - `seo_optimizer` (LlmAgent) - Suggests SEO improvements
  - `readability_analyzer` (LlmAgent) - Scores readability, suggests edits
  - `orchestrator` (SequentialAgent) - Runs all checks in parallel, aggregates feedback
- **Custom UI**:
  - Content submission form (title, body, images, author)
  - Review dashboard with three tabs: "Pending Review", "Approved", "Rejected"
  - Side-by-side view: original content | AI suggestions
  - Approval buttons with comment field
  - Compliance report viewer
- **Entities**:
  - `ContentSubmission` (title, body, author_id, status, submitted_date)
  - `ComplianceReport` (submission_id, issues, severity, suggestions)
  - `Approval` (submission_id, approver_id, decision, comments, date)
- **Workflow**:
  - User-in-the-loop for final approval
  - Email notifications on status changes

**User Experience**:
1. Team member submits blog post
2. AI runs compliance, SEO, readability checks in parallel
3. Report generated in 10 seconds
4. Manager gets notification
5. Opens review dashboard, sees:
   - ✅ No compliance issues
   - ⚠️ SEO: Missing meta description (suggested: "...")
   - ✅ Readability: 8th grade level (target met)
6. Manager reviews, clicks "Approve with edits"
7. Author gets notification with AI suggestions
8. Author makes edits, resubmits
9. AI re-checks, manager approves
10. Content published to CMS

---

#### **Example 5: Invoice Processing & Payment Workflow**

**User Input**: "Automate invoice processing - extract data from PDFs, match to POs, send for approval, process payments"

**Platform Generates**:
- **Agents**:
  - `invoice_extractor` (LlmAgent) - Uses vision model to extract invoice data (vendor, amount, line items, due date)
  - `po_matcher` (LlmAgent) - Matches invoices to purchase orders in database
  - `anomaly_detector` (LlmAgent) - Flags price mismatches, duplicate invoices
  - `approval_router` (LlmAgent) - Routes to appropriate approver based on amount/department
  - `payment_processor` (LlmAgent) - Integrates with payment APIs
  - `orchestrator` (SequentialAgent) - Manages end-to-end flow
- **Custom UI**:
  - Invoice upload (drag-and-drop PDF)
  - Extracted data review form (editable fields)
  - Approval queue (grouped by approver)
  - Payment dashboard (pending, processing, completed)
  - Exception handling (flagged invoices requiring manual review)
- **Entities**:
  - `Invoice` (vendor, amount, invoice_number, due_date, status, pdf_url)
  - `LineItem` (invoice_id, description, quantity, unit_price, total)
  - `Approval` (invoice_id, approver, status, approved_date)
  - `Payment` (invoice_id, amount, payment_date, transaction_id)
- **Integrations**:
  - Database MCP tool (ERP/accounting system)
  - Payment API (Stripe, Bill.com)
  - File upload integration

**User Experience**:
1. Accounting receives invoice PDF via email
2. Uploads to workflow UI
3. AI extracts all data in 2 seconds
4. Shows preview: "Vendor: Acme Corp, Amount: $5,240.00, Items: 3"
5. AI matches to PO #12345 - finds $200 price difference
6. Flags for review: "Line item #2: PO shows $500, invoice shows $700"
7. Accountant investigates, adds note: "Price increase approved via email"
8. Routes to department manager for approval (>$5k threshold)
9. Manager approves via mobile
10. AI schedules payment for due date
11. Payment processed automatically
12. All parties notified

---

#### **Example 6: Customer Onboarding Automation**

**User Input**: "Build a customer onboarding workflow that guides new users through setup, answers questions, and tracks progress"

**Platform Generates**:
- **Agents**:
  - `onboarding_guide` (LlmAgent) - Interactive guide, answers questions
  - `progress_tracker` (LlmAgent) - Monitors completion, sends reminders
  - `issue_resolver` (LlmAgent) - Troubleshoots common problems
  - `escalation_agent` (LlmAgent) - Identifies when to involve human support
  - `orchestrator` (LoopAgent) - Iterates until onboarding complete
- **Custom UI**:
  - Progress checklist (Create Account → Add Team → Configure Settings → First Project → Complete)
  - Interactive chat widget (AI guide available 24/7)
  - Video tutorials (AI selects relevant ones based on progress)
  - Help center search (AI-powered)
  - Admin dashboard (see all customers' onboarding status)
- **Entities**:
  - `Customer` (name, email, company, signup_date, onboarding_status)
  - `OnboardingStep` (customer_id, step_name, completed, completed_date)
  - `Conversation` (customer_id, messages, resolved, escalated)
- **Integrations**:
  - Email (onboarding emails)
  - Slack/Teams (notifications)
  - Product API (check if user completed actions)

**User Experience**:
1. New customer signs up
2. AI sends welcome email with link to onboarding
3. Customer opens custom UI, sees checklist
4. Starts with "Add Team Members"
5. AI guide appears: "Let's add your team! Click the 'Invite' button..."
6. Customer asks: "Can I import users from CSV?"
7. AI: "Yes! Go to Settings → Import → Upload CSV. Here's the template..."
8. Customer completes steps
9. AI detects user stuck on "Configure Settings" for 2 days
10. Sends email: "Need help with settings? I'm here to assist!"
11. Customer completes onboarding
12. AI sends celebration email, unlocks full features
13. Admin sees dashboard: "85% of customers complete onboarding in <3 days"

---

#### **Example 7: Competitive Intelligence Monitor**

**User Input**: "Monitor competitors' websites, pricing, job postings, and news - alert me to significant changes"

**Platform Generates**:
- **Agents**:
  - `web_scraper` (LlmAgent) - Scrapes competitor websites (respecting robots.txt)
  - `change_detector` (LlmAgent) - Compares current vs previous snapshots
  - `significance_scorer` (LlmAgent) - Rates importance of changes (1-10)
  - `insight_generator` (LlmAgent) - Writes summaries and implications
  - `alert_manager` (LlmAgent) - Decides notification urgency
  - `orchestrator` (LoopAgent) - Runs checks on schedule (daily/weekly)
- **Custom UI**:
  - Competitor dashboard (cards for each competitor)
  - Change timeline (chronological feed)
  - Alert inbox (high/medium/low priority)
  - Insight reports (weekly digest)
  - Comparison charts (pricing over time, hiring trends)
- **Entities**:
  - `Competitor` (name, website, industry, monitored_since)
  - `Snapshot` (competitor_id, url, content_hash, captured_date)
  - `Change` (competitor_id, change_type, description, significance_score)
  - `Alert` (change_id, priority, sent_date, acknowledged)
- **Integrations**:
  - Web scraping tools
  - Email/Slack for alerts

**User Experience**:
1. User configures 5 competitors to monitor
2. AI scrapes websites daily
3. Day 3: Detects Competitor A changed pricing page
4. AI compares: "Enterprise plan: $99/mo → $129/mo (+30%)"
5. Scores significance: 9/10 (major pricing change)
6. Sends Slack alert: "🚨 Competitor A raised prices 30%"
7. User opens UI, sees full report with implications
8. Day 10: Detects Competitor B posted 15 new job openings
9. AI insight: "Competitor B hiring aggressively in engineering (15 roles) - suggests product expansion"
10. Weekly digest email: "This week: 2 pricing changes, 3 product launches, 28 job postings across competitors"

---

### Common User Capabilities Across All Workflows

**During Workflow Creation**:
- Describe workflow in plain English
- See real-time generation progress
- Preview generated agents and UI
- Edit/regenerate if needed

**During Workflow Execution**:
- Execute from custom UI
- Monitor real-time progress
- View intermediate outputs
- Pause/resume workflows
- See detailed logs

**Workflow Management**:
- Edit workflow configuration
- Regenerate specific agents
- Add new integrations
- Clone workflows
- Share with team
- Export execution data

### Technical Validation
- [ ] Generated agents are valid ADK code
- [ ] Agents expose A2A endpoints
- [ ] Multi-agent workflows execute successfully
- [ ] Custom UI renders correctly
- [ ] Entities persist data
- [ ] Executions tracked in DB
- [ ] Real-time updates work

---

## NEXT STEPS

1. **Review this plan** - Confirm alignment
2. **Setup monorepo** - Initialize structure
3. **Phase 1 kickoff** - Start with backend foundation
4. **Iterative development** - Build, test, refine

---

**END OF PLAN**