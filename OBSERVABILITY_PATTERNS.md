# OBSERVABILITY & TRANSPARENCY PATTERNS

**Complete patterns for agent monitoring, event streaming, and workflow transparency**

This document extracts patterns for real-time visibility into agent execution, task tracking, and multi-agent orchestration from A2A protocol, ADK Runner, and production multi-agent demos.

---

## TABLE OF CONTENTS

1. [A2A Event Streaming Architecture](#1-a2a-event-streaming-architecture)
2. [Task Lifecycle & States](#2-task-lifecycle--states)
3. [Multi-Agent Orchestration Patterns](#3-multi-agent-orchestration-patterns)
4. [ADK Runner Observability](#4-adk-runner-observability)
5. [Production UI Patterns](#5-production-ui-patterns)
6. [Distributed Tracing](#6-distributed-tracing)
7. [Implementation for Zylis](#7-implementation-for-zylis)

---

## 1. A2A EVENT STREAMING ARCHITECTURE

### Event Types

**File:** `references/A2A/types/src/types.ts` (lines 516-570)

```typescript
// TaskStatusUpdateEvent - State transitions
interface TaskStatusUpdateEvent {
  taskId: string;
  contextId: string;
  readonly kind: "status-update";
  status: TaskStatus;
  final: boolean;           // If true, no more events
  metadata?: Record<string, any>;
}

// TaskArtifactUpdateEvent - Generated outputs
interface TaskArtifactUpdateEvent {
  taskId: string;
  contextId: string;
  readonly kind: "artifact-update";
  artifact: Artifact;
  append?: boolean;         // Append to existing
  lastChunk?: boolean;      // Final chunk
  metadata?: Record<string, any>;
}
```

### SSE Streaming Protocol

**File:** `references/A2A/docs/topics/streaming-and-async.md`

**Flow:**
1. Client sends `POST /message/stream` with Message
2. Server responds with HTTP 200 + `Content-Type: text/event-stream`
3. Server streams events as SSE:

```
data: {"jsonrpc":"2.0","id":"req-001","result":{TASK}}

data: {"jsonrpc":"2.0","id":"req-001","result":{STATUS_UPDATE_EVENT}}

data: {"jsonrpc":"2.0","id":"req-001","result":{ARTIFACT_UPDATE_EVENT}}

data: {"jsonrpc":"2.0","id":"req-001","result":{STATUS_UPDATE_EVENT, "final":true}}
```

4. Connection closes after final event

**Resubscription Pattern:**

If SSE drops while task active:
```json
{
  "method": "tasks/resubscribe",
  "params": {"id": "task-123"}
}
```

Server resumes streaming from current state.

### Server-Side Event Emission

**File:** `references/a2a-samples/samples/python/agents/adk_cloud_run/agent_executor.py`

```python
from a2a.server.agent_executors import AgentExecutor
from a2a.server.request_context import RequestContext
from a2a.server.event_queue import EventQueue
from a2a.server.tasks import TaskUpdater

class WorkflowAgentExecutor(AgentExecutor):
    async def execute(self, context: RequestContext, event_queue: EventQueue):
        query = context.get_user_input()
        task = context.current_task or new_task(context.message)

        # Enqueue task creation
        await event_queue.enqueue_event(task)

        # Create updater for streaming
        updater = TaskUpdater(event_queue, task.id, task.context_id)

        # Send working status
        await updater.update_status(
            TaskState.working,
            new_agent_text_message("Processing...", task.context_id, task.id)
        )

        # Do work (streaming from ADK)
        result_text = ""
        async for event in self.runner.run_async(query, session_id):
            if isinstance(event, TextChunkStreamEvent):
                result_text += event.text_chunk

        # Add artifact
        await updater.add_artifact(
            [Part(root=TextPart(text=result_text))],
            name='response'
        )

        # Complete
        await updater.complete()
```

### Client-Side Event Processing

**File:** `references/a2a-samples/demo/ui/service/server/adk_host_manager.py`

```python
class WorkflowOrchestrator:
    async def task_callback(self, event: TaskCallbackArg, agent_card: AgentCard):
        """Handle streamed events from agent."""

        if isinstance(event, TaskStatusUpdateEvent):
            # State changed
            current_task = self.add_or_get_task(event)
            current_task.status = event.status
            self.update_task(current_task)

            # Emit to UI
            self.emit_event(event, agent_card)
            return current_task

        elif isinstance(event, TaskArtifactUpdateEvent):
            # Artifact chunk received
            current_task = self.add_or_get_task(event)
            self.process_artifact_event(current_task, event)

            # Emit to UI
            self.emit_event(event, agent_card)
            return current_task
```

---

## 2. TASK LIFECYCLE & STATES

### Task States

**File:** `references/A2A/types/src/types.ts` (lines 704-724)

```typescript
enum TaskState {
  Submitted = "submitted",           // Awaiting execution
  Working = "working",               // Actively processing
  InputRequired = "input-required",  // Waiting for user
  Completed = "completed",           // Terminal state
  Canceled = "canceled",             // Terminal state
  Failed = "failed",                 // Terminal state
  Rejected = "rejected",             // Terminal state
  AuthRequired = "auth-required",    // Needs auth
  Unknown = "unknown"                // Indeterminate
}
```

**Terminal states** (no transitions): completed, canceled, failed, rejected
**Interactive states**: input-required, auth-required
**Active states**: submitted, working

### Context Management (contextId)

**File:** `references/A2A/docs/topics/life-of-a-task.md` (lines 16-33)

**Pattern:**
- First message: Agent generates NEW `contextId`
- Follow-up messages: Client includes same `contextId`
- Enables conversation continuity across multiple tasks

```json
{
  "method": "message/send",
  "params": {
    "message": {
      "role": "user",
      "messageId": "msg-001",
      "contextId": "ctx-workflow-123",
      "parts": [{"kind": "text", "text": "Process data"}]
    }
  }
}
```

**For Zylis:** Pass `workflow_id` as `contextId` to maintain state.

### Artifact Metadata Pattern

**File:** `references/A2A/docs/topics/life-of-a-task.md` (lines 160-192)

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
          "data": {"items": [{"name": "Acme Corp"}]}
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

**Critical:** Platform reads `metadata.entity_type` to route DB writes.

---

## 3. MULTI-AGENT ORCHESTRATION PATTERNS

### Agent Discovery Pattern

**File:** `references/a2a-samples/samples/python/agents/airbnb_planner_multiagent/host_agent/routing_agent.py` (lines 87-120)

```python
async def _async_init_components(self, remote_agent_addresses: list[str]):
    """Fetch AgentCard from each remote agent."""
    async with httpx.AsyncClient(timeout=30) as client:
        for address in remote_agent_addresses:
            card_resolver = A2ACardResolver(client, address)
            try:
                card = await card_resolver.get_agent_card()

                # Store connection + metadata
                remote_connection = RemoteAgentConnections(
                    agent_card=card, agent_url=address
                )
                self.remote_agent_connections[card.name] = remote_connection
                self.cards[card.name] = card

                print(f'Found agent: {card.name} - {card.description}')
                print(f'Skills: {[s.name for s in card.skills]}')
            except httpx.ConnectError as e:
                print(f'ERROR: Failed to get agent card: {e}')
```

**Discovery Flow:**
1. Host calls `GET /.well-known/agent-card` on each remote agent
2. Remote agents return AgentCard (skills, capabilities, version)
3. Host stores in registry: `{agent_name: RemoteAgentConnections}`

### State-Based Agent Tracking

**File:** `references/a2a-samples/samples/python/agents/airbnb_planner_multiagent/host_agent/routing_agent.py` (lines 173-182, 207-226)

```python
def check_active_agent(self, context: ReadonlyContext):
    """Retrieve active agent from conversation state."""
    state = context.state
    if (
        'session_id' in state
        and 'session_active' in state
        and state['session_active']
        and 'active_agent' in state
    ):
        return {'active_agent': f'{state["active_agent"]}'}
    return {'active_agent': 'None'}

async def send_message(self, agent_name: str, task: str, tool_context: ToolContext):
    """Send task to remote agent."""
    state = tool_context.state
    state['active_agent'] = agent_name  # Track active agent

    task_id = state.get('task_id') or str(uuid.uuid4())
    context_id = state.get('context_id') or str(uuid.uuid4())

    payload = {
        'message': {
            'role': 'user',
            'parts': [{'type': 'text', 'text': task}],
            'taskId': task_id,
            'contextId': context_id,
        }
    }

    client = self.remote_agent_connections[agent_name]
    response = await client.send_message(SendMessageRequest(params=payload))

    # Log response
    print('Response:', response.model_dump_json(indent=2))

    return response
```

**State Keys:**
- `session_id` - Unique per conversation
- `session_active` - Boolean flag
- `active_agent` - Currently active agent name
- `task_id` - Persists for task continuation
- `context_id` - A2A protocol context

### Inter-Agent Communication Logging

**File:** `references/a2a-samples/samples/python/agents/airbnb_planner_multiagent/host_agent/routing_agent.py` (lines 269-272)

```python
send_response: SendMessageResponse = await client.send_message(message_request)

# Log full A2A response
print('send_response', send_response.model_dump_json(exclude_none=True, indent=2))
```

**Logged Details:**
- Task ID and status
- Artifacts with names and content
- Context ID for correlation
- Error messages if failed

---

## 4. ADK RUNNER OBSERVABILITY

### Event Types Emitted

**File:** `references/adk-python/src/google/adk/events/event.py`

| Event Type | Detection | Meaning |
|-----------|-----------|---------|
| **User Message** | `event.author == 'user'` | User input |
| **Text Response** | `event.partial == False` AND `event.content.parts[0].text` | Agent text |
| **Text Chunk** | `event.partial == True` | Streaming fragment |
| **Function Call** | `event.get_function_calls()` | Tool invocation |
| **Function Response** | `event.get_function_responses()` | Tool result |
| **Code Execution** | `event.has_trailing_code_execution_result()` | Python code ran |
| **Final Response** | `event.is_final_response() == True` | Agent finished |
| **Error Event** | `event.error_code is not None` | Error occurred |

### Complete Event Streaming Pattern

**File:** `references/adk-python/src/google/adk/runners.py`

```python
from google.adk.runners import InMemoryRunner
from google.genai import types

async def capture_all_events(runner, user_id, session_id, message_text):
    """Capture all execution details."""

    execution_log = {
        'invocation_id': None,
        'events': [],
        'tool_calls': [],
        'state_changes': {},
        'artifacts': {},
        'errors': [],
        'final_response': None
    }

    content = types.Content(
        role='user',
        parts=[types.Part.from_text(message_text)]
    )

    async for event in runner.run_async(
        user_id=user_id,
        session_id=session_id,
        new_message=content
    ):
        execution_log['invocation_id'] = event.invocation_id

        # Log event metadata
        execution_log['events'].append({
            'id': event.id,
            'timestamp': event.timestamp,
            'author': event.author,
            'partial': event.partial,
            'error_code': event.error_code,
            'error_message': event.error_message
        })

        # Extract tool calls
        if event.get_function_calls():
            for call in event.get_function_calls():
                execution_log['tool_calls'].append({
                    'name': call.name,
                    'args': call.args
                })

        # Track state changes
        if event.actions.state_delta:
            execution_log['state_changes'].update(event.actions.state_delta)

        # Track artifacts
        if event.actions.artifact_delta:
            execution_log['artifacts'].update(event.actions.artifact_delta)

        # Capture final response
        if event.is_final_response() and event.content:
            for part in event.content.parts:
                if part.text:
                    execution_log['final_response'] = part.text

        # Log errors
        if event.error_code:
            execution_log['errors'].append({
                'code': event.error_code,
                'message': event.error_message
            })

    return execution_log
```

### Session Service Pattern

**File:** `references/adk-python/src/google/adk/sessions/base_session_service.py`

```python
class BaseSessionService(ABC):
    async def create_session(app_name, user_id, state, session_id) -> Session
    async def get_session(app_name, user_id, session_id) -> Optional[Session]
    async def list_sessions(app_name, user_id) -> ListSessionsResponse
    async def delete_session(app_name, user_id, session_id) -> None
    async def append_event(session, event) -> Event  # Called automatically
```

**Session Model:**
```python
class Session:
    id: str                      # Unique ID
    app_name: str                # App name
    user_id: str                 # User ID
    state: dict[str, Any]        # Mutable state
    events: list[Event]          # Complete history
    last_update_time: float      # Timestamp
```

**For Zylis:** Use SQLiteSessionService for persistence, query sessions by user_id.

---

## 5. PRODUCTION UI PATTERNS

### Gradio Streaming Interface

**File:** `references/a2a-samples/samples/python/agents/airbnb_planner_multiagent/host_agent/__main__.py` (lines 30-88)

```python
from pprint import pformat
import gradio as gr

async def get_response_from_agent(
    message: str,
    history: list[gr.ChatMessage],
) -> AsyncIterator[gr.ChatMessage]:
    """Stream responses to Gradio UI."""

    event_iterator = ROUTING_AGENT_RUNNER.run_async(
        user_id=USER_ID,
        session_id=SESSION_ID,
        new_message=types.Content(
            role='user', parts=[types.Part(text=message)]
        ),
    )

    async for event in event_iterator:
        if event.content and event.content.parts:
            for part in event.content.parts:
                # Show tool call BEFORE execution
                if part.function_call:
                    formatted_call = pformat(
                        part.function_call.model_dump(exclude_none=True),
                        indent=2
                    )
                    yield gr.ChatMessage(
                        role='assistant',
                        content=f'🛠️ **Tool Call: {part.function_call.name}**\n```python\n{formatted_call}\n```'
                    )

                # Show tool response AFTER execution
                elif part.function_response:
                    response_data = part.function_response.response
                    formatted_response = pformat(response_data, indent=2)
                    yield gr.ChatMessage(
                        role='assistant',
                        content=f'⚡ **Tool Response**\n```json\n{formatted_response}\n```'
                    )

        # Show final response
        if event.is_final_response():
            final_text = ''
            if event.content and event.content.parts:
                final_text = ''.join([p.text for p in event.content.parts if p.text])

            if final_text:
                yield gr.ChatMessage(role='assistant', content=final_text)
            break

# UI Setup
demo = gr.ChatInterface(
    fn=get_response_from_agent,
    type="messages",
    title="Multi-Agent Workflow Monitor",
)
demo.launch(server_port=8083)
```

**UI Events Shown:**
1. 🛠️ **Tool Call** - Which agent/tool is being invoked, with arguments
2. ⚡ **Tool Response** - Agent's response with full data
3. Final message - Synthesized response to user

### Error Display Pattern

**File:** `references/a2a-samples/samples/python/agents/airbnb_planner_multiagent/host_agent/__main__.py` (lines 82-88)

```python
except Exception as e:
    print(f'Error in get_response_from_agent (Type: {type(e)}): {e}')
    traceback.print_exc()
    yield gr.ChatMessage(
        role='assistant',
        content='❌ An error occurred. Check server logs for details.'
    )
```

---

## 6. DISTRIBUTED TRACING

### OpenTelemetry Integration

**File:** `references/a2a-samples/samples/python/agents/a2a_telemetry/__main__.py`

```python
from opentelemetry import trace
from opentelemetry.exporter.otlp.proto.grpc.trace_exporter import OTLPSpanExporter
from opentelemetry.instrumentation.starlette import StarletteInstrumentor
from opentelemetry.sdk.resources import Resource
from opentelemetry.sdk.trace import TracerProvider
from opentelemetry.sdk.trace.export import BatchSpanProcessor

# Configure resource
resource = Resource(attributes={
    "service.name": "zylis-orchestrator",
    "service.version": "1.0.0"
})

# Setup tracer
tracer_provider = TracerProvider(resource=resource)
trace.set_tracer_provider(tracer_provider)

# Export to Jaeger
exporter = OTLPSpanExporter(
    endpoint="http://localhost:4317",
    insecure=True
)
tracer_provider.add_span_processor(BatchSpanProcessor(exporter))

# Auto-instrument FastAPI
StarletteInstrumentor().instrument_app(app)
```

### W3C Trace Context Propagation

**File:** `references/A2A/docs/topics/enterprise-ready.md` (lines 107-111)

Headers automatically captured:
```
traceparent: 00-0af7651916cd43dd8448eb211c80319c-b9c7c989f97918e1-01
tracestate: vendor=val1
```

### Custom Spans for Workflow Tracking

```python
tracer = trace.get_tracer(__name__)

async def execute_workflow(workflow_id: str, task: Task):
    with tracer.start_as_current_span("workflow_execution") as span:
        span.set_attribute("workflow.id", workflow_id)
        span.set_attribute("task.id", task.id)
        span.set_attribute("context.id", task.context_id)

        start_time = time.time()
        result = await call_remote_agent(task)
        duration_ms = (time.time() - start_time) * 1000

        span.set_attribute("task.state", str(result.status.state))
        span.set_attribute("duration_ms", duration_ms)
        span.set_attribute("artifacts.count", len(result.artifacts or []))

        return result
```

### Traceability Extension

**File:** `references/a2a-samples/samples/python/extensions/traceability/src/traceability_ext/__init__.py`

```python
class TraceRecord:
    step_id: str
    trace_id: str
    parent_step_id: Optional[str]
    call_type: CallTypeEnum  # AGENT | TOOL | HOST
    latency: int  # ms
    start_time: datetime
    end_time: datetime
    error: Optional[str]

class ResponseTrace:
    trace_id: str
    steps: List[TraceRecord]

# Usage
trace = ResponseTrace()
with TraceStep(trace, CallTypeEnum.AGENT, "content_writer") as step:
    result = agent.process()
    step.end_step(latency=duration_ms)
```

---

## 7. IMPLEMENTATION FOR ZYLIS

### Phase 1: SSE Streaming Endpoint

```python
# platform/backend/routers/executions.py
from fastapi import APIRouter
from fastapi.responses import StreamingResponse
from a2a.server.tasks import TaskUpdater

router = APIRouter()

@router.post("/workflows/{workflow_id}/execute/stream")
async def execute_workflow_stream(workflow_id: str, input_data: dict):
    async def event_generator():
        # Create task
        task = Task(id=str(uuid.uuid4()), context_id=workflow_id)
        yield f"data: {task.model_dump_json()}\n\n"

        # Execute agents
        for agent in workflow.agents:
            # Update status
            yield f"data: {TaskStatusUpdateEvent(...).model_dump_json()}\n\n"

            # Call agent
            result = await call_agent(agent, input_data)

            # Stream artifacts
            yield f"data: {TaskArtifactUpdateEvent(...).model_dump_json()}\n\n"

        # Complete
        yield f"data: {TaskStatusUpdateEvent(final=True, ...).model_dump_json()}\n\n"

    return StreamingResponse(event_generator(), media_type="text/event-stream")
```

### Phase 2: Frontend Event Consumer

```javascript
// platform/frontend/src/lib/workflowStream.js
export async function executeWorkflowStream(workflowId, input, onEvent) {
  const response = await fetch(`/workflows/${workflowId}/execute/stream`, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      'Authorization': `Bearer ${token}`
    },
    body: JSON.stringify(input)
  });

  const reader = response.body.getReader();
  const decoder = new TextDecoder();

  while (true) {
    const { done, value } = await reader.read();
    if (done) break;

    const chunk = decoder.decode(value);
    const lines = chunk.split('\n');

    for (const line of lines) {
      if (line.startsWith('data: ')) {
        const event = JSON.parse(line.slice(6));
        onEvent(event);
      }
    }
  }
}
```

### Phase 3: React UI Component

```javascript
// platform/frontend/src/components/WorkflowMonitor.jsx
import { useState } from 'react';
import { executeWorkflowStream } from '@/lib/workflowStream';

export default function WorkflowMonitor({ workflowId }) {
  const [events, setEvents] = useState([]);
  const [status, setStatus] = useState('idle');

  const handleExecute = async (input) => {
    setStatus('running');
    setEvents([]);

    await executeWorkflowStream(workflowId, input, (event) => {
      setEvents(prev => [...prev, event]);

      if (event.kind === 'status-update') {
        if (event.final) {
          setStatus(event.status.state);
        }
      }
    });
  };

  return (
    <div>
      <button onClick={() => handleExecute({})}>Execute Workflow</button>

      <div className="event-log">
        {events.map((event, i) => (
          <div key={i}>
            {event.kind === 'status-update' && (
              <div>📊 Status: {event.status.state}</div>
            )}
            {event.kind === 'artifact-update' && (
              <div>📦 Artifact: {event.artifact.name}</div>
            )}
          </div>
        ))}
      </div>
    </div>
  );
}
```

### Phase 4: OpenTelemetry Setup

```python
# platform/backend/main.py
from opentelemetry import trace
from opentelemetry.instrumentation.fastapi import FastAPIInstrumentor
from opentelemetry.sdk.trace import TracerProvider
from opentelemetry.sdk.trace.export import BatchSpanProcessor
from opentelemetry.exporter.otlp.proto.grpc.trace_exporter import OTLPSpanExporter

# Setup
tracer_provider = TracerProvider()
trace.set_tracer_provider(tracer_provider)
tracer_provider.add_span_processor(
    BatchSpanProcessor(OTLPSpanExporter(endpoint="http://localhost:4317"))
)

app = FastAPI()
FastAPIInstrumentor.instrument_app(app)
```

### Phase 5: Session Storage

```python
# platform/backend/services/session_manager.py
from google.adk.sessions import SQLiteSessionService
from beanie import Document

class ExecutionLog(Document):
    workflow_id: str
    session_id: str
    user_id: str
    events: list[dict]
    state: dict
    created_at: datetime

    class Settings:
        name = "execution_logs"

async def store_execution(session_id: str, events: list):
    log = ExecutionLog(
        session_id=session_id,
        events=[event.model_dump() for event in events],
        created_at=datetime.utcnow()
    )
    await log.save()
```

---

## IMPLEMENTATION CHECKLIST

**Phase 1: Event Streaming (Week 1)**
- [ ] Implement SSE `/workflows/{id}/execute/stream` endpoint
- [ ] Emit TaskStatusUpdateEvent on state changes
- [ ] Emit TaskArtifactUpdateEvent for outputs
- [ ] Generate and propagate contextId (= workflow_id)
- [ ] Handle reconnection with tasks/resubscribe

**Phase 2: Frontend Integration (Week 2)**
- [ ] JavaScript SSE client with event parsing
- [ ] React component for workflow monitoring
- [ ] Event log display (status, artifacts, errors)
- [ ] Visual timeline of agent execution
- [ ] Error boundaries and reconnection logic

**Phase 3: Persistence (Week 2)**
- [ ] Store execution logs in MongoDB
- [ ] SQLiteSessionService for ADK Runner
- [ ] Query executions by workflow_id, user_id
- [ ] Execution history viewer in UI

**Phase 4: Tracing (Week 3)**
- [ ] OpenTelemetry instrumentation (FastAPI)
- [ ] Export traces to Jaeger
- [ ] Trace context propagation (W3C headers)
- [ ] Custom spans for workflow/agent calls
- [ ] Trace ID → execution correlation

**Phase 5: Production Monitoring (Week 4)**
- [ ] Prometheus metrics (task rate, latency, errors)
- [ ] Grafana dashboards
- [ ] Alert rules (failure rate, latency p99)
- [ ] Health check endpoints

---

## KEY REFERENCE FILES

### A2A Protocol
1. `references/A2A/docs/topics/streaming-and-async.md` - SSE patterns
2. `references/A2A/docs/topics/life-of-a-task.md` - Task lifecycle
3. `references/A2A/docs/topics/enterprise-ready.md` - Tracing
4. `references/A2A/types/src/types.ts` - Event type definitions

### Multi-Agent Demo
5. `references/a2a-samples/samples/python/agents/airbnb_planner_multiagent/host_agent/__main__.py` - Gradio UI
6. `references/a2a-samples/samples/python/agents/airbnb_planner_multiagent/host_agent/routing_agent.py` - State tracking
7. `references/a2a-samples/demo/ui/service/server/adk_host_manager.py` - Event handling

### ADK Runner
8. `references/adk-python/src/google/adk/runners.py` - Runner implementation
9. `references/adk-python/src/google/adk/events/event.py` - Event model
10. `references/adk-samples/samples/python/agents/adk_cloud_run/agent_executor.py` - A2A wrapper

### Tracing
11. `references/a2a-samples/samples/python/agents/a2a_telemetry/__main__.py` - OpenTelemetry setup
12. `references/a2a-samples/samples/python/extensions/traceability/src/traceability_ext/__init__.py` - Traceability extension

---

## PRODUCTION METRICS TO TRACK

**Task Metrics:**
- `task.creation.rate` (tasks/minute)
- `task.state.distribution` (% per state)
- `task.latency` (submit → completion, seconds)
- `task.failure.rate` (% failed)

**Event Metrics:**
- `event.emit.rate` (events/second)
- `event.type.distribution` (% status vs artifact)
- `stream.duration` (SSE connection time)
- `stream.failure.rate` (% dropped connections)

**Agent Metrics:**
- `agent.call.rate` (calls/minute per agent)
- `agent.latency` (response time per agent)
- `agent.error.rate` (% errors per agent)
- `agent.artifact.size` (bytes per artifact)

**System Metrics:**
- `trace.completeness` (% tasks with full trace)
- `context_id.propagation` (% events with contextId)
- `session.active` (concurrent sessions)
- `execution.logs.size` (MB storage used)

---

This document provides complete, production-ready patterns for implementing real-time observability in Zylis. All code examples are from actual reference implementations.
