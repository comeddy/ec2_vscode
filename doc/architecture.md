# 아키텍처 상세

[README](../README.md)로 돌아가기 · [배포 상세 가이드](deployment.md)

![VSCode on EC2 아키텍처](../VSCode%20on%20EC2.png)

```
① 웹   User ──HTTPS──> CloudFront ──VPC Origin──> Internal ALB (Private Subnet, HTTP:80) ──HTTP:8888──> EC2의 code-server (Private Subnet)
② 셸   User ──HTTPS──> Systems Manager (Session Manager) ──SSM VPC Endpoint──> EC2의 셸 (SSM Agent)
```

②는 code-server 화면이 아니라 EC2의 셸로 접속합니다. EC2의 SSM Agent가 Systems Manager에 먼저 연결해 두고 그 연결로 세션이 오가므로, 인바운드 포트를 열지 않습니다.

ALB를 Private Subnet의 내부(internal) ALB로 두고, CloudFront가 <strong>VPC 오리진</strong>으로만 접근하는 구조입니다.
ALB에 퍼블릭 IP와 퍼블릭 DNS 레코드가 없으므로 인터넷에서 ALB로 직접 접근하는 경로가 없습니다.

그림을 수정할 때는 원본 [architecture-vpc-origin.svg](architecture-vpc-origin.svg)를 고친 뒤 PNG로 다시 저장하세요.

## 구성 요소

| 구성 요소 | 설명 |
|---------|------|
| VPC | 신규 생성 시 10.254.0.0/16. 기존 VPC 선택은 CDK 배포에서 지원 |
| Public Subnet A/B | NAT Gateway 1개 (아웃바운드 전용). ALB와 EC2는 두지 않음 |
| Private Subnet A/B | 내부 ALB, VSCode Server EC2 1대, CloudFront VPC 오리진 ENI, SSM VPC Endpoint |
| CloudFront | HTTPS 종료. 웹 접속의 유일한 진입점 |
| CloudFront VPC 오리진 | CloudFront가 Private Subnet에 서비스 관리형 ENI를 만들어 내부 ALB로 연결 |
| ALB | 내부(internal) 스킴, HTTP:80. 인바운드는 CloudFront origin-facing Prefix List만 허용 |
| EC2 | code-server + Claude Code + Kiro CLI. 인바운드는 ALB Security Group(8888)만 허용 |
| Secrets Manager | code-server 비밀번호(24자 자동 생성) 보관. EC2가 부팅할 때 인스턴스 역할로 조회 |
| Systems Manager | Session Manager 접속 (SSM VPC Endpoint 경유). SSH와 22번 포트는 열지 않음 |

## 보안 기능

- <strong>웹 진입점은 CloudFront 하나</strong>: ALB는 Private Subnet에 있는 내부 ALB라서 퍼블릭 IP와 퍼블릭 DNS 레코드가 없습니다. CloudFront만 VPC 오리진으로 ALB에 도달합니다.
- <strong>ALB Security Group</strong>: 인바운드는 CloudFront origin-facing Prefix List의 TCP 80만 허용합니다. `0.0.0.0/0` 규칙은 없습니다.
- <strong>EC2</strong>: Private Subnet에 있고 퍼블릭 IP가 없습니다. 인바운드는 ALB Security Group의 TCP 8888만 허용합니다.
- <strong>비밀번호</strong>: 스택이 24자 비밀번호를 Secrets Manager에 만들고, EC2가 부팅할 때 인스턴스 역할로 읽습니다. 템플릿, 스택 파라미터, UserData, 스택 출력에는 남지 않습니다.
- <strong>셸 접속</strong>: SSM Session Manager를 씁니다. SSH와 22번 포트는 열지 않습니다. 새 VPC에는 SSM용 VPC Endpoint를 만듭니다. CDK로 기존 VPC에 배포할 때는 이미 있는 Endpoint를 확인해 중복 생성을 건너뜁니다.
- <strong>EBS 암호화</strong>: 100GB gp3 볼륨을 암호화합니다.

이전 구조(인터넷 연결 ALB + `X-Custom-Secret` 헤더)는 쓰지 않습니다. ALB가 Public Subnet에 노출되어 있었고, CDK로 배포하면 ALB Security Group에 `0.0.0.0/0` 규칙이 추가되는 문제가 있었습니다.

