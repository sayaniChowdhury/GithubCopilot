---
description: "Use when working in the budget-planner Salesforce DX project (Apex, LWC, metadata, validation rules, permission sets, and tests). Enforces minimal, convention-preserving edits and reliable local verification commands."
applyTo: "budget-planner/**"
---

# Budget Planner Project Instructions

- Keep changes scoped to the budget-planner project unless the prompt explicitly asks for cross-project updates.
- Follow Salesforce DX structure and naming conventions under force-app/main/default.
- Preserve metadata pairings (for example, *.cls with *.cls-meta.xml and LWC bundle file consistency).
- Prefer minimal, targeted edits; do not reformat or refactor unrelated files.
- For Apex logic changes, keep code bulk-safe and avoid SOQL or DML in loops.
- When an Apex class or trigger behavior changes, update or add matching Apex tests.
- When object, field, or validation metadata changes, preserve existing API names unless renaming is explicitly requested.
- For LWC JavaScript linting in this repo, prefer: npx eslint force-app/main/default/lwc/**/*.js
- For LWC Jest in this repo (including no-test scenarios), prefer: npx sfdx-lwc-jest -- --runInBand --passWithNoTests
- In implementation summaries, report what was changed, what was validated, and any unrun checks.