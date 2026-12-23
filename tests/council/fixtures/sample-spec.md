---
type: feat
class: Normal
surfaces: [api, docs]
breaking: false
what-hash:
approved-by:
approved-commit:
atlas-rounds: 0
---

# Spec: Widget count endpoint

- **Date:** 2026-11-02
- **Author:** fixture

## What & why

Add `GET /api/widgets/count`. It returns the number of widgets as JSON.
Operators need the count without a full list.

## Scope

- In scope: the route, its test, and one line in `docs/guide.md`.
- Out of scope: pagination of the widget list.

## Acceptance criteria (this is "done")

- [ ] `GET /api/widgets/count` returns `{"count": <n>}` with status 200.
- [ ] With no widgets, the count is 0.
- [ ] The route has a test.

## Example

```
## Implementation plan
This heading is inside a code fence. It is not a boundary.
```

Text after the fence is still in the WHAT range.

## Risks & edge cases

| Risk | Mitigation |
| --- | --- |
| The widget table is large. | Use `COUNT(*)`, not a full read. |

## Implementation plan

1. Add the route in `src/api/widgets.js`.
2. Add the test in `tests/widgets.test.js`.

## Council status
- [x] 1 branch
- [ ] 2 spec
