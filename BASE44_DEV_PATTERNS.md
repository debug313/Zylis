# BASE44 Development Patterns for Zylis: Live Preview & Real-Time Logs

## Overview

Zylis implements base44 patterns for:
1. **Live Preview** - Generated UI loads dynamically via React.lazy()
2. **Hot Reload** - Vite HMR auto-updates when UI files change
3. **Real-Time Logs** - Agent logs poll every 500ms during execution
4. **Error Boundaries** - Catch and display generation errors
5. **Tabbed Interface** - Separate tabs for UI, Agents, Executions, Settings

All examples extracted from `/c/Users/chanc/Documents/Zylis/PLAN.md`

---

## 1. Vite Configuration (Development Server Setup)

**File:** `platform/frontend/vite.config.js`

**PLAN.md Location:** Line 189

Key aliases:
- `@/` points to `src/`
- `@generated/` points to `../../generated/`

Hot reload enabled for instant UI updates.

---

## 2. Dynamic UI Loading (CRITICAL PATTERN)

**File:** `platform/frontend/src/pages/WorkflowDetail.jsx`

**PLAN.md Location:** Lines 845-890

```javascript
const WorkflowUI = useMemo(() => {
  return lazy(() => import(`@generated/workflows/${id}/ui/WorkflowUI`))
}, [id])

<Suspense fallback={<Skeleton />}>
  <WorkflowUI />
</Suspense>
```

This loads generated component dynamically from `generated/workflows/{id}/ui/WorkflowUI.jsx`

**Why This Works:**
- Template literal in import path allows dynamic loading
- Each workflow gets own code chunk
- Suspense shows skeleton while loading
- Vite HMR re-imports when file changes

---

## 3. ZylisSDK with Logs API

**File:** `platform/frontend/src/lib/zylisClient.js`

**PLAN.md Location:** Lines 720-755

Critical method:
```javascript
agents = {
  logs: (id) => this.get(`/agents/{id}/logs`)
}
```

Used by:
```javascript
const { data: logs } = useQuery({
  queryKey: ['agent-logs', agentId],
  queryFn: () => zylis.agents.logs(agentId),
  refetchInterval: isRunning ? 500 : false
})
```

---

## 4. Real-Time Logs Display

Terminal-style component polling every 500ms:
- Black background, green/red/yellow text
- Monospace font for readability
- Auto-scroll to bottom
- Color by level (error=red, warn=yellow)

---

## 5. Execution History with Expandable Logs

**PLAN.md Location:** Line 888

Each execution shows:
- Status badge (running, completed, failed)
- Timestamp
- Expandable logs section
- Polls execution list every 5s

---

## 6. Backend Logs Endpoint

**File:** `platform/backend/api/routes/agents.py`

```
GET /agents/{id}/logs
```

Returns:
```
{
  "logs": [
    { "timestamp": "2024-11-10T12:00:00Z", "level": "info", "message": "..." }
  ]
}
```

Multi-tenancy: Verify user owns the workflow.

Execution model stores logs:
```python
logs: List[Dict] = [
  { timestamp, level, message },
  ...
]
```

---

## 7. Complete Flow

1. User generates workflow
2. UI written to `generated/workflows/{id}/ui/WorkflowUI.jsx`
3. Vite detects change, HMR triggers
4. lazy() re-imports fresh component
5. User sees UI immediately
6. User clicks "Execute"
7. Backend runs agent, captures logs
8. Frontend polls every 500ms
9. Logs appear in real-time
10. Agent completes, returns artifacts
11. Frontend refetch() updates entities
12. New data appears in UI

---

## Key Files from PLAN.md

- **Line 189:** vite.config.js path aliases
- **Lines 720-755:** ZylisClient implementation with agents.logs()
- **Lines 845-890:** WorkflowDetail with lazy() and tabs
- **Line 743:** logs API method
- **Lines 564-592:** Generated UI template
- **Line 622:** Streaming execution pattern
- **Line 859:** Dynamic import syntax
- **Line 878:** Suspense fallback

---

## Implementation Priorities

1. Setup Vite with `@generated/` alias
2. Create WorkflowDetail with lazy() + Suspense
3. Add GET /agents/{id}/logs endpoint
4. Create AgentLogs component with 500ms polling
5. Create ExecutionHistory with expandable logs
6. Add error boundary around generated UI
7. Test hot reload on UI file changes

