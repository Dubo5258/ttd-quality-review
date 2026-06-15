#!/usr/bin/env bash
# =============================================================================
# TDD 自动化测试与代码检查脚本
# 支持: Python / Java / TypeScript / JavaScript 项目
# 自动检测项目类型并执行全套验证（测试 + Lint + 格式化 + 类型检查）
# =============================================================================

set -e  # 遇到错误立即退出

# 颜色输出
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

PASSED=0
FAILED=0

# 记录检查结果
check_passed() {
    echo -e "  ${GREEN}✓${NC} $1"
    PASSED=$((PASSED + 1))
}

check_failed() {
    echo -e "  ${RED}✗${NC} $1"
    FAILED=$((FAILED + 1))
}

check_skipped() {
    echo -e "  ${YELLOW}○${NC} $1 (未配置，已跳过)"
}

# 打印分隔线
print_header() {
    echo ""
    echo -e "${BLUE}════════════════════════════════════════════${NC}"
    echo -e "${BLUE}  $1${NC}"
    echo -e "${BLUE}════════════════════════════════════════════${NC}"
}

print_summary() {
    echo ""
    echo -e "${BLUE}════════════════════════════════════════════${NC}"
    TOTAL=$((PASSED + FAILED))
    echo -e "  检查完成: ${GREEN}${PASSED} 通过${NC}, ${RED}${FAILED} 失败${NC}, 共 ${TOTAL} 项"
    if [ $FAILED -eq 0 ]; then
        echo -e "  ${GREEN}所有检查通过！✅${NC}"
    else
        echo -e "  ${RED}存在 ${FAILED} 项失败，请修复后重试 ❌${NC}"
    fi
    echo -e "${BLUE}════════════════════════════════════════════${NC}"
}

# =============================================================================
# Python 项目检查
# =============================================================================
run_python_checks() {
    print_header "Python 项目检查"

    # 准备虚拟环境
    if [ ! -d "venv" ] && [ ! -d ".venv" ]; then
        echo "未找到虚拟环境，创建中..."
        python3 -m venv venv 2>/dev/null || python -m venv venv
    fi

    # 激活虚拟环境
    if [ -d "venv" ]; then
        source venv/bin/activate 2>/dev/null || source venv/Scripts/activate 2>/dev/null
    elif [ -d ".venv" ]; then
        source .venv/bin/activate 2>/dev/null || source .venv/Scripts/activate 2>/dev/null
    fi

    # 安装依赖
    if [ -f "requirements.txt" ]; then
        echo "安装依赖..."
        pip install -q -r requirements.txt 2>/dev/null
    fi

    # 1. 运行测试
    echo ""
    echo "--- 测试 ---"
    if command -v pytest &> /dev/null; then
        if pytest --tb=short -v 2>&1; then
            check_passed "pytest"
        else
            check_failed "pytest — 测试失败，请检查输出"
        fi
    elif command -v python &> /dev/null; then
        if python -m unittest discover -s tests -p "*_test.py" 2>&1 ||
           python -m unittest discover -s tests -p "test_*.py" 2>&1; then
            check_passed "unittest"
        else
            check_failed "unittest — 测试失败（也可能未找到测试文件）"
        fi
    else
        check_failed "未找到 pytest 或 unittest — 请安装测试框架"
    fi

    # 2. 代码格式化检查
    echo ""
    echo "--- 代码格式 ---"
    if command -v black &> /dev/null; then
        if black --check . 2>&1; then
            check_passed "black 格式检查"
        else
            check_failed "black — 格式不符合规范，运行 'black .' 自动修复"
        fi
    else
        check_skipped "black（未安装，安装命令: pip install black）"
    fi

    # 3. Lint 检查
    echo ""
    echo "--- Lint ---"
    if command -v flake8 &> /dev/null; then
        if flake8 . 2>&1; then
            check_passed "flake8"
        else
            check_failed "flake8 — 存在 lint 问题"
        fi
    elif command -v ruff &> /dev/null; then
        if ruff check . 2>&1; then
            check_passed "ruff"
        else
            check_failed "ruff — 存在 lint 问题"
        fi
    else
        check_skipped "flake8 / ruff（未安装，安装命令: pip install flake8）"
    fi

    # 4. 类型检查
    echo ""
    echo "--- 类型检查 ---"
    if command -v mypy &> /dev/null; then
        if mypy . 2>&1; then
            check_passed "mypy 类型检查"
        else
            check_failed "mypy — 存在类型问题"
        fi
    else
        check_skipped "mypy（未安装，安装命令: pip install mypy）"
    fi

    # 退出虚拟环境
    deactivate 2>/dev/null || true
}

