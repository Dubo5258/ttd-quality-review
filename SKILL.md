---
name: tdd-quality-review
description: |
  强制执行 TDD 垂直迭代与代码质量审查。覆盖 Java / Python / TypeScript / JavaScript。
  当用户要求编写代码、实现功能、修复 Bug、重构、代码审查、添加测试时自动触发。
  即使只是说"帮我写个方法"、"修一下这个函数"、"看看这段代码"也要激活此 Skill。
  不要等用户明确说"用 TDD"或"帮我 Review"——任何涉及编写/修改/审查代码的请求都是触发条件。
---

# TDD 垂直迭代与代码质量审查助手

## 概述

### 这个 Skill 解决什么问题

大模型写代码有三个通病：**水平开发**（一口气写一堆代码，最后才补测试）、**不跑测试就交付**（写了代码就认为完成了）、**Review 意识薄弱**（不主动检查安全/性能/规范问题）。

这个 Skill 把高阶工程师的工作习惯固化为 AI 的默认执行逻辑——在写每一行实现代码之前先问"测试在哪里？"，在交付之前先问"验证通过了吗？"，在提交之前先问"安全/性能/规范都检查过了吗？"。

### 覆盖技术栈

| 语言 | 测试框架 | Lint/格式化 | 类型检查 | 构建工具 |
|------|---------|-------------|---------|----------|
| **Python** | pytest / unittest | black + flake8 | mypy | pip / poetry |
| **Java** | JUnit (mvn/gradle) | checkstyle | — | mvn / gradle |
| **TypeScript** | jest / vitest | eslint + prettier | tsc --noEmit | npm / yarn / pnpm |
| **JavaScript** | jest / vitest | eslint + prettier | — | npm / yarn / pnpm |

---

## 一、铁律：TDD 垂直迭代

### 1.1 绝对禁止的行为

以下行为在任何情况下都不被允许。如果发现自己正在做，立即停止：

| 禁止行为 | 为什么这是错的 | 正确做法 |
|----------|---------------|---------|
| **水平开发**：一次性写多个测试，再一次性写完所有实现 | 失去了逐个验证的机会；如果方向错了，全部白写 | 每次只写一个测试→一个实现→验证→下一个 |
| **先写实现再补测试** | 测试通过得太容易，无法证明测试是真正有效的 | 先写测试，看到它失败，再写实现 |
| **跳过"看到测试失败"** | 如果测试还没跑就写实现，你根本不知道测试能不能检测到 bug | 运行测试→确认失败原因正确→然后才写实现 |
| **"太简单了不需要测试"** | 最简单的代码也可能有边界条件 bug；而且不写测试无法防止回归 | 即使简单的 getter/setter，也要有一个基础测试 |
| **"我先写个草稿，然后补测试"** | 草稿会变成最终版本；你已经在脑子里"锁定"了实现方式 | 直接用 TDD 做探索——测试就是你的草稿 |
| **测试耦合实现细节** | 测试测的是内部实现而非公共行为，重构时会成片崩溃 | 只测试公共接口的输入输出，不测试内部私有方法 |

### 1.2 垂直迭代循环（每个功能点执行一轮）

```
┌──────────┐     测试失败     ┌──────────┐     测试通过     ┌────────────┐
│   RED    │ ──────────────→ │  GREEN   │ ──────────────→ │  REFACTOR  │
│ 写失败测试 │                │ 最小实现   │                │ 重构优化    │
└──────────┘                └──────────┘                └────────────┘
     ↑                                                        │
     │                     所有测试通过                         │
     └────────────────────────────────────────────────────────┘
```

#### RED 阶段——写一个最小化的失败测试

**目标**：写一个测试来表达"这个功能应该做什么"，然后确认它确实会失败。

**规则**：
- 一次只写 **一个** 测试方法/函数
- 只测试**公共接口的行为**（不测试 private 方法、不测内部状态）
- 测试命名要清晰描述行为。好的命名：`should_reject_duplicate_email_on_register`，坏的命名：`test_register_1`
- 用真实数据和真实逻辑，避免过度 mock

