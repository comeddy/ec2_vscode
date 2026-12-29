# Codex CLI Setup Scripts

VSCode Server 내에서 OpenAI Codex CLI 환경을 구성하는 스크립트 모음입니다.
GPT-6 Astra의 OpenAI 직접 접속 및 Amazon Bedrock 연결 절차는 [GPT-6 Astra 설치 및 설정](#gpt-6-astra-openai-codex-cli-설치-및-설정)에 있습니다.

## 사전 요구사항

| 항목 | 설치 확인 | 설치 방법 |
|------|----------|-----------|
| Codex CLI | `codex --version` | `npm install -g @openai/codex` (03번 스크립트) |
| Node.js / npm | `node --version` | `sudo dnf install -y nodejs` |
| uv / uvx | `uvx --version` | `curl -LsSf https://astral.sh/uv/install.sh \| sh` |
| AWS CLI | `aws --version` | UserData에서 자동 설치됨 |
| jq | `jq --version` | `sudo dnf install -y jq` |

## 스크립트의 역할

| 스크립트 | 역할 및 적용 범위 |
|----------|------------------|
| `03-update-codex.sh` | Codex CLI 설치/업데이트 |
| `01-setup-env.sh` | API 키, Base URL, 선택한 모델 문자열을 `~/.bashrc`에 저장. 로그인 및 Codex 프로필 설정은 별도 |
| `02-setup-mcp-servers.sh` | AWS MCP 서버 3개를 `~/.codex/config.toml`에 등록 |

현재 Codex의 모델과 MCP 설정은 `~/.codex/config.toml` 또는 프로필 파일에서 관리합니다.

---

## 01-setup-env.sh

Codex CLI 실행에 필요한 환경변수를 `~/.bashrc`에 설정합니다.

<strong>실행:</strong>
```bash
bash codex-cli-setup/01-setup-env.sh
source ~/.bashrc
```

<strong>대화형 입력 항목:</strong>

- API Provider 선택 (OpenAI / Amazon Bedrock / 커스텀)
- API 키 (필수, 입력 내용 숨김) - 선택한 Provider에서 발급한 키를 `OPENAI_API_KEY` 환경변수에 저장합니다. Bedrock 선택 시 Amazon Bedrock API 키를 입력하며, OpenAI Platform API 키를 입력하지 않습니다.
- `OPENAI_BASE_URL` - Base URL (Bedrock/커스텀 선택 시)
- 모델 선택: 스크립트 기본값은 `gpt-6.3-astra`. Bedrock을 고르면 `openai.` 접두사가 자동으로 붙습니다. 목록에 없는 모델(예: `gpt-6-astra`)은 `5`(직접 입력)를 선택하고, Bedrock이면 `openai.gpt-6-astra`처럼 접두사까지 입력

<strong>설정되는 환경변수:</strong>

```bash
OPENAI_API_KEY          # API 인증 키
OPENAI_BASE_URL         # (Bedrock/커스텀 시) API Base URL
CODEX_DEFAULT_MODEL     # 스크립트가 기록하는 모델 문자열
```

현재 Codex에서 사용할 모델은 `--model` 또는 설정 파일의 `model`로 지정합니다.
`CODEX_DEFAULT_MODEL`을 저장하는 것만으로 모델 설정이 완료된 것으로 간주하지 않습니다.

---

## MCP 서버 설정

```bash
bash codex-cli-setup/02-setup-mcp-servers.sh
codex mcp list
```

이미 등록된 서버는 건너뛰고, 기존 `config.toml`은 백업합니다.
이전 버전 스크립트가 만든 `~/.codex/mcp.json`은 Codex가 읽지 않으므로 지워도 됩니다.

스크립트 없이 직접 등록하려면 아래 명령을 사용합니다.

```bash
codex mcp add awslabs-terraform-mcp-server \
  --env FASTMCP_LOG_LEVEL=ERROR \
  -- uvx awslabs.terraform-mcp-server@latest

codex mcp add awslabs-core-mcp-server \
  --env FASTMCP_LOG_LEVEL=ERROR \
  --env aws-foundation=true \
  --env solutions-architect=true \
  -- uvx awslabs.core-mcp-server@latest

codex mcp add bedrock-agentcore-mcp-server \
  --env FASTMCP_LOG_LEVEL=ERROR \
  -- uvx awslabs.amazon-bedrock-agentcore-mcp-server@latest

codex mcp list
```

<strong>등록 대상 MCP 서버:</strong>

| 서버 | 패키지 | 기능 |
|------|--------|------|
| awslabs-terraform-mcp-server | `awslabs.terraform-mcp-server` | Terraform/Terragrunt AWS 인프라 개발 |
| awslabs-core-mcp-server | `awslabs.core-mcp-server` | AWS API, Cost Explorer, 다이어그램, 가격 분석 |
| bedrock-agentcore-mcp-server | `awslabs.amazon-bedrock-agentcore-mcp-server` | Bedrock AgentCore Gateway, Memory, Runtime |

<strong>설정 파일:</strong>

```
~/.codex/config.toml
```

MCP 도구의 AWS 작업에는 별도의 AWS 자격 증명이 필요합니다. Bedrock 추론용 API 키만 입력해도 모든 AWS 도구에 인증되는 것은 아닙니다.
참고: [Codex MCP 설정 공식 문서](https://developers.openai.com/codex/mcp).

---

## 03-update-codex.sh

Codex CLI를 설치하거나 최신 버전으로 업데이트합니다.

<strong>실행:</strong>
```bash
bash codex-cli-setup/03-update-codex.sh
```

<strong>동작:</strong>

1. Node.js 설치 확인
2. 현재 버전 출력 (이미 설치된 경우)
3. `sudo npm install -g @openai/codex` 실행
4. 설치/업데이트 후 버전 출력

---

## 빠른 시작 (OpenAI 직접 접속)

```bash
# 1. Codex CLI 설치
bash codex-cli-setup/03-update-codex.sh

# 2. 원격 서버에서 ChatGPT 계정 로그인
codex login --device-auth

# 3. 계정에 GPT-6 Astra가 제공되는 경우 모델 지정 실행
codex --model gpt-6-astra
```

API 키 로그인, Bedrock API 키 입력 및 `bedrock-astra` 프로필 작성은 [GPT-6 Astra 설치 및 설정](#gpt-6-astra-openai-codex-cli-설치-및-설정)을 따릅니다.
MCP 서버는 필요한 경우 위 명령으로 별도 등록합니다.

---

## GPT-6 Astra (OpenAI Codex CLI) 설치 및 설정

VSCode Server 배포 후 터미널에서 Codex CLI를 설치하고 OpenAI의 GPT-6 Astra (`gpt-6-astra`)에 연결하는 방법입니다.
Codex CLI는 현재 EC2 UserData 자동 설치 항목에 포함되어 있지 않으므로 아래 절차로 설치합니다.
1단계 설치 후 OpenAI에 직접 연결하려면 2~4단계, Amazon Bedrock을 사용하려면 5단계로 진행합니다.

### 1. Codex CLI 설치

Node.js / npm과 sudo 권한이 필요합니다. VSCode Server 터미널에서 저장소 루트로 이동한 뒤 실행합니다.

```bash
cd ~/ec2_vscode

# Node.js / npm 확인
node --version
npm --version

# Codex CLI 설치 또는 업데이트
bash codex-cli-setup/03-update-codex.sh
codex --version
```

스크립트는 `sudo npm install -g @openai/codex`로 설치하며, 이후 업데이트할 때도 같은 스크립트를 실행합니다.

### 2. 로그인 (OpenAI 직접 접속)

아래 두 방식 중 하나로 인증합니다. GPT-6 Astra를 사용할 수 있는 계정 또는 API 프로젝트가 필요합니다.

<strong>OpenAI API 키:</strong>

OpenAI Platform에서 발급한 API 키로 로그인합니다. 키는 화면에 표시되지 않도록 입력받습니다.

```bash
read -rsp "OpenAI API 키: " OPENAI_API_KEY
printf '\n'
export OPENAI_API_KEY
printenv OPENAI_API_KEY | codex login --with-api-key
unset OPENAI_API_KEY
```

API 키 방식은 ChatGPT 구독과 별도로 OpenAI API 사용량에 따라 과금됩니다.

<strong>ChatGPT 계정 (계정에서 GPT-6 Astra를 제공하는 경우):</strong>

원격 EC2에서는 디바이스 코드 로그인을 사용합니다.
개인 계정의 ChatGPT 보안 설정 또는 워크스페이스 관리자 설정에서 디바이스 코드 로그인을 활성화한 뒤 실행합니다.

```bash
codex login --device-auth
```

터미널에 표시되는 주소를 로컬 PC 브라우저에서 열고 로그인한 뒤, 일회용 코드를 입력합니다.
ChatGPT 로그인 후 `/model` 목록에 GPT-6 Astra가 없다면 모델 접근 권한이 있는 OpenAI API 키로 로그인하세요.

### 3. GPT-6 Astra 실행 및 확인

작업할 프로젝트 디렉터리에서 인증 상태를 확인하고 모델을 지정하여 실행합니다.

```bash
codex login status
codex --model gpt-6-astra
```

실행 후 Codex 입력창에서 `/status`로 적용된 모델을 확인하고, `/model`로 계정에 제공되는 모델을 선택할 수 있습니다.
모델을 사용할 수 없다는 오류가 발생하면 CLI를 업데이트한 뒤 로그인한 계정 또는 API 프로젝트의 GPT-6 Astra 접근 권한을 확인하세요.

### 4. 기본 모델 설정 (선택)

`~/.codex/config.toml`이 없으면 디렉터리와 파일을 생성하고, 파일의 최상위 영역(`[섹션]` 앞)에 아래 설정을 추가합니다.
이미 `model` 항목이 있으면 해당 값을 수정합니다.

```toml
model = "gpt-6-astra"
```

이후 프로젝트 디렉터리에서 `codex`만 실행하면 됩니다.
신뢰한 프로젝트의 `.codex/config.toml` 또는 실행 시 지정한 `--model` 옵션이 있으면 해당 설정이 우선 적용됩니다.

### 5. GPT-6 Astra on Amazon Bedrock (Mantle, us-west-2)

Amazon Bedrock의 <strong>Mantle</strong> 엔드포인트에 Codex CLI를 연결합니다.
GPT-6 Astra의 Mantle 추론은 <strong>미국 서부(오레곤), `us-west-2`</strong>에서 지원됩니다.
인증에는 Amazon Bedrock API 키를 사용하고, 사용량은 AWS 계정에 청구됩니다.

| 항목 | 설정값 |
|------|--------|
| AWS 리전 | `us-west-2` |
| Base URL | `https://bedrock-mantle.us-west-2.api.aws/openai/v1` |
| Bedrock 모델 ID | `openai.gpt-6-astra` |
| API | OpenAI 호환 Responses API (`/openai/v1/responses`) |
| 인증 | Amazon Bedrock API 키를 Bearer 토큰으로 전달 |

GPT-6 Astra의 Mantle Base URL에는 <strong>`/openai/v1`</strong> 경로까지 포함합니다.

#### 5-1. Bedrock API 키 및 환경변수 설정

AWS 콘솔에서 리전을 <strong>오레곤 (`us-west-2`)</strong>으로 선택하고, <strong>Amazon Bedrock → API keys</strong>에서 API 키를 발급합니다.
API 키에 연결된 IAM 주체에는 Mantle 추론 권한(`bedrock-mantle:CreateInference`)과 베어러 토큰 호출 권한(`bedrock-mantle:CallWithBearerToken`)이 필요합니다.

프로젝트에 있는 [Codex 환경변수 설정 스크립트](01-setup-env.sh)를 실행합니다.

```bash
cd ~/ec2_vscode
bash codex-cli-setup/01-setup-env.sh
source ~/.bashrc
```

대화형 입력에는 아래 값을 사용합니다.

| 입력 항목 | 선택 또는 입력값 |
|-----------|------------------|
| API Provider | `2` — Amazon Bedrock |
| `OPENAI_BASE_URL` (Bedrock 엔드포인트 URL) | `https://bedrock-mantle.us-west-2.api.aws/openai/v1` |
| Amazon Bedrock에서 발급한 API 키 | 위에서 발급한 <strong>Amazon Bedrock API 키</strong> (필수, 입력 내용 숨김) |
| 사용할 모델 | `7` — 직접 입력 |
| 모델 ID | `openai.gpt-6-astra` |

<strong>API 키 구분:</strong> 이 Bedrock 설정에서 `OPENAI_API_KEY`는 환경변수 이름이며, 실제 값은 <strong>Amazon Bedrock에서 발급한 API 키</strong>입니다.
OpenAI Platform에서 발급한 API 키를 입력하지 않습니다.

스크립트는 `OPENAI_BASE_URL`, `OPENAI_API_KEY`, `CODEX_DEFAULT_MODEL`을 `~/.bashrc`에 저장합니다.
Codex에서 사용할 모델과 연결 대상은 다음 프로필에서 지정합니다.

#### 5-2. Codex의 Bedrock 프로필 설정

1단계 스크립트로 Codex CLI를 업데이트한 뒤, `~/.codex/bedrock-astra.config.toml` 파일에 아래 내용을 저장합니다.
이 프로필 파일 형식은 Codex CLI <strong>0.134.0 이상</strong>을 기준으로 합니다.

```bash
mkdir -p ~/.codex
```

```toml
# ~/.codex/bedrock-astra.config.toml
model = "openai.gpt-6-astra"
model_provider = "bedrock-mantle"

[model_providers.bedrock-mantle]
name = "Amazon Bedrock Mantle (us-west-2)"
base_url = "https://bedrock-mantle.us-west-2.api.aws/openai/v1"
# Amazon Bedrock API 키를 담은 환경변수 이름 (실제 키 문자열을 넣는 항목이 아닙니다)
env_key = "OPENAI_API_KEY"
wire_api = "responses"
requires_openai_auth = false
```

`env_key = "OPENAI_API_KEY"`는 `OPENAI_API_KEY` 환경변수에 저장된 값을 인증 키로 읽으라는 뜻입니다.
5-1단계 스크립트가 이 변수에 Bedrock API 키를 저장합니다. 현재 터미널에서 직접 설정하려면 아래와 같이 입력합니다.

```bash
export OPENAI_API_KEY="<Amazon Bedrock에서 발급한 API 키>"
```

이 프로필은 Bedrock API 키로 인증하므로 별도의 `codex login` 절차 없이 실행합니다.

#### 5-3. 연결 확인 및 실행

선택적으로 아래 명령으로 Bedrock Responses API에 추론 요청을 한 번 보내 연결을 확인할 수 있습니다.

```bash
curl --fail-with-body --silent --show-error \
  "https://bedrock-mantle.us-west-2.api.aws/openai/v1/responses" \
  --header "Content-Type: application/json" \
  --header "Authorization: Bearer ${OPENAI_API_KEY:?Bedrock API 키를 먼저 설정하세요}" \
  --data '{"model":"openai.gpt-6-astra","input":"Reply with OK."}'
```

작업할 프로젝트 디렉터리에서 Bedrock 프로필을 선택하여 실행합니다.
`--model`을 함께 지정하면 프로젝트별 모델 설정이 있어도 Bedrock 모델 ID를 사용합니다.

```bash
codex --profile bedrock-astra --model openai.gpt-6-astra
```

실행 후 `/status`에서 모델이 `openai.gpt-6-astra`인지 확인합니다.

- <strong>401 / 403</strong>: Bedrock API 키의 만료 여부, 단기 키의 발급 리전(`us-west-2`), IAM 권한과 모델 접근 권한을 확인합니다.
- <strong>404 / 모델 오류</strong>: Base URL의 `/openai/v1` 경로와 모델 ID `openai.gpt-6-astra`를 확인합니다.
- <strong>OpenAI 직접 접속으로 전환</strong>: 스크립트가 `~/.bashrc`에 추가한 Bedrock용 `OPENAI_BASE_URL` / `OPENAI_API_KEY` 설정을 제거하거나 OpenAI용으로 변경한 뒤, 새 터미널에서 2~3단계를 실행합니다.

### 공식 문서

- [GPT-6 Astra 모델](https://developers.openai.com/api/docs/models/gpt-6-astra)
- [Amazon Bedrock의 GPT-6 Astra 모델·리전·엔드포인트](https://docs.aws.amazon.com/bedrock/latest/userguide/model-card-openai-gpt-6-astra.html)
- [Amazon Bedrock Responses API 및 Mantle 권한](https://docs.aws.amazon.com/bedrock/latest/userguide/bedrock-mantle.html)
- [Amazon Bedrock API 키 발급 및 인증](https://docs.aws.amazon.com/bedrock/latest/userguide/api-keys.html)
- [Codex CLI 설치](https://developers.openai.com/codex/quickstart)
- [로그인 및 원격 환경 인증](https://developers.openai.com/codex/auth)
- [CLI 명령어](https://developers.openai.com/codex/cli/reference)
- [기본 모델 및 설정 파일](https://developers.openai.com/codex/config-basic)
- [Codex 프로필 및 커스텀 모델 provider 설정](https://developers.openai.com/codex/config-advanced)
