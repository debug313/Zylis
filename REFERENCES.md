# REFERENCES.md

**Complete extraction of core patterns from reference implementations**

This document provides file paths, code patterns, and architectural guidance extracted from deep exploration of all reference repositories. Use this as the single source of truth when implementing Zylis platform code.

---

## TABLE OF CONTENTS

1. [Multi-LLM Support (ADK Native)](#1-multi-llm-support-adk-native)
2. [Agent Templates (adk-samples)](#2-agent-templates-adk-samples)
3. [A2A Protocol Critical Patterns](#3-a2a-protocol-critical-patterns)
4. [AgentExecutor Pattern (a2a-samples)](#4-agentexecutor-pattern-a2a-samples)
5. [Base44 SDK Pattern](#5-base44-sdk-pattern)
6. [Implementation Checklist](#6-implementation-checklist)

---

## 1. MULTI-LLM SUPPORT (ADK NATIVE)

### ✅ DECISION: NO CUSTOM ABSTRACTION NEEDED

Google ADK has **built-in multi-provider support**. We do NOT need to build a LiteLLM wrapper.

### Supported Providers

| Provider | Class | Models | File Path |
|----------|-------|--------|-----------|
| **Google Gemini** | `Gemini` | gemini-2.0/2.5-flash/pro | `references/adk-python/src/google/adk/models/google_llm.py` |
| **Anthropic Claude** | `Claude` | claude-3.x, claude-4.x (via Vertex AI) | `references/adk-python/src/google/adk/models/anthropic_llm.py` |
| **OpenAI/Azure/Others** | `LiteLlm` | gpt-4o, gpt-5, 100+ providers | `references/adk-python/src/google/adk/models/lite_llm.py` |

### Architecture Pattern

**File:** `references/adk-python/src/google/adk/models/base_llm.py`

```python
class BaseLlm(BaseModel):
  """The BaseLLM class - all providers implement this."""

  model: str

  @abstractmethod
  async def generate_content_async(
      self, llm_request: LlmRequest, stream: bool = False
  ) -> AsyncGenerator[LlmResponse, None]:
    """Generates content for a single model turn."""
```

**File:** `references/adk-python/src/google/adk/models/registry.py`

```python
class LLMRegistry:
  """Registry for LLMs - uses regex to match model names to providers."""

  @staticmethod
  def new_llm(model: str) -> BaseLlm:
    """Creates a new LLM instance based on model name."""
    return LLMRegistry.resolve(model)(model=model)
```

### Usage Examples

**Example 1: Gemini (Native)**
**File:** `references/adk-python/contributing/samples/hello_world/agent.py`

```python
from google.adk.models.google_llm import Gemini

agent = Agent(
    model=Gemini(model="gemini-2.5-flash"),
    instruction="You are helpful...",
    tools=[...]
)
```

**Example 2: Claude (Vertex AI)**
**File:** `references/adk-python/contributing/samples/hello_world_anthropic/agent.py`

```python
from google.adk.models.anthropic_llm import Claude

agent = Agent(
    model=Claude(model="claude-3-5-sonnet-v2@20241022"),
    instruction="You are helpful...",
    tools=[...]
)
```

**Example 3: GPT-4 (LiteLLM)**
**File:** `references/adk-python/contributing/samples/hello_world_litellm/agent.py`

```python
from google.adk.models.lite_llm import LiteLlm

agent = Agent(
    model=LiteLlm(model="openai/gpt-4o"),
    # Also supports: "anthropic/claude-3-sonnet-20240229"
    # Also supports: "vertex_ai/claude-3-5-haiku"
    instruction="You are helpful...",
    tools=[...]
)
```

### For Zylis Platform

**Generated Agent Pattern:**

```python
# Platform generates this based on user's LLM selection
def create_agent(config):
    if config["model_provider"] == "anthropic":
        from google.adk.models.anthropic_llm import Claude
        model = Claude(model=config["model_name"])
    elif config["model_provider"] == "openai":
        from google.adk.models.lite_llm import LiteLlm
        model = LiteLlm(model=f"openai/{config['model_name']}")
    else:  # google/gemini (default)
        from google.adk.models.google_llm import Gemini
        model = Gemini(model=config["model_name"])

    return Agent(model=model, ...)
```

**UI Configuration:**

```javascript
// User selects in workflow builder
<select name="llm_provider">
  <option value="google">Google Gemini</option>
  <option value="anthropic">Anthropic Claude</option>
  <option value="openai">OpenAI GPT</option>
</select>

<select name="llm_model">
  {/* Dynamic based on provider */}
  <option value="gemini-2.5-flash">Gemini 2.5 Flash</option>
  <option value="claude-3-5-sonnet-v2@20241022">Claude 3.5 Sonnet</option>
  <option value="gpt-4o">GPT-4o</option>
</select>
```

---

## 2. AGENT TEMPLATES (adk-samples)

### Top 5 Templates for Zylis

| Template | Use Case | File Path |
|----------|----------|-----------|
| **Simple Sequential** | Basic multi-step workflows | `references/adk-python/contributing/samples/simple_sequential_agent/agent.py` |
| **JSON Passing** | State-based data flow | `references/adk-python/contributing/samples/json_passing_agent/agent.py` |
| **BigQuery Agent** | Database/API read access | `references/adk-python/contributing/samples/bigquery/agent.py` |
| **Parallel Functions** | Concurrent tool execution | `references/adk-python/contributing/samples/parallel_functions/agent.py` |
| **ADK Answering** | Complex orchestration | `references/adk-python/contributing/samples/adk_answering_agent/agent.py` |

### Template 1: Simple Sequential Agent

**File:** `references/adk-python/contributing/samples/simple_sequential_agent/agent.py`

**Pattern:** Sequential workflow with focused sub-agents

```python
from google.adk.agents import LlmAgent, SequentialAgent

# Sub-agent 1: Specialized task
roll_agent = LlmAgent(
    name="roll_agent",
    description="Handles rolling dice of different sizes.",
    model="gemini-2.0-flash",
    instruction="You are responsible for rolling dice...",
    tools=[roll_die],
)

# Sub-agent 2: Another specialized task
prime_agent = LlmAgent(
    name="prime_agent",
    description="Handles checking if numbers are prime.",
    model="gemini-2.0-flash",
    instruction="You are responsible for checking prime numbers...",
    tools=[check_prime],
)

# Root: Sequential orchestrator
root_agent = SequentialAgent(
    name="simple_sequential_agent",
    sub_agents=[roll_agent, prime_agent],
)
```

**Use for:** Basic Zylis agent template - easiest for LLMs to generate variations.

---

### Template 2: JSON Passing Agent

**File:** `references/adk-python/contributing/samples/json_passing_agent/agent.py`

**Pattern:** Structured data flow between agents with state management

```python
from pydantic import BaseModel
from google.adk import ToolContext

# Define data structure
class PizzaOrder(BaseModel):
  size: str
  crust: str
  toppings: list[str]

# Agent 1: Outputs structured data
order_intake_agent = Agent(
    name='order_intake_agent',
    model='gemini-2.5-flash',
    output_schema=PizzaOrder,  # Enforces JSON output
    tools=[get_available_sizes, get_available_crusts],
)

# Agent 2: Reads from state
def calculate_price(tool_context: ToolContext) -> str:
  order_dict = tool_context.state.get('pizza_order')
  order = PizzaOrder.model_validate(order_dict)
  # ... calculate and return price

order_confirmation_agent = Agent(
    name='order_confirmation_agent',
    model='gemini-2.5-flash',
    tools=[calculate_price],
)

# Root: Sequential with state
root_agent = SequentialAgent(
    name='pizza_ordering_agent',
    sub_agents=[order_intake_agent, order_confirmation_agent],
)
```

**Use for:** Zylis workflows with data passing between agents (e.g., research → write → validate).

---

### Template 3: BigQuery Data Processing Agent

**File:** `references/adk-python/contributing/samples/bigquery/agent.py`

**Pattern:** Database integration with security controls

```python
from google.adk.toolsets.bigquery import BigQueryToolset, BigQueryToolConfig, WriteMode

# Configure tool with read-only or write mode
tool_config = BigQueryToolConfig(
    write_mode=WriteMode.BLOCKED,  # Read-only (ALLOWED for writes)
    application_name="data_agent"
)

# Initialize toolset with credentials
bigquery_toolset = BigQueryToolset(
    credentials_config=credentials_config,
    bigquery_tool_config=tool_config
)

# Agent with database access
root_agent = LlmAgent(
    model="gemini-2.0-flash",
    name="data_processing_agent",
    instruction="You are a data science agent with access to BigQuery.",
    tools=[bigquery_toolset],
)
```

**Use for:** Zylis agents that query MongoDB with read-only SDK (matches your architecture).

---

### Template 4: Parallel Functions Agent

**File:** `references/adk-python/contributing/samples/parallel_functions/agent.py`

**Pattern:** Async tools with parallel execution

```python
import asyncio
from google.adk import ToolContext

# Define async tools
async def get_weather(city: str, tool_context: ToolContext) -> dict:
  await asyncio.sleep(2)  # Async work

  # Thread-safe state management
  if 'weather_requests' not in tool_context.state:
    tool_context.state['weather_requests'] = []
  tool_context.state['weather_requests'].append({'city': city})

  return {'city': city, 'temperature': 72, ...}

async def get_currency_rate(from_currency: str, to_currency: str,
                           tool_context: ToolContext) -> dict:
  await asyncio.sleep(1.5)
  return {'from': from_currency, 'to': to_currency, 'rate': 1.2}

# Agent calls tools in parallel
root_agent = Agent(
    model='gemini-2.0-flash',
    instruction="""When users ask for multiple cities,
    call get_weather for each city in parallel.""",
    tools=[get_weather, get_currency_rate],
)
```

**Use for:** Zylis data aggregation agents (fetch from multiple APIs simultaneously).

---

### Template 5: ADK Answering Agent (Complex)

**File:** `references/adk-python/contributing/samples/adk_answering_agent/agent.py`

**Pattern:** Multi-tool agent with sub-agents

```python
from google.adk import AgentTool

# Define sub-agent
gemini_assistant_agent = Agent(
    name="gemini_assistant",
    model="gemini-2.0-flash",
    instruction="You answer questions about Gemini models.",
)

# Main agent with multiple tools + sub-agent
root_agent = Agent(
    model="gemini-2.5-pro",
    name="adk_answering_agent",
    instruction="""
    You are a helpful assistant with these responsibilities:
    1. Determine data source
    2. Analyze and research
    3. Call gemini_assistant sub-agent if needed
    4. Post response
    """,
    tools=[
        VertexAiSearchTool(data_store_id=DATASTORE_ID),
        AgentTool(gemini_assistant_agent),  # Call another agent!
        get_discussion_and_comments,
        add_comment_to_discussion,
    ],
)
```

**Use for:** Zylis complex orchestrators with specialized sub-agents.

---

## 3. A2A PROTOCOL CRITICAL PATTERNS

**Documentation Location:** `references/A2A/docs/topics/`

### Files Analyzed

1. `what-is-a2a.md` - Protocol overview
2. `key-concepts.md` - Core building blocks
3. `agent-discovery.md` - AgentCard and discovery
4. `life-of-a-task.md` - Task lifecycle and context
5. `streaming-and-async.md` - Real-time operations
6. `enterprise-ready.md` - Security and auth
7. `extensions.md` - Custom extensions
8. `a2a-and-mcp.md` - Protocol comparison

### Pattern 1: Agent Card (MANDATORY)

**File:** `references/A2A/docs/topics/agent-discovery.md` (lines 5-14)

Every agent MUST publish at `/.well-known/agent-card.json`:

```json
{
  "name": "ContentWriterAgent",
  "description": "Generates social media content",
  "provider": "Zylis",
  "version": "1.0.0",
  "url": "http://localhost:9001/",
  "capabilities": {
    "streaming": true,
    "pushNotifications": false
  },
  "defaultInputModes": ["text/plain"],
  "defaultOutputModes": ["text/plain"],
  "security": [
    {
      "scheme": "bearer",
      "bearerFormat": "JWT"
    }
  ],
  "skills": [
    {
      "id": "content-writing",
      "name": "Content Writing",
      "description": "Generate posts for social media",
      "tags": ["social", "writing"]
    }
  ]
}
```

**Critical:** Without Agent Cards, agents cannot discover each other.

---

### Pattern 2: Context Management (contextId)

**File:** `references/A2A/docs/topics/life-of-a-task.md` (lines 16-33)

**Key Pattern:**
- First message: Agent returns NEW `contextId`
- Follow-up messages: Include same `contextId` to maintain conversation state
- Pass `workflow_id` as `contextId` to ensure agents share workflow context

```json
{
  "jsonrpc": "2.0",
  "method": "message/send",
  "params": {
    "message": {
      "role": "user",
      "messageId": "msg-001",
      "contextId": "ctx-workflow-123",
      "parts": [
        {
          "kind": "text",
          "text": "Process this data"
        }
      ]
    }
  }
}
```

**For Zylis:** Always pass `workflow_id` as `contextId` for state continuity.

---

### Pattern 3: Task vs Message

**File:** `references/A2A/docs/topics/life-of-a-task.md` (lines 35-70)

| Type | When to Use | Returns |
|------|-------------|---------|
| **Message** | Trivial, immediate responses | `Message` object |
| **Task** | Long-running work requiring tracking | `Task` object with `taskId` |

**Recommended for Zylis: Hybrid Agents**

```python
async def stream(self, message):
    if self.is_complex_work(message):
        return Task(...)  # Long-running workflow
    else:
        return Message(...)  # Simple negotiation
```

Task states: `working`, `completed`, `input-required`, `failed`, `canceled`

---

### Pattern 4: Artifact Structure (Database Write Pattern)

**File:** `references/A2A/docs/topics/life-of-a-task.md` (lines 160-192)

Agents return artifacts WITH metadata (NOT direct DB writes):

```json
{
  "id": "task-123",
  "contextId": "ctx-workflow-456",
  "status": {"state": "completed"},
  "artifacts": [
    {
      "artifactId": "artifact-001",
      "name": "generated_leads.json",
      "parts": [
        {
          "kind": "data",
          "data": {
            "items": [
              {"name": "Acme Corp", "industry": "Tech"}
            ]
          }
        }
      ],
      "metadata": {
        "entity_type": "Lead",
        "action": "bulk_create",
        "workflow_id": "wf-123"
      }
    }
  ]
}
```

**Critical Pattern:** Platform orchestrator reads `metadata.entity_type` and writes to DB.

---

### Pattern 5: Streaming (SSE)

**File:** `references/A2A/docs/topics/streaming-and-async.md` (lines 5-42)

```
POST /message/stream
Content-Type: text/event-stream

data: {"jsonrpc": "2.0", "result": {"kind": "task", ...}}
data: {"jsonrpc": "2.0", "result": {"kind": "taskStatusUpdateEvent", "status": {"state": "working"}}}
data: {"jsonrpc": "2.0", "result": {"kind": "taskArtifactUpdateEvent", "artifact": {...}}}
data: {"jsonrpc": "2.0", "result": {"kind": "taskStatusUpdateEvent", "status": {"state": "completed"}, "final": true}}
```

**For Zylis:** Use streaming for real-time UI feedback as agents produce results.

---

### Pattern 6: Security (Enterprise)

**File:** `references/A2A/docs/topics/enterprise-ready.md` (lines 30-62)

**MANDATORY:**
- HTTPS only (TLS 1.2+)
- Bearer tokens in HTTP headers: `Authorization: Bearer <JWT>`
- Filter data by `user_id` (tenancy)
- Log `contextId` for workflow traceability

**For Zylis:**
```python
# Token validation middleware
async def validate_token(request):
    token = request.headers.get("Authorization").replace("Bearer ", "")
    payload = jwt.decode(token, SECRET_KEY, algorithms=["HS256"])
    return payload["user_id"]
```

---

## 4. AGENTEXECUTOR PATTERN (a2a-samples)

### Recommended Pattern for Zylis

**File:** `references/a2a-samples/samples/python/agents/adk_cloud_run/agent_executor.py` (lines 17-123)

**Why this pattern:**
- Works with ANY ADK agent
- Handles session management
- Proper error handling
- Supports streaming and artifacts

```python
from a2a.server.agent_executors import AgentExecutor
from a2a.server.request_context import RequestContext
from a2a.server.event_queue import EventQueue
from google.adk import Runner, InMemoryArtifactService, InMemorySessionService

class ADKAgentExecutor(AgentExecutor):
    def __init__(self, agent, status_message='Processing...', artifact_name='response'):
        self.agent = agent
        self.runner = Runner(
            app_name=agent.name,
            agent=agent,
            artifact_service=InMemoryArtifactService(),
            session_service=InMemorySessionService(),
            memory_service=InMemoryMemoryService(),
        )

    async def execute(self, context: RequestContext, event_queue: EventQueue):
        # 1. Extract query and create task
        query = context.get_user_input()
        task = context.current_task or new_task(context.message)
        await event_queue.enqueue_event(task)

        # 2. Create session with context_id
        session_id = task.context_id or str(uuid.uuid4())

        # 3. Create updater for events
        updater = TaskUpdater(event_queue, task.id, task.context_id)

        # 4. Send working status
        await updater.update_status(
            TaskState.working,
            new_agent_text_message(self.status_message, task.context_id, task.id)
        )

        # 5. Run agent
        result_text = ""
        async for event in self.runner.run_async(query, session_id):
            if isinstance(event, TextChunkStreamEvent):
                result_text += event.text_chunk

        # 6. Add artifact
        await updater.add_artifact(
            [Part(root=TextPart(text=result_text))],
            name=self.artifact_name
        )

        # 7. Complete
        await updater.complete()
```

---

### Server Startup Pattern

**File:** `references/a2a-samples/samples/python/agents/adk_cloud_run/__main__.py`

```python
import click
import uvicorn
from a2a.server.apps import A2AStarletteApplication
from a2a.server.request_handlers import DefaultRequestHandler
from a2a.server.tasks import InMemoryTaskStore
from a2a.types import AgentCapabilities, AgentCard, AgentSkill

@click.command()
@click.option('--host', default='localhost')
@click.option('--port', default=9999)
def main(host, port):
    # Define skills
    skill = AgentSkill(
        id='content-writing',
        name='Content Writing',
        description='Generates social media posts',
        tags=['social', 'writing'],
        examples=['Generate 5 LinkedIn posts about AI'],
    )

    # Create agent card
    agent_card = AgentCard(
        name='ContentWriterAgent',
        description='AI agent for content generation',
        url=f'http://{host}:{port}/',
        version='1.0.0',
        default_input_modes=['text'],
        default_output_modes=['text'],
        capabilities=AgentCapabilities(streaming=True),
        skills=[skill],
    )

    # Create executor and server
    request_handler = DefaultRequestHandler(
        agent_executor=ADKAgentExecutor(your_adk_agent),
        task_store=InMemoryTaskStore(),
    )

    server = A2AStarletteApplication(
        agent_card=agent_card,
        http_handler=request_handler,
    )

    uvicorn.run(server.build(), host=host, port=port)

if __name__ == '__main__':
    main()
```

---

### Port Configuration for Multi-Agent

**For Zylis:** Agents run on ports 9000-9099

```python
# Platform orchestrator configuration
AGENT_PORT_START = 9000

async def deploy_agent(self, agent_name: str, agent_index: int):
    port = AGENT_PORT_START + agent_index
    # Start agent subprocess on this port
    # Agent card available at: http://127.0.0.1:{port}/.well-known/agent-card
    return f'http://127.0.0.1:{port}/'
```

---

### Multi-Agent Communication Pattern

**File:** `references/a2a-samples/samples/python/agents/airbnb_planner_multiagent/host_agent/remote_agent_connection.py`

```python
from a2a.client import A2AClient
import httpx

class RemoteAgentConnections:
    def __init__(self, agent_card: AgentCard, agent_url: str):
        self._httpx_client = httpx.AsyncClient(timeout=30)
        self.agent_client = A2AClient(
            self._httpx_client, agent_card, url=agent_url
        )

    async def send_message(self, message_request: SendMessageRequest):
        return await self.agent_client.send_message(message_request)
```

**Key:** Always use A2AClient - never call agents directly!

---

### Complete Working Examples

| Example | Path | Use For |
|---------|------|---------|
| **HelloWorld** | `references/a2a-samples/samples/python/agents/helloworld/` | Getting started |
| **Dice Agent** | `references/a2a-samples/samples/python/agents/dice_agent_rest/` | Multi-step processing |
| **ADK Cloud Run** | `references/a2a-samples/samples/python/agents/adk_cloud_run/` | **PRIMARY ZYLIS PATTERN** |
| **Airbnb Planner** | `references/a2a-samples/samples/python/agents/airbnb_planner_multiagent/` | Multi-agent orchestration |

---

## 5. BASE44 SDK PATTERN

### Core Architecture: Dynamic Entity Proxy

**Documentation:** `references/base44/sdk_inspector.md`

base44 uses a **JavaScript Proxy** to provide dynamic entity access:

```javascript
// User can access ANY entity name (unknown at build time)
base44.entities.Task.list()
base44.entities.CustomEntity.create({...})
base44.entities.AnythingYouWant.filter({...})
```

### Reconstructed Proxy Pattern

**Based on observable behavior:**

```javascript
// packages/sdk/frontend/index.js
import axios from 'axios';

const entities = new Proxy({}, {
  get(target, entityName) {
    const baseURL = `/workflows/${workflowId}/entities/${entityName}`;

    return {
      async list(sort, limit, skip, fields) {
        const params = {};
        if (sort) params.sort = sort;
        if (limit) params.limit = limit;
        if (skip) params.skip = skip;
        if (fields) params.fields = Array.isArray(fields) ? fields.join(",") : fields;
        const response = await axios.get(baseURL, { params });
        return response.data;
      },

      async filter(query, sort, limit, skip, fields) {
        const params = {
          q: JSON.stringify(query)
        };
        if (sort) params.sort = sort;
        if (limit) params.limit = limit;
        if (skip) params.skip = skip;
        if (fields) params.fields = Array.isArray(fields) ? fields.join(",") : fields;
        const response = await axios.get(baseURL, { params });
        return response.data;
      },

      async get(id) {
        const response = await axios.get(`${baseURL}/${id}`);
        return response.data;
      },

      async create(data) {
        const response = await axios.post(baseURL, data);
        return response.data;
      },

      async update(id, data) {
        const response = await axios.put(`${baseURL}/${id}`, data);
        return response.data;
      },

      async delete(id) {
        const response = await axios.delete(`${baseURL}/${id}`);
        return response.data;
      },

      async deleteMany(query) {
        const response = await axios.delete(baseURL, { data: query });
        return response.data;
      },

      async bulkCreate(data) {
        const response = await axios.post(`${baseURL}/bulk`, data);
        return response.data;
      }
    };
  }
});

export const zylis = {
  entities,
  workflows: {
    async list(sort, limit, skip) { /* ... */ },
    async create(data) { /* ... */ },
    async execute(id, input) { /* ... */ }
  }
};
```

---

### Authentication Pattern

**Token Storage:**

```javascript
// Set token (called after login)
function setToken(token, saveToStorage = true) {
  if (!token) return;

  // Inject into axios headers
  axios.defaults.headers.common["Authorization"] = `Bearer ${token}`;

  // Save to localStorage
  if (saveToStorage && typeof window !== "undefined") {
    localStorage.setItem("zylis_access_token", token);
  }
}

// Initialize on app load
const token = localStorage.getItem("zylis_access_token");
if (token) {
  setToken(token, false);
}
```

**Login Flow:**

```javascript
async function login(email, password) {
  const response = await axios.post('/auth/login', {
    email,
    password
  });

  const { access_token, user } = response.data;
  if (access_token) {
    setToken(access_token);
  }
  return { access_token, user };
}

async function logout(redirectUrl) {
  delete axios.defaults.headers.common["Authorization"];
  localStorage.removeItem("zylis_access_token");
  if (redirectUrl) {
    window.location.href = redirectUrl;
  } else {
    window.location.reload();
  }
}
```

---

### React Query Integration

**File:** `references/base44/code_patterns.md` (lines 63-212)

**Data Fetching:**

```javascript
import { zylis } from "@/lib/zylisClient";
import { useQuery } from "@tanstack/react-query";

export default function LeadList() {
  const { data: leads, isLoading, error } = useQuery({
    queryKey: ['leads'],
    queryFn: () => zylis.entities.Lead.list('-created_date', 50),
    initialData: [],
  });

  return (
    <div>
      {leads.map(lead => (
        <div key={lead.id}>{lead.name}</div>
      ))}
    </div>
  );
}
```

**Mutations:**

```javascript
import { useMutation, useQueryClient } from "@tanstack/react-query";
import { zylis } from "@/lib/zylisClient";

export default function LeadForm() {
  const queryClient = useQueryClient();

  const createMutation = useMutation({
    mutationFn: (leadData) => zylis.entities.Lead.create(leadData),
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['leads'] });
    },
  });

  const handleSubmit = (data) => {
    createMutation.mutate(data);
  };

  return (/* form implementation */);
}
```

**Key Patterns:**
- `queryKey` for cache invalidation
- `initialData: []` to avoid null checks
- `onSuccess` → `queryClient.invalidateQueries()`
- No custom hooks - React Query + SDK directly

---

### API Endpoint Patterns

**Entity Operations:**
```
GET    /workflows/{workflowId}/entities/{EntityName}?sort=X&limit=X&skip=X
GET    /workflows/{workflowId}/entities/{EntityName}?q={"field":"value"}&sort=X
GET    /workflows/{workflowId}/entities/{EntityName}/{id}
POST   /workflows/{workflowId}/entities/{EntityName}
POST   /workflows/{workflowId}/entities/{EntityName}/bulk
PUT    /workflows/{workflowId}/entities/{EntityName}/{id}
DELETE /workflows/{workflowId}/entities/{EntityName}/{id}
DELETE /workflows/{workflowId}/entities/{EntityName}?data={...}
```

**Auth Operations:**
```
POST   /auth/login
POST   /auth/register
GET    /auth/me
PUT    /auth/me
POST   /auth/logout
```

---

## 6. IMPLEMENTATION CHECKLIST

### Phase 1: Platform Infrastructure (Week 1-2)

**Backend:**
- [ ] FastAPI app with JWT middleware
- [ ] Beanie models: User, Workflow, Agent, Execution
- [ ] Multi-tenancy enforcement (filter by user_id)
- [ ] Multi-LLM configuration storage (provider + model)
- [ ] Entity CRUD endpoints with dynamic collections

**Frontend:**
- [ ] Zylis SDK with Proxy pattern (copy base44)
- [ ] axios interceptor for JWT
- [ ] React Query setup (no custom hooks)
- [ ] Login/logout flow with localStorage

**Key Files to Create:**
```
platform/backend/
├── main.py                    # FastAPI app
├── models/
│   ├── user.py               # Beanie User model
│   ├── workflow.py           # Beanie Workflow model
│   └── execution.py          # Beanie Execution model
├── middleware/
│   └── auth.py               # JWT validation
└── routers/
    ├── auth.py               # Login/register/me
    ├── workflows.py          # Workflow CRUD
    └── entities.py           # Dynamic entity CRUD

platform/frontend/src/
├── lib/
│   └── zylisClient.js        # SDK with Proxy pattern
├── hooks/
│   └── useAuth.js            # Auth state
└── pages/
    ├── Login.jsx
    └── Dashboard.jsx
```

---

### Phase 2: Agent Generation (Week 3-4)

**Templates:**
- [ ] Copy 5 agent templates from adk-samples
- [ ] Create AgentExecutor wrapper for each
- [ ] Add multi-LLM selection logic
- [ ] Implement server startup script (__main__.py)

**Code Generator:**
- [ ] LLM prompt for agent generation
- [ ] Template variable substitution
- [ ] Python AST validator
- [ ] File writer to `generated/workflows/{id}/agents/{name}/`

**Key Files to Create:**
```
packages/agent-templates/
├── simple_sequential/
│   ├── agent.py              # Copy from adk-samples
│   ├── agent_executor.py     # Copy from a2a-samples
│   └── __main__.py           # Server startup
├── json_passing/
├── data_processor/
├── parallel_executor/
└── complex_orchestrator/

platform/backend/services/
├── llm_provider.py           # Multi-LLM abstraction (use ADK native)
├── agent_generator.py        # LLM-based code generation
└── code_validator.py         # AST validation
```

---

### Phase 3: A2A Integration (Week 5)

**Agent Deployment:**
- [ ] Multi-agent server (ports 9000-9099)
- [ ] Agent discovery registry
- [ ] AgentCard generation and serving
- [ ] Agent subprocess management

**Key Files to Create:**
```
runtime/agent_server/
├── multi_agent_server.py     # Port manager
├── agent_deployer.py         # Start/stop agents
└── discovery_registry.py     # Agent card cache

runtime/orchestrator/
├── workflow_orchestrator.py  # Main execution logic
├── a2a_client.py            # RemoteAgentConnections
└── context_manager.py       # contextId propagation
```

---

### Phase 4: Workflow Execution (Week 6)

**Orchestrator:**
- [ ] Task lifecycle management
- [ ] Context propagation (contextId = workflow_id)
- [ ] Artifact processor (metadata → DB writes)
- [ ] Streaming (SSE) for real-time updates

**Key Files to Create:**
```
runtime/orchestrator/
├── task_manager.py           # Task state tracking
├── artifact_processor.py     # Metadata → DB
└── streaming_handler.py      # SSE events

platform/backend/routers/
└── executions.py             # Execute workflow endpoint
```

---

### Phase 5: UI Generation (Week 7-8)

**React Generator:**
- [ ] Template-based React component generation
- [ ] Entity query generation based on schema
- [ ] shadcn/ui component selection
- [ ] Dynamic route creation

**Key Files to Create:**
```
platform/backend/services/
└── ui_generator.py           # LLM-based UI generation

packages/ui-templates/
├── entity_list.jsx.template
├── entity_form.jsx.template
└── workflow_dashboard.jsx.template
```

---

### Phase 6: Entity System (Week 9)

**Dynamic Entities:**
- [ ] Schema validation (JSON Schema)
- [ ] Dynamic Beanie model creation
- [ ] Collection management
- [ ] Index creation

**Key Files to Create:**
```
platform/backend/services/
├── entity_manager.py         # Dynamic model creation
└── schema_validator.py       # JSON Schema validation
```

---

### Key Reference Files for Each Phase

| Phase | Reference File | Pattern to Copy |
|-------|----------------|----------------|
| **Phase 1** | `references/base44/sdk_inspector.md` | SDK Proxy pattern |
| **Phase 2** | `references/adk-python/contributing/samples/` | Agent templates |
| **Phase 3** | `references/a2a-samples/samples/python/agents/adk_cloud_run/` | AgentExecutor |
| **Phase 4** | `references/A2A/docs/topics/life-of-a-task.md` | Task/artifact pattern |
| **Phase 5** | `references/base44/code_patterns.md` | React Query integration |
| **Phase 6** | `references/base44/sdk_inspector.md` | Dynamic entity CRUD |

---

## CRITICAL GOTCHAS

### 1. Agent-Database Interaction
- ❌ **WRONG:** Agents write directly to MongoDB
- ✅ **RIGHT:** Agents return artifacts with `metadata.entity_type`, platform writes

### 2. Multi-LLM Configuration
- ❌ **WRONG:** Build custom LiteLLM wrapper
- ✅ **RIGHT:** Use ADK's native `Gemini`, `Claude`, `LiteLlm` classes

### 3. Entity Access Pattern
- ❌ **WRONG:** Static entity classes (can't handle user-defined entities)
- ✅ **RIGHT:** JavaScript Proxy for dynamic entity names

### 4. A2A Communication
- ❌ **WRONG:** Agents call each other's functions directly
- ✅ **RIGHT:** Always use A2AClient with AgentCard

### 5. Context Management
- ❌ **WRONG:** Each agent creates new context
- ✅ **RIGHT:** Pass `workflow_id` as `contextId` to all agents

### 6. React Query
- ❌ **WRONG:** Custom hooks like `useEntities()`
- ✅ **RIGHT:** Direct SDK calls in `queryFn`

### 7. Authentication
- ❌ **WRONG:** Auth in JSON-RPC payload
- ✅ **RIGHT:** Bearer token in HTTP Authorization header

---

## CONCLUSION

This document consolidates all critical patterns from:
- **adk-python** (ADK framework, multi-LLM support)
- **adk-samples** (30+ agent templates)
- **A2A** (protocol specification)
- **a2a-samples** (AgentExecutor pattern)
- **base44** (SDK and React patterns)

**Next Steps:**
1. Review this document with the team
2. Update PLAN.md with specific file paths from this document
3. Create Phase 1 implementation tasks
4. Build proof-of-concept spike to validate patterns

**When implementing, always refer back to the exact file paths and code examples in this document.**