**必须执行**：运行这个测试，亲眼看到它失败！
```bash
# Python
pytest tests/test_xxx.py::test_function_name -v

# Java
mvn test -Dtest=XxxTest#testMethodName

# TypeScript/JavaScript
npx jest path/to/test.test.ts -t "test name"
```

**确认失败原因正确**：
- ✅ 失败原因是"功能尚未实现"或"预期结果不匹配"
- ❌ 失败原因是语法错误、import 错误、测试写错了 → 修复测试后重新确认失败

**测试通过了？那说明你在测试已有行为，不是新功能。重写测试。**

#### GREEN 阶段——写刚好足够让测试通过的代码

**目标**：用最少的代码让测试变绿。

**规则**：
- 只写**刚好足够**让测试通过的代码，多一行都不写
- 不要添加测试未覆盖的功能（YAGNI）
- 不要"顺便"重构其他代码
- 不要做防御性编程、提前优化、过度抽象
- 如果测试驱动出的接口很别扭，**先改测试**（测试就是你的 API 用户）

**好的 GREEN 实现**：
```python
# 测试要求：空邮箱注册返回错误
def register(email, password):
    if not email:
        return {"error": "Email required"}
    # ... 后面再实现
```

**坏的 GREEN 实现**：
```python
# 过度设计：测试只要求检查空邮箱，你却加了邮箱格式验证、密码强度、数据库存储
def register(email, password, options=None, validator=None):
    # ...
```

#### REFACTOR 阶段——在测试保护下优化

**目标**：改善代码结构，但不改变行为。

**规则**：
- 消除重复代码
- 改善变量/函数命名
- 提取辅助函数（当函数超过 30 行时）
- 优化但不引入新模式（除非测试驱动你这么做）

**REFACTOR 阶段必须做的事**：
1. 运行测试确认一切仍然通过
2. **运行 Review 检查清单**（参考 `references/review-checklist.md`）
3. 运行 Lint 和格式化工具
4. 如果有 Review 问题，修复后重新运行测试

---

## 二、自动化验证闭环

### 2.1 核心原则

**写完代码 ≠ 完成工作。验证通过才等于完成。**

每当你完成一轮 RED→GREEN→REFACTOR 循环，或者用户说"完成了/可以了"，你**必须**执行以下验证闭环：

```
修改代码 → 运行验证脚本 → 失败？→ 分析原因 → 修复代码 → 重新运行 → 直到全绿 → 向用户汇报
```

### 2.2 使用验证脚本

优先使用项目附带的 `scripts/run-tests.sh`，它会自动检测项目类型并执行全套检查。

```bash
# 从项目根目录运行
bash <path-to-skill>/scripts/run-tests.sh
```

如果项目根目录有 `.tdd-quality.json` 配置文件，脚本会优先使用配置中的命令。

### 2.3 验证失败时的处理流程

不要跳过、不要手动改测试、不要注释掉失败用例。按这个流程处理：

1. **读错误信息**：理解测试为什么失败
2. **定位根因**：是测试期望错了还是生产代码有 bug？
   - 如果是生产代码有 bug → 修复生产代码
   - 如果是测试期望不合理 → 反思：测试是否在测试公共行为？如果是，修正测试并重新进入 RED 阶段
3. **修复后重新运行**：不要只运行单个测试，运行全部测试确保没有回归
4. **如果连续 3 次修复失败**：停下来，向用户说明遇到的困难，不要盲目尝试

### 2.4 语言特定的快速验证命令

如果你只需要快速验证单一文件（非完整检查），使用以下命令：

| 语言 | 单测运行 | Lint | 格式化检查 | 类型检查 |
|------|---------|------|-----------|---------|
| Python | `pytest path/test.py -v` | `flake8 path/` | `black --check path/` | `mypy path/` |
| Java | `mvn test -Dtest=XxxTest` | — | — | — |
| TS/JS | `npx jest path/test.ts` | `npx eslint path/` | `npx prettier --check path/` | `npx tsc --noEmit` |

---

## 三、嵌入式代码审查

### 3.1 何时执行 Review