ALB 인바운드를 더 좁히려면, 배포 후 소스를 CloudFront가 만든 보안 그룹 `CloudFront-VPCOrigins-Service-SG`로 바꿉니다. 이 보안 그룹은 VPC 오리진이 생성된 뒤에야 생기므로 템플릿에서는 Prefix List를 씁니다. 참고: [Restrict access with VPC origins](https://docs.aws.amazon.com/AmazonCloudFront/latest/DeveloperGuide/private-content-vpc-origins.html).

## EC2 UserData 설치 항목

아래는 UserData가 설치하도록 지정한 항목입니다. 실제 설치 결과는 EC2의 `/var/log/user-data.log`에서 확인합니다.

| 항목 | 버전 |
|------|------|
| AWS CLI | v2 (latest) |
| Node.js | 22 (nodesource + fnm fallback) |
| Python3 + pip | boto3, click, bedrock-agentcore |
| code-server | v4.126.0 |
| Claude Code CLI | latest (@anthropic-ai/claude-code) |
| Claude Code Extension | Anthropic.claude-code (Open VSX) |
| Kiro CLI | latest |
| Docker | Amazon Linux 패키지 저장소에서 설치 |
| uv | latest (Python package manager) |
| CloudWatch Agent | latest |
| SSM Plugin | latest |

## EC2 IAM Role

CDK 배포 시 EC2 인스턴스에 다음 IAM Role이 생성됩니다.

| 항목 | 값 |
|------|-----|
| Role 이름 | `<스택 이름>-<리전>-VSCode-Role` (예: `VscodeServerStack-us-west-2-VSCode-Role`). 이전 버전으로 배포한 스택은 `<스택 이름>-VSCode-Role` |
| 사용 주체 | EC2 인스턴스 (VSCode Server) |

<strong>연결된 정책:</strong>

| 정책 | 용도 |
|------|------|
| `AmazonSSMManagedInstanceCore` | SSM Session Manager 접속 |
| `CloudWatchAgentServerPolicy` | CloudWatch 모니터링 및 로그 수집 |
| 인라인 정책 (비밀 읽기) | 이 스택의 code-server 비밀번호 비밀 1개에 대한 `secretsmanager:GetSecretValue`, `DescribeSecret` |

<strong>AdministratorAccess 추가 (전체 권한):</strong>

```bash
export STACK_NAME=VscodeServerStack   # 배포할 때 쓴 스택 이름
export REGION=ap-northeast-2          # 배포한 리전

# 스택이 만든 Role 이름 조회
ROLE_NAME=$(aws cloudformation describe-stack-resources --stack-name "$STACK_NAME" --region "$REGION" \
  --query "StackResources[?ends_with(PhysicalResourceId, '-VSCode-Role')].PhysicalResourceId" --output text)

aws iam attach-role-policy \
  --role-name "$ROLE_NAME" \
  --policy-arn arn:aws:iam::aws:policy/AdministratorAccess
```

> AdministratorAccess는 전체 AWS 계정에 대한 모든 작업을 허용합니다. 보안이 중요한 환경에서는 필요한 정책만 개별 추가하세요.

## 프로젝트 구조

```
.
├── vscode_server_secure.yaml     # 메인 CloudFormation 템플릿
├── deploy_vscode.sh              # 대화형 CDK 배포 스크립트
├── README.md
├── VSCode on EC2.png             # 아키텍처 그림
├── doc/                          # 아키텍처·배포 상세 문서, 그림 원본 (SVG)
│
├── infra-cdk/                    # CDK TypeScript 프로젝트
│   ├── bin/app.ts                #   App 진입점
│   ├── lib/vscode-stack.ts       #   메인 스택 (VPC, 내부 ALB, EC2, CloudFront VPC 오리진, SSM)
│   ├── package.json
│   ├── tsconfig.json
│   └── cdk.json
│
├── claude-code-setup/                # VSCode Server 내 Claude Code 환경 설정
│   ├── 01-setup-bedrock-env.sh   #   Bedrock 환경변수 설정
│   ├── 02-setup-vscode-settings.sh #  VS Code Extension 설정
│   ├── 03-setup-plugins-and-mcp.sh #  플러그인 + MCP 서버 설치
│   ├── 04-update-claude.sh       #   Claude Code 업데이트
│   ├── 05-setup-custom-plugin.sh #   커스텀 플러그인 설치
│   ├── 06-switch-mode.sh         #   C4E / Anthropic API / Bedrock 모드 전환
│   ├── 07-setup-aws-skills.sh    #   외부 저장소의 AWS 스킬 설치
│   ├── 08-setup-claude-hud.sh    #   claude-hud statusLine HUD 설치/설정
│   ├── mcp-toggle.sh             #   MCP 서버 ON/OFF TUI
│   └── CLAUDE_SETUP.md           #   상세 설정 가이드
│
├── codex-cli-setup/             # OpenAI / Amazon Bedrock용 Codex CLI 설정
│   ├── 01-setup-env.sh          #   Provider별 API 키와 환경변수 설정
│   ├── 02-setup-mcp-servers.sh  #   AWS MCP 서버 등록 (config.toml)
│   ├── 03-update-codex.sh       #   Codex CLI 설치/업데이트
│   └── CODEX_SETUP.md           #   상세 설정 가이드
│
├── gemini-cli-setup/            # Gemini CLI 설정
│   ├── 01-setup-env.sh          #   API 키 또는 Vertex AI, 모델 설정
│   ├── 02-setup-mcp-servers.sh  #   AWS MCP 서버 등록 (settings.json)
│   ├── 03-update-gemini.sh      #   Gemini CLI 설치/업데이트
│   └── GEMINI_SETUP.md          #   상세 설정 가이드
│
├── kiro-cli-setup/              # VSCode Server 내 Kiro CLI 환경 설정
│   ├── 01-setup-auth.sh          #   브라우저/디바이스 플로우 인증
│   ├── 02-setup-model.sh         #   기본 모델 선택 (auto/Claude/서드파티)
│   ├── 03-setup-mcp-servers.sh   #   MCP 서버 설정 (mcp.json)
│   ├── 04-update-kiro.sh         #   Kiro CLI 업데이트
│   ├── 05-install-skills.sh      #   Kiro CLI 스킬 설치 (36개)
│   └── KIRO_SETUP.md             #   상세 설정 가이드
│
├── templates/                    # 대체 CloudFormation 템플릿 (모두 CloudFront VPC 오리진, 퍼블릭 오리진 없음)
│   ├── vscode_existing_vpc.yaml  #   기존 VPC 배포 (Private Subnet 2개 필요)
│   ├── vscode_secure.yml         #   새 VPC + 내부 ALB + TGW Attach 서브넷, 비밀번호는 Secrets Manager
│   ├── ec2vscode.yaml            #   기존 VPC, ALB 없이 CloudFront → VPC 오리진 → EC2 (Amazon Linux 2023)
│   └── ec2vscode_ubuntu.yaml     #   위와 동일 구조 (Ubuntu 24.04)
│
└── legacy/                       # 이전 배포 스크립트
    └── deploy_vscode_existing_vpc.sh # 기존 VPC 배포 스크립트 (templates/vscode_existing_vpc.yaml 사용)
```
