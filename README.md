# EC2 VSCode Server

브라우저로 접속하는 VSCode Server를 AWS에 배포합니다. Claude Code와 Kiro CLI가 함께 설치되고, 서버는 인터넷에 직접 노출되지 않습니다.

![VSCode on EC2 Architecture](VSCode%20on%20EC2.png)

- <strong>웹 진입점은 CloudFront 하나</strong>입니다. ALB와 EC2는 Private Subnet에 있고 퍼블릭 IP가 없습니다.
- <strong>비밀번호</strong>는 자동으로 만들어져 Secrets Manager에 보관됩니다.
- <strong>셸 접속</strong>은 SSM Session Manager로 합니다. SSH 포트는 열지 않습니다.

자세한 구조는 [아키텍처 상세](doc/architecture.md)에 있습니다.

## 빠른 시작

### 1. 준비물

- AWS CLI와 배포 권한이 있는 자격 증명 ([필요한 권한](doc/deployment.md#준비물))
- Node.js 20 이상, npm, git, Python 3

### 2. 배포

먼저 스택 이름과 리전을 정합니다. 아래의 조회와 삭제 명령도 이 값을 씁니다.

```bash
export STACK_NAME=VscodeServerStack   # 스택 이름
export REGION=ap-northeast-2          # 배포할 리전
```

리전이 다르면 스택 이름은 그대로 두면 됩니다. <strong>한 리전에 두 개를 배포할 때만</strong> `STACK_NAME`을 바꾸세요 (예: `VscodeServerStack-2`). 이름은 영문자로 시작하고 영문, 숫자, 하이픈만 써서 24자 이내로 짓습니다.

이제 배포합니다.

```bash
git clone https://github.com/comeddy/ec2_vscode.git
cd ec2_vscode
bash deploy_vscode.sh
```

스크립트가 네 가지를 묻습니다. 처음이라면 새 VPC와 기본 인스턴스 타입을 고르세요.

| 질문 | 선택 |
|------|------|
| 계정 | 현재 자격 증명, AWS 프로파일, Access Key 중 하나 |
| 리전 | 서울, 도쿄, 버지니아 등 12개. 위에서 정한 `REGION`과 같은 리전을 고르세요 |
| VPC | 새로 만들기 또는 기존 VPC |
| 인스턴스 타입 | ARM64 Graviton 계열 (기본 `t4g.2xlarge`) |

배포는 15~25분 걸립니다.

### 3. 접속

배포가 끝나면 CloudFront URL, 비밀번호 조회 명령, SSM 접속 명령이 출력됩니다.

1. 비밀번호 조회 명령을 실행합니다.
2. 브라우저에서 CloudFront URL을 열고 비밀번호를 입력합니다.

출력을 놓쳤다면 아래 명령으로 다시 볼 수 있습니다. 새 터미널이라면 `STACK_NAME`과 `REGION`을 배포할 때와 같은 값으로 다시 설정하세요.

```bash
aws cloudformation describe-stacks --stack-name "$STACK_NAME" --region "$REGION" \
  --query "Stacks[0].Outputs[].[OutputKey,OutputValue]" --output table
```

## 다른 방식으로 배포하기

| 하고 싶은 것 | 사용할 것 |
|--------------|-----------|
| 새 VPC 또는 기존 VPC에 배포 (권장) | `deploy_vscode.sh` (CDK, ARM64) |
| CDK 없이 새 VPC에 배포 | [`vscode_server_secure.yaml`](doc/deployment.md#cloudformation-직접-배포) (x86_64) |
| ALB 없는 구성, Ubuntu, TGW용 서브넷 | [대체 템플릿](doc/deployment.md#대체-템플릿) |

기존 VPC를 쓰거나 이미 배포한 스택을 업데이트한다면 [배포 전에 알아 둘 것](doc/deployment.md#배포-전에-알아-둘-것)을 먼저 읽으세요.

## 배포 후 AI 도구 설정

새 서버에는 이 저장소가 없습니다. VSCode Server 터미널에서 먼저 받은 뒤, 아래 명령을 이 폴더에서 실행합니다.

```bash
cd ~
git clone https://github.com/comeddy/ec2_vscode.git
cd ec2_vscode
```

<strong>Claude Code (Amazon Bedrock)</strong> · [상세 가이드](claude-code-setup/CLAUDE_SETUP.md)

Amazon Bedrock API 키가 필요합니다. AWS 콘솔의 <strong>Amazon Bedrock → API keys</strong>에서 발급하세요 ([발급 방법](https://docs.aws.amazon.com/bedrock/latest/userguide/api-keys.html)). 스크립트가 이 키와 사용할 모델을 묻습니다. Anthropic API 키는 필요하지 않습니다.

```bash
bash claude-code-setup/01-setup-bedrock-env.sh
source ~/.bashrc
claude
```

<strong>Codex CLI (GPT-6 Astra)</strong> · [상세 가이드](codex-cli-setup/CODEX_SETUP.md) · 자동 설치되지 않습니다. Amazon Bedrock으로 연결하는 방법은 상세 가이드에 있습니다.

```bash
bash codex-cli-setup/03-update-codex.sh
codex login --device-auth
codex --model gpt-6-astra
```

<strong>Kiro CLI</strong> · [상세 가이드](kiro-cli-setup/KIRO_SETUP.md)

```bash
kiro-cli login --use-device-flow
kiro-cli
```

Gemini CLI를 쓰려면 [Gemini 설정 가이드](gemini-cli-setup/GEMINI_SETUP.md)를 보세요.

## 문제 해결

| 증상 | 원인과 해결 |
|------|-------------|
| 접속하면 502 오류가 남 | EC2에서 설치가 아직 진행 중일 수 있습니다. SSM으로 접속해 `/var/log/user-data.log`를 확인하세요. `/var/lib/vscode-setup.done` 파일이 있으면 설치가 끝난 것입니다. |
| 배포가 `Block Public Access enabled`로 실패함 | 기존 VPC에 BPA 예외가 없습니다. [BPA 설정](doc/deployment.md#준비할-것)을 보세요. |
| 조회한 비밀번호가 맞지 않음 | 이전 버전 스택을 업데이트하면 서버는 예전 비밀번호를 계속 씁니다. [업데이트할 때](doc/deployment.md#이미-배포한-스택을-업데이트할-때)를 보세요. |

## 삭제

삭제할 스택이 맞는지 이름과 리전을 먼저 확인하세요.

```bash
echo "$STACK_NAME / $REGION"
aws cloudformation delete-stack --stack-name "$STACK_NAME" --region "$REGION"
```

10~15분 이상 걸릴 수 있습니다. CDK bootstrap 리소스는 남으므로, 필요하면 [스택 삭제](doc/deployment.md#스택-삭제)를 보고 정리하세요.

## 상세 문서

- [배포 상세 가이드](doc/deployment.md): VPC 조건, CloudFormation 배포, 파라미터, 출력, 업데이트, 삭제
- [아키텍처 상세](doc/architecture.md): 구성 요소, 보안, 설치 항목, IAM Role, 프로젝트 구조
