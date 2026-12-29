#!/bin/bash

# Claude Code + Amazon Bedrock 셸 설정 스크립트 (Linux / macOS 공용)

# OS 감지 및 셸 RC 파일 결정
if [[ "$(uname)" == "Darwin" ]]; then
    # macOS: 기본 셸이 zsh (Catalina 이후)
    if [[ "$SHELL" == */zsh ]]; then
        SHELL_RC="$HOME/.zshrc"
    else
        SHELL_RC="$HOME/.bash_profile"
    fi
    OS_TYPE="macOS"
else
    SHELL_RC="$HOME/.bashrc"
    OS_TYPE="Linux"
fi

echo "=== Claude Code + Amazon Bedrock 셸 설정 ==="
echo "  대상 OS: $OS_TYPE"
echo "  설정 파일: $SHELL_RC"
echo

# Amazon Bedrock API 키 입력받기 (화면에 표시하지 않음)
# Bedrock 연결에는 ANTHROPIC_API_KEY가 필요하지 않습니다.
echo "Amazon Bedrock API 키가 필요합니다. (AWS 콘솔 > Amazon Bedrock > API keys에서 발급)"
read -rsp "Bedrock API 키를 입력하세요 (입력 내용 숨김): " AWS_TOKEN
echo

if [ -z "$AWS_TOKEN" ]; then
    echo "오류: Bedrock API 키가 비어있습니다."
    exit 1
fi

# ANTHROPIC_MODEL 선택
echo
echo "사용할 모델을 선택하세요:"
echo "  1) Opus 5.5    (global.anthropic.claude-opus-5-5)"
echo "  2) Opus 5.6    (global.anthropic.claude-opus-5-6)"
echo "  3) Sonnet 5.6  (global.anthropic.claude-sonnet-5-6)"
echo "  4) Haiku 5.5   (global.anthropic.claude-haiku-5-5)"
echo "  ※ Opus 5.6은 리전의 Bedrock 데이터 보존 설정이 맞아야 합니다. 400 오류가 나면 다른 모델을 고르세요."
echo
read -p "선택 (1, 2, 3 또는 4, 기본값: 1): " MODEL_CHOICE

# /model opus로 고를 때 쓰는 모델
OPUS_MODEL="global.anthropic.claude-opus-5-5"

case "$MODEL_CHOICE" in
    2)
        SELECTED_MODEL="global.anthropic.claude-opus-5-6"
        OPUS_MODEL="$SELECTED_MODEL"
        echo "선택된 모델: Opus 5.6"
        ;;
    3)
        SELECTED_MODEL="global.anthropic.claude-sonnet-5-6"
        echo "선택된 모델: Sonnet 5.6"
        ;;
    4)
        SELECTED_MODEL="global.anthropic.claude-haiku-5-5"
        echo "선택된 모델: Haiku 5.5"
        ;;
    *)
        SELECTED_MODEL="global.anthropic.claude-opus-5-5"
        echo "선택된 모델: Opus 5.5"
        ;;
esac

# CLAUDE_CODE_MAX_OUTPUT_TOKENS 선택
echo
echo "Max Output Tokens를 선택하세요:"
echo "  1) 4096  (간단한 질의응답)"
echo "  2) 16384 (일반적인 개발 작업)"
echo "  3) 32768 (큰 파일 생성 및 리팩토링)"
echo
read -p "선택 (1, 2 또는 3, 기본값: 2): " TOKEN_CHOICE

case "$TOKEN_CHOICE" in
    1)
        SELECTED_TOKENS=4096
        echo "선택된 Max Output Tokens: 4096"
        ;;
    3)
        SELECTED_TOKENS=32768
        echo "선택된 Max Output Tokens: 32768"
        ;;
    *)
        SELECTED_TOKENS=16384
        echo "선택된 Max Output Tokens: 16384"
        ;;
esac

# 기존 설정 확인
if grep -q "# Claude Code + Amazon Bedrock 설정" "$SHELL_RC" 2>/dev/null; then
    echo "기존 Claude Code + Bedrock 설정이 발견되었습니다."
    read -p "기존 설정을 덮어쓰시겠습니까? (y/n): " OVERWRITE
    if [ "$OVERWRITE" = "y" ] || [ "$OVERWRITE" = "Y" ]; then
        # 기존 설정 제거 (macOS BSD sed와 GNU sed 호환)
        if [[ "$(uname)" == "Darwin" ]]; then
            sed -i '' '/# Claude Code + Amazon Bedrock 설정/,/^$/d' "$SHELL_RC"
        else
            sed -i '/# Claude Code + Amazon Bedrock 설정/,/^$/d' "$SHELL_RC"
        fi
        echo "기존 설정을 제거했습니다."
    else
        echo "설정을 취소합니다."
        exit 0
    fi
fi

# bashrc에 설정 추가
cat >> "$SHELL_RC" << EOF

# Claude Code + Amazon Bedrock 설정
export AWS_BEARER_TOKEN_BEDROCK='${AWS_TOKEN}'
export CLAUDE_CODE_USE_BEDROCK=1
export ANTHROPIC_MODEL='${SELECTED_MODEL}'
export ANTHROPIC_DEFAULT_OPUS_MODEL='${OPUS_MODEL}'
export ANTHROPIC_DEFAULT_SONNET_MODEL='global.anthropic.claude-sonnet-5-6'
export ANTHROPIC_DEFAULT_HAIKU_MODEL='global.anthropic.claude-haiku-5-5'
export ANTHROPIC_SMALL_FAST_MODEL='global.anthropic.claude-haiku-5-5'
export CLAUDE_CODE_MAX_OUTPUT_TOKENS=${SELECTED_TOKENS}
export ENABLE_PROMPT_CACHING_1H=1

EOF

echo
echo "bashrc에 설정이 추가되었습니다."
echo "설정을 적용하려면 다음 명령어를 실행하세요:"
echo "  source $SHELL_RC"
