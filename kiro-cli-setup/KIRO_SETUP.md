# Kiro CLI Setup Scripts

VSCode Server 내에서 Kiro CLI 환경을 구성하는 스크립트 모음입니다.
로컬 명령 확인은 Kiro CLI `2.12.1` 기준입니다. `04-update-kiro.sh`로 3.0 이상을 설치하면 `powers` 에이전트의 도구 설정 등도 [3.0 업그레이드 안내](https://kiro.dev/docs/cli/v3/)에 맞춰 변경해야 합니다.

## 사전 요구사항

| 항목 | 설치 확인 | 설치 방법 |
|------|----------|-----------|
| Kiro CLI | `kiro-cli --version` | UserData에서 자동 설치됨 |
| uv / uvx | `uvx --version` | `curl -LsSf https://astral.sh/uv/install.sh \| sh` |
| AWS CLI | `aws --version` | UserData에서 자동 설치됨 |
| jq | `jq --version` | `sudo dnf install -y jq` |

## 스크립트 실행 순서

```
01-setup-auth.sh               브라우저/디바이스 플로우 인증
        |
        v
02-setup-model.sh              기본 모델 선택
        |
        v
03-setup-mcp-servers.sh        MCP 서버 설정 (~/.kiro/settings/mcp.json)
        |
        v
04-update-kiro.sh              Kiro CLI 업데이트 (수시)
        |
        v
05-install-skills.sh           Kiro CLI 스킬 설치 (선택)
```

---

## 01-setup-auth.sh

Kiro CLI 인증을 진행합니다. Kiro CLI는 **브라우저 기반 인증**을 사용하며, Bedrock 베어러 토큰 환경변수를 사용하지 않습니다.

**실행:**
```bash
bash kiro-cli-setup/01-setup-auth.sh
```

**지원되는 인증 방법:**
- GitHub
- Google
- AWS Builder ID
- AWS IAM Identity Center (엔터프라이즈)
- 외부 IdP (Okta, Microsoft Entra ID 등)

**원격 서버(SSH)에서 실행 시:**

브라우저를 열 수 없는 환경에서는 디바이스 플로우를 사용합니다.

```bash
kiro-cli login --use-device-flow
```

- `Select login method` → 사용하는 방식 선택 (예: Use with Your Organization)
- `Enter Start URL` → IAM Identity Center Start URL 입력 (예: `https://d-xxxxxxxxxx.awsapps.com/start`)
- `Enter Region` → 리전 입력 (예: `us-east-1`)
- 표시된 URL과 코드를 브라우저에서 입력하면 `Logged in successfully` 출력

---

## 02-setup-model.sh

기본 모델을 선택하여 `chat.defaultModel` 설정에 저장합니다.

**실행:**
```bash
bash kiro-cli-setup/02-setup-model.sh
```

**선택 가능한 모델 (기본값: `auto`):**

| 분류 | 모델 예시 |
|------|-----------|
| Auto | `auto` (작업별 최적 모델 자동 선택) |
| Claude Opus | `claude-opus-5`, `claude-opus-4.8`, `claude-opus-4.7`, `claude-opus-4.6` |
| Claude Sonnet | `claude-sonnet-5`, `claude-sonnet-4.6` |
| Claude Haiku | `claude-haiku-4.5` |
| OpenAI | `gpt-5.6-sol`, `gpt-5.6-terra`, `gpt-5.6-luna` |
| 기타 | `deepseek-3.2`, `minimax-m2.5`, `minimax-m2.1`, `qwen3-coder-next` |

**모델 변경 (대화 중):**
```bash
/model                          # 대화 중 모델 변경
/model set-current-as-default   # 현재 모델을 기본값으로 저장
```

---

## 03-setup-mcp-servers.sh

`~/.kiro/settings/mcp.json`에 AWS MCP 서버를 등록합니다.

**실행:**
```bash
bash kiro-cli-setup/03-setup-mcp-servers.sh
```

**등록되는 MCP 서버 (2개):**

| 서버 | 패키지 | 기능 |
|------|--------|------|
| awslabs-terraform-mcp-server | `awslabs.terraform-mcp-server` | Terraform/Terragrunt AWS 인프라 개발 |
| bedrock-agentcore-mcp-server | `awslabs.amazon-bedrock-agentcore-mcp-server` | Bedrock AgentCore Gateway, Memory, Runtime |

이 스크립트는 위 MCP 서버 2개를 등록합니다.
Cost Explorer·Pricing·Diagram 전용 도구가 모두 내장되어 있다는 의미는 아닙니다.
Kiro CLI 3.0에서는 기존 AWS 내장 도구(`aws_tool`)도 제거되므로, 필요한 기능은 AWS CLI 또는 추가 MCP 서버로 구성합니다.
참고: [Kiro CLI 내장 도구](https://kiro.dev/docs/reference/built-in-tools/), [3.0 업그레이드 안내](https://kiro.dev/docs/cli/v3/).

**설정 파일:**
```
~/.kiro/settings/mcp.json
```

기존 설정이 있으면 `.backup.<timestamp>`로 백업 후 `jq`로 병합합니다.

---

## 04-update-kiro.sh

Kiro CLI를 최신 버전으로 업데이트합니다. ARM64/x86_64 아키텍처를 자동 감지합니다.

**실행:**
```bash
bash kiro-cli-setup/04-update-kiro.sh
```

---

## 05-install-skills.sh

Kiro CLI 스킬을 설치합니다. 기본은 전역 설치(`~/.kiro/skills`)이며, `--local` 옵션으로 프로젝트 단위(`.kiro/skills`) 설치가 가능합니다.

**실행:**
```bash
# 전역 설치 (~/.kiro/skills)
bash kiro-cli-setup/05-install-skills.sh

# 프로젝트 단위 설치 (.kiro/skills)
bash kiro-cli-setup/05-install-skills.sh --local
```

**설치되는 스킬 (36개):** `aws-iac`, `aws-security`, `aws-cost`, `cloud-architect`, `code-review`, `refactor`, `terraform`, `strands`, `aws-agentcore` 등

**스킬 사용:**
```bash
kiro-cli chat --agent powers          # powers 에이전트로 채팅 시작
/agent powers                         # 채팅 중 powers 에이전트로 전환
/context show                         # 로드된 스킬 확인

kiro-cli settings chat.defaultAgent powers   # powers를 기본 에이전트로 지정
```

---

## 빠른 시작

```bash
# 1. 인증
bash kiro-cli-setup/01-setup-auth.sh
#    원격 서버(SSH)에서는: kiro-cli login --use-device-flow

# 2. 기본 모델 설정
bash kiro-cli-setup/02-setup-model.sh

# 3. MCP 서버 설정
bash kiro-cli-setup/03-setup-mcp-servers.sh

# 4. Kiro CLI 업데이트 (선택)
bash kiro-cli-setup/04-update-kiro.sh

# 5. Kiro CLI 스킬 설치 (선택)
bash kiro-cli-setup/05-install-skills.sh

# 6. Kiro CLI 실행
kiro-cli
```

---

## 참고

> <strong>인증</strong>: 위 절차는 브라우저/디바이스 플로우 로그인을 사용합니다. 공식 문서의 Kiro API 키 인증은 지원되는 유료 구독의 CI/비대화형 실행을 위한 별도 방식이며, Amazon Bedrock API 키와는 다릅니다.
>
> <strong>MCP 서버 2개</strong>: 이 스크립트는 Terraform·Bedrock AgentCore MCP 서버만 등록합니다. Cost Explorer·Pricing·Diagram 전용 도구가 모두 내장되어 있다는 의미는 아니며, 추가 도구는 사용하는 Kiro 버전과 필요한 기능에 맞춰 구성합니다.
>
> <strong>스킬</strong>: 설치 후 `kiro-cli chat --agent powers`로 스킬이 포함된 `powers` 에이전트를 사용하거나, 채팅 중 `/agent powers`로 전환할 수 있습니다. 기본 에이전트로 지정하려면 `kiro-cli settings chat.defaultAgent powers`.

참고: [Kiro CLI 인증](https://kiro.dev/docs/getting-started/authentication/), [내장 도구](https://kiro.dev/docs/reference/built-in-tools/), [커스텀 에이전트의 스킬](https://kiro.dev/docs/custom-agents/creating/).
