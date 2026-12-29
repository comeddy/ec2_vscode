#!/bin/bash

# Kiro CLI 모델 설정 스크립트

echo "=== Kiro CLI 모델 설정 ==="
echo
echo "사용할 모델을 선택하세요:"
echo
echo "  [Auto]"
echo "   1) auto                 (1.00x) 작업별 최적 모델 자동 선택"
echo
echo "  [Claude]"
echo "   2) claude-opus-5        (2.20x) Claude Opus 5, 1M 컨텍스트"
echo "   3) claude-opus-4.8      (2.20x) Claude Opus 4.8, 1M 컨텍스트"
echo "   4) claude-opus-4.7      (2.20x) Claude Opus 4.7, 1M 컨텍스트"
echo "   5) claude-opus-4.6      (2.20x) Claude Opus 4.6, 1M 컨텍스트"
echo "   6) claude-sonnet-5      (1.30x) Claude Sonnet 5, 1M 컨텍스트"
echo "   7) claude-sonnet-4.6    (1.30x) Claude Sonnet 4.6, 1M 컨텍스트"
echo "   8) claude-haiku-4.5     (0.40x) Claude Haiku 4.5"
echo
echo "  [OpenAI]"
echo "   9) gpt-5.6-sol          (4.40x) GPT 5.6 Sol, 1M 컨텍스트"
echo "  10) gpt-5.6-terra        (2.20x) GPT 5.6 Terra, 1M 컨텍스트"
echo "  11) gpt-5.6-luna         (0.60x) GPT 5.6 Luna, 1M 컨텍스트"
echo
echo "  [기타]"
echo "  12) deepseek-3.2         (0.25x) DeepSeek V3.2 프리뷰"
echo "  13) minimax-m2.5         (0.25x) MiniMax M2.5"
echo "  14) minimax-m2.1         (0.15x) MiniMax M2.1 프리뷰"
echo "  15) qwen3-coder-next     (0.05x) Qwen3 Coder Next 프리뷰"
echo
echo "전체 목록 (로그인 후): kiro-cli chat --list-models"
echo
read -p "선택 (1-15, 기본값: 1): " MODEL_CHOICE

case "$MODEL_CHOICE" in
    2)  SELECTED_MODEL="claude-opus-5" ;;
    3)  SELECTED_MODEL="claude-opus-4.8" ;;
    4)  SELECTED_MODEL="claude-opus-4.7" ;;
    5)  SELECTED_MODEL="claude-opus-4.6" ;;
    6)  SELECTED_MODEL="claude-sonnet-5" ;;
    7)  SELECTED_MODEL="claude-sonnet-4.6" ;;
    8)  SELECTED_MODEL="claude-haiku-4.5" ;;
    9)  SELECTED_MODEL="gpt-5.6-sol" ;;
    10) SELECTED_MODEL="gpt-5.6-terra" ;;
    11) SELECTED_MODEL="gpt-5.6-luna" ;;
    12) SELECTED_MODEL="deepseek-3.2" ;;
    13) SELECTED_MODEL="minimax-m2.5" ;;
    14) SELECTED_MODEL="minimax-m2.1" ;;
    15) SELECTED_MODEL="qwen3-coder-next" ;;
    *)  SELECTED_MODEL="auto" ;;
esac

echo
echo "선택된 모델: $SELECTED_MODEL"

if command -v kiro-cli &> /dev/null; then
    kiro-cli settings chat.defaultModel "$SELECTED_MODEL"
    echo "✅ 기본 모델 설정 완료: $SELECTED_MODEL"
else
    echo "⚠️  kiro-cli가 설치되어 있지 않습니다. 설치 후 실행하세요:"
    echo "    kiro-cli settings chat.defaultModel $SELECTED_MODEL"
fi

echo
echo "모델 변경은 언제든 가능합니다:"
echo "  /model                          대화 중 모델 변경"
echo "  /model set-current-as-default   현재 모델을 기본값으로 저장"