# =============================================================================
# Java 项目检查
# =============================================================================
run_java_checks() {
    print_header "Java 项目检查"

    # 1. 运行测试
    echo ""
    echo "--- 测试 ---"
    if [ -f "pom.xml" ]; then
        echo "使用 Maven 运行测试..."
        if mvn test -q 2>&1; then
            check_passed "mvn test"
        else
            check_failed "mvn test — 测试失败，请检查输出"
        fi

        # Checkstyle
        echo ""
        echo "--- Lint ---"
        if grep -q "checkstyle" pom.xml 2>/dev/null; then
            if mvn checkstyle:check -q 2>&1; then
                check_passed "checkstyle"
            else
                check_failed "checkstyle — 存在代码风格问题"
            fi
        else
            check_skipped "checkstyle（未在 pom.xml 中配置）"
        fi

        # SpotBugs
        echo ""
        echo "--- 静态分析 ---"
        if grep -q "spotbugs" pom.xml 2>/dev/null; then
            if mvn spotbugs:check -q 2>&1; then
                check_passed "spotbugs"
            else
                check_failed "spotbugs — 存在潜在问题"
            fi
        else
            check_skipped "spotbugs（未在 pom.xml 中配置）"
        fi

    elif [ -f "build.gradle" ] || [ -f "build.gradle.kts" ]; then
        echo "使用 Gradle 运行测试..."
        if [ -f "gradlew" ]; then
            GRADLE_CMD="./gradlew"
        else
            GRADLE_CMD="gradle"
        fi
        if $GRADLE_CMD test -q 2>&1; then
            check_passed "gradle test"
        else
            check_failed "gradle test — 测试失败，请检查输出"
        fi
    fi
}

# =============================================================================
# Node.js / TypeScript / JavaScript 项目检查
# =============================================================================
run_node_checks() {
    print_header "Node.js / TypeScript 项目检查"

    # 检测包管理器
    if [ -f "pnpm-lock.yaml" ]; then
        PKG_MGR="pnpm"
    elif [ -f "yarn.lock" ]; then
        PKG_MGR="yarn"
    elif [ -f "bun.lockb" ]; then
        PKG_MGR="bun"
    else
        PKG_MGR="npm"
    fi

    echo "检测到包管理器: ${PKG_MGR}"

    # 安装依赖（如果 node_modules 不存在）
    if [ ! -d "node_modules" ]; then
        echo "安装依赖..."
        $PKG_MGR install --silent 2>/dev/null || $PKG_MGR install
    fi

    # 1. 运行测试
    echo ""
    echo "--- 测试 ---"

    # 检测测试框架
    TEST_CMD=""
    if grep -q '"jest"' package.json 2>/dev/null || [ -f "jest.config.js" ] || [ -f "jest.config.ts" ]; then
        TEST_CMD="npx jest"
    elif grep -q '"vitest"' package.json 2>/dev/null || [ -f "vitest.config.js" ] || [ -f "vitest.config.ts" ]; then
        TEST_CMD="npx vitest run"
    elif grep -q '"mocha"' package.json 2>/dev/null; then
        TEST_CMD="npx mocha"
    elif grep -q '"test"' package.json 2>/dev/null; then
        # 使用 package.json 中定义的 test 脚本
        if $PKG_MGR test 2>&1; then
            check_passed "$PKG_MGR test"
        else
            check_failed "$PKG_MGR test — 测试失败，请检查输出"
        fi
    fi

    if [ -n "$TEST_CMD" ]; then
        echo "运行: $TEST_CMD"
        if $TEST_CMD 2>&1; then
            check_passed "测试 ($TEST_CMD)"
        else
            check_failed "测试 — 失败，请检查输出"
        fi
    elif ! grep -q '"test"' package.json 2>/dev/null; then
        check_failed "未找到测试框架 — 请安装 jest/vitest/mocha 或配置 package.json 的 test 脚本"
    fi

    # 2. Lint 检查
    echo ""
    echo "--- Lint ---"
    if grep -q '"eslint"' package.json 2>/dev/null || [ -f "eslint.config.js" ] || [ -f "eslint.config.mjs" ] || [ -f ".eslintrc.js" ] || [ -f ".eslintrc.json" ] || [ -f ".eslintrc.cjs" ]; then
        if npx eslint . --max-warnings 0 2>&1; then
            check_passed "eslint"
        else
            check_failed "eslint — 存在 lint 问题，运行 'npx eslint . --fix' 自动修复"
        fi
    else
        check_skipped "eslint（未配置）"
    fi

    # 3. 格式化检查
    echo ""
    echo "--- 代码格式 ---"
    if grep -q '"prettier"' package.json 2>/dev/null || [ -f ".prettierrc" ] || [ -f ".prettierrc.js" ] || [ -f ".prettierrc.json" ] || [ -f "prettier.config.js" ]; then
        if npx prettier --check . 2>&1; then
            check_passed "prettier 格式检查"
        else
            check_failed "prettier — 格式不符合规范，运行 'npx prettier --write .' 自动修复"
        fi
    else
        check_skipped "prettier（未配置）"
    fi

    # 4. TypeScript 类型检查
    echo ""
    echo "--- 类型检查 ---"
    if [ -f "tsconfig.json" ]; then
        if npx tsc --noEmit 2>&1; then
            check_passed "tsc 类型检查"
        else
            check_failed "tsc — 存在类型错误"
        fi
    else
        check_skipped "tsc（非 TypeScript 项目，无 tsconfig.json）"
    fi
}

