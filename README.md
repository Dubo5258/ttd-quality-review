# TDD Quality Review — Claude Code Skill

[![Languages](https://img.shields.io/badge/languages-Python%20%7C%20Java%20%7C%20TypeScript%20%7C%20JavaScript-blue)]()

A Claude Code skill that enforces **Test-Driven Development (TDD) vertical iteration** and embeds **code quality review** into every code change. It transforms senion-engineer best practices into the LLM's default workflow — write a failing test first, do the minimum to pass, then review and refactor under the safety net of passing tests.

---

## The Problem It Solves

LLMs writing code share three common failure modes:

| Anti-Pattern | What Happens | The Cost |
|---|---|---|
| **Horizontal Development** | Writes all implementation first, tests last (if at all) | If the design is wrong, *everything* is wasted |
| **No Verification** | Ships code without ever running tests or lint | Undetected regressions, style drift, type errors |
| **No Review Habit** | Never checks for security, performance, or maintainability issues | Vulnerabilities, N+1 queries, unreadable code pile up silently |

This skill embeds the discipline of a **senior engineer's inner voice** into every interaction: *"Where is the test?"* before writing implementation, *"Did it pass?"* before shipping, *"Is it secure/performant/clean?"* before submitting.

---

## Core Workflow: RED → GREEN → REFACTOR

```
┌──────────┐   test fails   ┌──────────┐   test passes   ┌────────────┐
│   RED    │ ──────────────→ │  GREEN   │ ──────────────→ │  REFACTOR  │
│ Write a  │                 │ Minimal  │                  │  Optimize  │
│ failing  │                 │ impl to  │                  │  & review  │
│ test     │                 │ pass     │                  │            │
└──────────┘                 └──────────┘                  └────────────┘
      ↑                                                        │
      │                 All tests pass + Review clean          │
      └────────────────────────────────────────────────────────┘
```

Every feature, bug fix, or refactoring goes through this loop **one behavior at a time** — never batch multiple changes into a single cycle.

### What the Skill Enforces

- **Write exactly one failing test per cycle** — prove it fails for the right reason before implementing
- **Minimal implementation** — only enough code to make the test pass (YAGNI)
- **Refactor under test protection** — improve naming, extract helpers, eliminate duplication
- **Run the full verification suite** after every cycle — tests, lint, formatter, type checker
- **Embedded code review** — scan for security issues, performance anti-patterns, and maintainability problems

---

## Tech Stack Coverage

| Language | Test Framework | Lint / Format | Type Check | Build Tool |
|---|---|---|---|---|
| **Python** | pytest / unittest | black + flake8 (or ruff) | mypy | pip / poetry |
| **Java** | JUnit 5 | checkstyle | — | Maven / Gradle |
| **TypeScript** | jest / vitest | eslint + prettier | tsc --noEmit | npm / yarn / pnpm |
| **JavaScript** | jest / vitest | eslint + prettier | — | npm / yarn / pnpm |

Project type is auto-detected from `pom.xml`, `package.json`, `pyproject.toml`, etc.

---

## Review Dimensions

The skill embeds code review into the **REFACTOR** phase, checking four priority levels:

| Priority | Category | Examples |
|---|---|---|
| **CRITICAL** | Security | SQL injection, XSS, hardcoded credentials, command injection, path traversal |
| **HIGH** | Performance | N+1 queries, resource leaks, missing pagination, sync I/O blocking |
| **MEDIUM** | Maintainability | Functions >50 lines, vague naming, duplicate code, deep nesting |
| **FYI** | Informational | Comment suggestions, optional style improvements |

Each finding is reported with: severity level, file path + line number, description of the problem, and actionable fix suggestions.

---

## What's Inside

```
tdd-quality-review/
├── SKILL.md                          # Main skill definition & workflow rules
├── README.md                         # This file
├── references/
│   ├── review-checklist.md           # Comprehensive review checklist by language
│   └── anti-patterns.md              # 10 common TDD cheating patterns & countermeasures
└── scripts/
    └── run-tests.sh                  # Auto-detect project type → run tests + lint + format + type check
```

### Key Documents

- **`SKILL.md`** — The complete skill specification: RED→GREEN→REFACTOR discipline, verification requirements, review output format, project detection logic, and a full example interaction.
- **`references/review-checklist.md`** — A 170+ item review checklist organized by language (Python, Java, TypeScript/JavaScript specific sections) plus a top-10 quick-scan list for every commit.
- **`references/anti-patterns.md`** — Deep dives into the 10 most common ways LLMs (and humans) rationalize skipping TDD steps, with concrete counter-arguments and correct approaches.

### Verification Script

`scripts/run-tests.sh` auto-detects the project language and runs a full quality gate:

- **Python**: pytest → black --check → flake8/ruff → mypy
- **Java**: mvn test → checkstyle → spotbugs
- **TypeScript/JavaScript**: jest/vitest → eslint → prettier --check → tsc --noEmit

---

## Custom Configuration

Drop a `.tdd-quality.json` in your project root to override defaults:

```json
{
  "test_command": "pytest --tb=short -v",
  "lint_command": "flake8 src/",
  "format_check_command": "black --check src/",
  "type_check_command": "mypy src/",
  "skip_lint": false,
  "skip_type_check": false,
  "review_focus": ["security", "performance"],
  "max_function_lines": 40,
  "language": "auto"
}
```

---

## Relationship to Other Skills

If you also use the **`test-driven-development`** skill:
- `test-driven-development` focuses on **pure TDD discipline** (language-agnostic modular development)
- `tdd-quality-review` extends that with **language-aware auto-verification** and **embedded code review checklists**

The two are complementary, not conflicting. This skill builds on the TDD discipline framework and adds verification + review capabilities.

---

## Trigger Conditions

This skill activates automatically when the user requests:
- Writing or modifying code
- Implementing features
- Fixing bugs
- Refactoring
- Code review
- Adding tests

It does **not** wait for the user to explicitly say "use TDD" or "review my code" — any code-related request is a trigger.