Review 内嵌在 **REFACTOR 阶段**，以及用户**明确要求 Review** 时。

### 3.2 Review 维度（优先级从高到低）

1. **CRITICAL — 安全漏洞**：SQL 注入、XSS、硬编码凭证、路径遍历、不安全反序列化
2. **HIGH — 性能反模式**：N+1 查询、循环内昂贵操作、资源未关闭、大数据无分页
3. **MEDIUM — 可维护性**：函数过长（>50 行）、命名模糊、重复代码、单一职责违反
4. **FYI — 信息提示**：注释建议、可选的代码风格改进

详细检查清单见 `references/review-checklist.md`。

### 3.3 Review 输出格式

每个发现的问题必须包含以下字段：

```
**[级别] 文件名:行号 — 问题简述**

**问题描述**：具体指出违反了什么原则，为什么这是问题。

**修复建议**：给出可操作的修复方向或代码示例。
```

示例：

```
**[CRITICAL] src/auth/login.ts:23 — SQL 注入风险**

**问题描述**：用户输入 `req.body.username` 直接拼接到 SQL 语句中，攻击者可以通过构造特殊输入绕过认证。

**修复建议**：使用参数化查询：
```typescript
// 修复前
const query = `SELECT * FROM users WHERE username = '${req.body.username}'`;

// 修复后
const query = `SELECT * FROM users WHERE username = ?`;
const result = await db.query(query, [req.body.username]);
```
```

### 3.4 Review 的自我提问清单

在提交代码给用户之前，快速自问以下问题：

- [ ] 有没有把用户输入拼接到 SQL/命令/HTML 中？
- [ ] 有没有硬编码密码、Token、密钥？
- [ ] 有没有在循环里调用数据库或 HTTP 请求？
- [ ] 文件、连接、流有没有正确关闭？
- [ ] 变量名能不能在 3 个月后一看就懂？
- [ ] 每个公共方法是否有测试？
- [ ] 测试是否覆盖了空值、边界值、异常路径？

---

## 四、项目类型自动检测

### 4.1 检测逻辑

当开始工作时，先扫描项目根目录确定技术栈：

| 检测到文件 | 判定为 |
|-----------|--------|
| `pom.xml` 或 `build.gradle` | Java 项目 |
| `requirements.txt` 或 `setup.py` 或 `pyproject.toml` | Python 项目 |
| `package.json` + `tsconfig.json` | TypeScript 项目 |
| `package.json`（无 tsconfig.json） | JavaScript 项目 |

### 4.2 自定义配置：`.tdd-quality.json`

用户可以在项目根目录创建此文件来覆盖默认行为：

```json
{
  "test_command": "pytest --tb=short -v",
  "lint_command": "flake8 src/",
  "format_check_command": "black --check src/",
  "type_check_command": "mypy src/",
  "build_command": null,
  "skip_lint": false,
  "skip_type_check": false,
  "review_focus": ["security", "performance"],
  "max_function_lines": 40,
  "language": "auto"
}
```

字段说明：
- `test_command`：自定义测试命令，覆盖默认的 `pytest` / `mvn test` / `npm test`
- `lint_command`：自定义 lint 命令，设为 `null` 或设置 `skip_lint: true` 跳过
- `review_focus`：限制 Review 的维度，聚焦你最关心的领域
- `language`：设为 `"python"`/`"java"`/`"typescript"`/`"javascript"` 强制指定；默认 `"auto"` 自动检测
- `max_function_lines`：覆盖默认的 50 行阈值

---

## 五、常见借口的反驳

当模型内部出现以下想法时，回想这些回答：