# =============================================================================
# 主流程：检测项目类型并运行相应检查
# =============================================================================

print_header "TDD 质量检查"
echo "检测项目类型..."

# 检查是否有自定义配置文件
if [ -f ".tdd-quality.json" ]; then
    echo -e "${YELLOW}检测到 .tdd-quality.json 配置文件${NC}"
    # 如果配置了自定义命令，直接使用
    if command -v jq &> /dev/null; then
        CUSTOM_TEST=$(jq -r '.test_command // empty' .tdd-quality.json 2>/dev/null || echo "")
        if [ -n "$CUSTOM_TEST" ] && [ "$CUSTOM_TEST" != "null" ]; then
            echo "使用自定义测试命令: $CUSTOM_TEST"
            if eval "$CUSTOM_TEST" 2>&1; then
                check_passed "自定义测试命令"
            else
                check_failed "自定义测试命令 — 失败"
            fi
            print_summary
            exit $FAILED
        fi
    fi
fi

# 检测项目类型（按优先级）
if [ -f "pom.xml" ] || [ -f "build.gradle" ] || [ -f "build.gradle.kts" ]; then
    echo -e "项目类型: ${GREEN}Java${NC}"
    run_java_checks

elif [ -f "package.json" ]; then
    if [ -f "tsconfig.json" ]; then
        echo -e "项目类型: ${GREEN}TypeScript${NC}"
    else
        echo -e "项目类型: ${GREEN}JavaScript${NC}"
    fi
    run_node_checks

elif [ -f "requirements.txt" ] || [ -f "setup.py" ] || [ -f "setup.cfg" ] || [ -f "pyproject.toml" ] || [ -f "Pipfile" ]; then
    echo -e "项目类型: ${GREEN}Python${NC}"
    run_python_checks

else
    echo -e "${RED}无法自动检测项目类型${NC}"
    echo "请确认项目根目录包含以下文件之一："
    echo "  Python:  requirements.txt / setup.py / pyproject.toml / Pipfile"
    echo "  Java:    pom.xml / build.gradle / build.gradle.kts"
    echo "  Node.js: package.json"
    echo ""
    echo "或者创建 .tdd-quality.json 配置文件来指定自定义命令："
    echo '  {"test_command": "your-test-command"}'
    exit 1
fi

print_summary
exit $FAILED
