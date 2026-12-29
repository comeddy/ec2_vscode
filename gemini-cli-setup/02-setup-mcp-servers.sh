#!/bin/bash
###############################################################################
# Gemini CLI - AWS MCP 서버 등록 스크립트
#
# `gemini mcp add` 명령으로 ~/.gemini/settings.json 에 MCP 서버를 등록합니다.
# 이미 등록된 서버는 건너뛰므로 여러 번 실행해도 됩니다.
#
# [MCP 서버]
#   awslabs-terraform-mcp-server      : Terraform/Terragrunt AWS 인프라 개발
#   awslabs-core-mcp-server           : AWS API, Cost Explorer, 다이어그램, 가격 분석
#   bedrock-agentcore-mcp-server      : Bedrock AgentCore Gateway, Memory, Runtime
###############################################################################

set -euo pipefail

CYAN='\033[0;36m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

info()  { echo -e "${CYAN}[INFO]${NC} $*"; }
ok()    { echo -e "${GREEN}[ OK ]${NC} $*"; }
warn()  { echo -e "${YELLOW}[WARN]${NC} $*"; }
fail()  { echo -e "${RED}[FAIL]${NC} $*"; exit 1; }

CONFIG_FILE="$HOME/.gemini/settings.json"

###############################################################################
# 1. 사전 요구사항 확인
###############################################################################
info "=== 사전 요구사항 확인 ==="

if command -v gemini >/dev/null 2>&1; then
    ok "gemini CLI: $(gemini --version 2>/dev/null | tail -1)"
else
    fail "gemini CLI가 설치되어 있지 않습니다. 03-update-gemini.sh로 먼저 설치하세요."
fi

if command -v uvx >/dev/null 2>&1; then
    UVX_PATH=$(command -v uvx)
    ok "uvx: $(uvx --version 2>&1 | head -1)"
else
    fail "uvx가 설치되어 있지 않습니다. 설치: curl -LsSf https://astral.sh/uv/install.sh | sh"
fi

if aws sts get-caller-identity >/dev/null 2>&1; then
    ok "AWS 자격 증명: 정상"
else
    warn "AWS 자격 증명이 설정되지 않았습니다. 일부 MCP 서버가 정상 동작하지 않을 수 있습니다."
fi

echo ""

###############################################################################
# 2. 기존 설정 백업
###############################################################################
if [ -f "$CONFIG_FILE" ]; then
    BACKUP_FILE="${CONFIG_FILE}.backup.$(date +%Y%m%d_%H%M%S)"
    cp -p "$CONFIG_FILE" "$BACKUP_FILE"
    ok "기존 설정 백업: $BACKUP_FILE"
    echo ""
fi

###############################################################################
# 3. MCP 서버 등록
###############################################################################
info "=== MCP 서버 등록 ==="

# 사용법: add_server <이름> <패키지> <KEY=VALUE>...
add_server() {
    local name="$1" package="$2" pair
    shift 2

    if grep -qF "\"$name\"" "$CONFIG_FILE" 2>/dev/null; then
        ok "$name (이미 등록됨)"
        return
    fi

    local env_args=()
    for pair in "$@"; do
        env_args+=(--env "$pair")
    done

    if gemini mcp add --scope user "$name" "$UVX_PATH" "$package" "${env_args[@]}" >/dev/null; then
        ok "$name"
    else
        fail "$name 등록 실패"
    fi
}

add_server awslabs-terraform-mcp-server awslabs.terraform-mcp-server@latest \
    FASTMCP_LOG_LEVEL=ERROR
add_server awslabs-core-mcp-server awslabs.core-mcp-server@latest \
    FASTMCP_LOG_LEVEL=ERROR aws-foundation=true solutions-architect=true
add_server bedrock-agentcore-mcp-server awslabs.amazon-bedrock-agentcore-mcp-server@latest \
    FASTMCP_LOG_LEVEL=ERROR

echo ""
ok "설정이 완료되었습니다! Gemini CLI를 재시작하면 적용됩니다."
echo "  설정 파일: $CONFIG_FILE"
echo "  등록 확인: gemini mcp list"