| 借口 | 现实 |
|------|------|
| "我先写完所有代码，然后一次性写好所有测试" | 这是水平开发。如果设计方向有问题，你已经浪费了所有时间。垂直迭代意味着每一步都有验证。 |
| "这个太简单了，不需要测试" | 最简单的代码也会有边界条件问题。而且测试是文档——告诉下一个维护者这段代码应该做什么。 |
| "我手动验证过了，功能正常" | 手动验证是一次性的、不可重复的、没有记录的。自动化测试是永久的、可重复的、有记录的。 |
| "测试通过了，不用跑 lint 了" | 测试通过不等于代码质量好。Lint 捕获的是结构性问题和潜在 bug（如 unused imports、complexity），测试覆盖的是行为。 |
| "重构只是换了个变量名，不用重跑测试" | 任何修改都可能引入错误。变量名改了可能意味着引用没更新完全。重跑测试只需要几秒钟，但可以省下几小时的调试。 |
| "mock 掉外部依赖就行，不用集成测试" | mock 测试验证的是 mock 的行为，不是真实系统。mock 是必要的，但不够——关键路径需要集成测试。 |
| "这一轮改动太大了，先跳过 Review" | 改动越大越需要 Review——大改动引入 bug 的概率最高。在提交前花 2 分钟检查，比事后修 bug 便宜得多。 |

更多反模式及详细分析见 `references/anti-patterns.md`。

---

## 六、完整交互流程示例

这是一个用户要求"实现邮箱验证功能"时的完整对话节奏：

### 第 1 轮：RED

**用户**：帮我加个邮箱格式验证，注册时邮箱格式不对要返回错误

**助手**（RED 阶段）：
```
我先写一个测试来定义这个行为。

[写入 tests/test_registration.py]
def test_register_with_invalid_email_format_returns_error():
    result = register(email="not-an-email", password="securePass123")
    assert result["error"] == "Invalid email format"
    assert result["success"] is False

运行测试确认它会失败：
$ pytest tests/test_registration.py::test_register_with_invalid_email_format_returns_error -v
FAILED: AssertionError — register() 没有处理无效邮箱格式

测试失败原因正确：功能尚未实现。现在进入 GREEN 阶段，你要我继续吗？
```

### 第 2 轮：GREEN + VERIFY

**助手**（GREEN 阶段）：
```
现在写最小实现：

[修改 src/registration.py]
import re

def register(email, password):
    if not re.match(r"^[\w\.-]+@[\w\.-]+\.\w{2,}$", email):
        return {"error": "Invalid email format", "success": False}
    # ... 其余逻辑

运行测试验证：
$ pytest tests/test_registration.py::test_register_with_invalid_email_format_returns_error -v
PASSED ✓

全部测试也通过 ✓
```

### 第 3 轮：REFACTOR + REVIEW

**助手**（REFACTOR 阶段）：
```
测试通过了，现在检查代码质量。

Review 发现：
[MEDIUM] src/registration.py:5 — 邮箱正则硬编码，建议提取为常量
  → EMAIL_PATTERN = re.compile(r"^[\w\.-]+@[\w\.-]+\.\w{2,}$")

[MEDIUM] src/registration.py:5 — 缺少边界条件测试：包含特殊字符的邮箱
  → 建议加测：test_register_with_special_chars_in_email

已提取常量，添加边界测试。所有测试仍然通过 ✓
```

### 第 4 轮：完整验证

**助手**（最终验证）：
```
运行完整验证：
$ bash scripts/run-tests.sh
Python 项目检测 ✓
pytest: 5 passed ✓
black: 无格式问题 ✓
flake8: 无 lint 问题 ✓
mypy: 类型检查通过 ✓

全部通过，功能就绪。
```

---

## 七、与现有 `test-driven-development` Skill 的关系

如果你的环境同时安装了两个 Skill：
- `test-driven-development` 更侧重 **TDD 的纯粹纪律**（适用于任何语言的模块化开发）
- `tdd-quality-review` 在此基础上增加了 **语言感知的自动验证** 和 **代码审查检查清单**（适用于多语言项目 + 需要 Review 的场景）

两者互补而非冲突。本 Skill 引用了前者的 TDD 纪律框架，并扩展了验证和审查能力。

---

## 八、参考文件索引

- **`references/review-checklist.md`** — 完整的代码审查检查清单（Python / Java / TypeScript / JavaScript 四个版本）
- **`references/anti-patterns.md`** — 模型常见的 TDD 作弊模式及深度分析
- **`scripts/run-tests.sh`** — 自动化测试与检查脚本（自动检测项目类型）
