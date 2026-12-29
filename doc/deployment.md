# 배포 상세 가이드

처음 배포한다면 [README의 빠른 시작](../README.md#빠른-시작)부터 보세요. 이 문서는 기존 VPC, CloudFormation 직접 배포, 업데이트, 삭제를 다룹니다.

- [준비물](#준비물)
- [배포 전에 알아 둘 것](#배포-전에-알아-둘-것)
- [CloudFormation 직접 배포](#cloudformation-직접-배포)
- [파라미터](#파라미터)
- [출력](#출력)
- [스택 삭제](#스택-삭제)

## 준비물

- AWS CLI 설치 및 적절한 권한 (CloudFormation, EC2, ELB, CloudFront, IAM, SSM, S3, Secrets Manager)
- Node.js 20+ / npm
- git, Python3
- (CDK 배포 시) CDK CLI가 없으면 스크립트에서 `sudo npm install -g aws-cdk` 실행

## 배포 전에 알아 둘 것

### 준비할 것

- <strong>인스턴스 타입</strong>: 배포 방식마다 CPU 아키텍처가 정해져 있습니다. 다른 아키텍처를 고르면 동작하지 않습니다.
  - CDK 배포: ARM64 (`t4g`, `m7g`, `r7g` 계열)
  - `vscode_server_secure.yaml`: x86_64 (`t3`, `m7i` 계열)
- <strong>VPC 조건</strong>: VPC 오리진에는 아래 두 가지가 필요합니다. 새 VPC는 스택이 조건에 맞게 만듭니다. 기존 VPC를 고르면 `deploy_vscode.sh`가 Internet Gateway를 확인합니다.
  - VPC에 Internet Gateway가 연결되어 있어야 합니다. CloudFront가 요구하는 조건일 뿐, 오리진 트래픽이 Internet Gateway를 지나가지는 않습니다.
  - 내부 ALB를 둘 Private Subnet이 서로 다른 AZ에 2개 있고, 여유 IP 주소가 있어야 합니다.
- <strong>VPC Block Public Access(BPA)</strong>: 계정에서 BPA를 쓰고 있으면 VPC 오리진이 놓이는 Private Subnet에 BPA 예외(exclusion)가 있어야 합니다. 없으면 배포가 `Block Public Access enabled` 오류로 실패합니다.
  - 새 VPC로 배포: 스택이 예외를 만듭니다. 따로 할 일이 없습니다.
  - 기존 VPC에 배포: 스택이 예외를 만들지 않습니다. `CreateBpaExclusion=true`를 지정하세요 (CDK는 `-c createBpaExclusion=true`). 배포 스크립트는 BPA를 감지해 만들지 물어봅니다. 서브넷에 예외가 이미 있으면 지정하지 않습니다.
  - 예외가 있어도 서브넷은 Private Subnet 그대로입니다. Internet Gateway로 가는 경로는 생기지 않습니다.
- <strong>AZ</strong>: 일부 AZ는 VPC 오리진을 지원하지 않습니다 (예: `us-east-1`의 `use1-az3`, `ap-northeast-1`의 `apne1-az3`). 새 VPC는 이름순으로 앞의 AZ 2개를 쓰고, 그 AZ가 미지원이면 `deploy_vscode.sh`가 경고합니다. 전체 목록은 [Supported AWS Regions for VPC origins](https://docs.aws.amazon.com/AmazonCloudFront/latest/DeveloperGuide/private-content-vpc-origins.html)에 있습니다.
- <strong>CDK로 기존 VPC에 배포</strong>: `deploy_vscode.sh`를 쓰세요. `ExistingVpcId` 파라미터만으로는 기존 VPC로 바뀌지 않습니다. 스크립트가 함께 넘기는 `useExistingVpc` / `vpcId` 컨텍스트가 필요합니다.

### 배포하는 동안

- <strong>소요 시간</strong>: 15~25분 걸립니다. VPC 오리진 생성에만 최대 15분이 걸립니다.
- <strong>설치 중 재부팅</strong>: 계정에 새 인스턴스를 자동으로 패치하는 설정이 있으면 설치 도중 EC2가 재부팅될 수 있습니다. 그래도 설치는 다음 부팅에서 자동으로 이어집니다.
  - 설치가 끝나기 전에는 CloudFront URL에서 접속 오류(502)가 날 수 있습니다.
  - 진행 상황은 EC2의 `/var/log/user-data.log`에서 봅니다.
  - `/var/lib/vscode-setup.done` 파일이 있으면 설치가 끝난 것입니다.
  - ECS용 템플릿에는 이 기능이 없습니다.

### 이미 배포한 스택을 업데이트할 때

- <strong>리소스 교체</strong>: ALB, 대상 그룹, 리스너가 새로 만들어지고 CloudFront 오리진이 바뀝니다. 스택 밖에서 손으로 바꾼 설정(대체 도메인, 인증서, 추가 리스너 규칙 등)은 사라질 수 있습니다. 먼저 `cdk diff`로 확인하세요.
- <strong>IAM Role 이름</strong>: 새 스택의 Role 이름에는 리전이 들어갑니다. `deploy_vscode.sh`는 이미 배포한 스택의 Role 이름을 찾아 그대로 유지합니다. `cdk diff`나 `cdk deploy`를 직접 실행할 때는 아래처럼 기존 이름을 찾아 `ROLE_NAME`으로 지정하세요. 지정하지 않으면 Role이 교체되어 직접 붙인 정책이 사라집니다.

  ```bash
  export STACK_NAME=VscodeServerStack   # 배포할 때 쓴 스택 이름
  export REGION=ap-northeast-2          # 배포한 리전
  export ROLE_NAME=$(aws cloudformation describe-stack-resources --stack-name "$STACK_NAME" --region "$REGION" \
    --query "StackResources[?ends_with(PhysicalResourceId, '-VSCode-Role')].PhysicalResourceId" --output text)
  echo "$ROLE_NAME"                     # 비어 있으면 진행하지 마세요
  ```

- <strong>비밀번호</strong>: 실행 중인 code-server는 예전 비밀번호를 그대로 씁니다. 설치 스크립트가 인스턴스의 첫 부팅 때만 비밀번호를 읽기 때문입니다.
  - 그래서 `PasswordCommand`가 보여 주는 값과 실제 비밀번호가 다릅니다.
  - 맞추려면 인스턴스를 교체하거나 `~/.config/code-server/config.yaml`을 직접 고칩니다.

## CloudFormation 직접 배포

아래 예시는 서울 리전과 기본 x86_64 인스턴스(`m7i.2xlarge`)를 사용합니다.
다른 리전으로 변경할 때는 해당 리전의 `AvailabilityZoneA` / `AvailabilityZoneB`도 함께 지정합니다.

```bash
# 스택 이름과 리전. CDK로 배포한 스택과 다른 이름을 쓰세요 (같으면 그 스택을 덮어씁니다)
export STACK_NAME=mgmt-vpc
export REGION=ap-northeast-2

# CloudFront Prefix List ID 조회 (내부 ALB Security Group의 유일한 인바운드 소스)
CF_PREFIX_LIST_ID=$(aws ec2 describe-managed-prefix-lists \
  --query "PrefixLists[?PrefixListName=='com.amazonaws.global.cloudfront.origin-facing'].PrefixListId" \
  --output text --region "$REGION")

# 스택 배포
aws cloudformation deploy \
  --stack-name "$STACK_NAME" \
  --template-file vscode_server_secure.yaml \
  --capabilities CAPABILITY_NAMED_IAM \
  --parameter-overrides \
    CloudFrontPrefixListId="$CF_PREFIX_LIST_ID" \
  --region "$REGION"

# CloudFront URL 확인
aws cloudformation describe-stacks \
  --stack-name "$STACK_NAME" \
  --query "Stacks[0].Outputs[?OutputKey=='CloudFrontURL'].OutputValue" \
  --output text --region "$REGION"

# 비밀번호 조회 명령 확인 (출력된 명령을 실행하면 비밀번호가 나옵니다)
aws cloudformation describe-stacks \
  --stack-name "$STACK_NAME" \
  --query "Stacks[0].Outputs[?OutputKey=='PasswordCommand'].OutputValue" \
  --output text --region "$REGION"
```

### 대체 템플릿

`templates/` 아래의 다음 템플릿도 CloudFront VPC 오리진 구조이고, 비밀번호를 Secrets Manager에 둡니다.

| 템플릿 | 경로 | VPC | 필수 파라미터 |
|--------|------|-----|---------------|
| `vscode_secure.yml` | CloudFront → VPC 오리진 → 내부 ALB → EC2 | 새로 생성 (TGW Attach 서브넷 포함) | `CloudFrontPrefixListId` |
| `ec2vscode.yaml` (Amazon Linux 2023) | CloudFront → VPC 오리진 → EC2 (ALB 없음) | 기존 VPC 사용 | `VpcId`, `PrivateSubnetId`, `CloudFrontPrefixListId` |
| `ec2vscode_ubuntu.yaml` (Ubuntu 24.04) | 위와 같음 | 기존 VPC 사용 | 위와 같음 |

```bash
# 예: 기존 VPC의 Private Subnet에 단일 인스턴스 배포
# REGION과 CF_PREFIX_LIST_ID는 위 예시에서 설정한 값을 씁니다. 스택 이름은 새로 정합니다
export STACK_NAME=my-vscode-single

aws cloudformation deploy \
  --region "$REGION" \
  --template-file templates/ec2vscode.yaml \
  --stack-name "$STACK_NAME" \
  --parameter-overrides \
    VpcId="vpc-xxxxxxxx" \
    PrivateSubnetId="subnet-xxxxxxxx" \
    CloudFrontPrefixListId="$CF_PREFIX_LIST_ID" \
  --capabilities CAPABILITY_IAM

# 비밀번호 조회 (스택 출력 PasswordCommand와 동일)
aws secretsmanager get-secret-value --region "$REGION" \
  --secret-id "$(aws cloudformation describe-stack-resource --region "$REGION" \
      --stack-name "$STACK_NAME" --logical-resource-id VSCodePasswordSecret \
      --query 'StackResourceDetail.PhysicalResourceId' --output text)" \
  --query SecretString --output text
```

- <strong>서브넷</strong>: `ec2vscode*.yaml`에 지정하는 서브넷은 NAT 등으로 아웃바운드 인터넷이 되는 Private Subnet이어야 합니다. 부팅할 때 code-server와 패키지를 내려받기 때문입니다.
- <strong>VPC BPA</strong>: 계정에서 VPC BPA를 쓰고 그 서브넷에 예외가 없으면 `CreateBpaExclusion=true`를 추가합니다. 자세한 내용은 [배포 전에 알아 둘 것](#배포-전에-알아-둘-것)을 보세요.
- <strong>접근 경로</strong>: 세 템플릿 모두 SSH(22) 규칙, 퍼블릭 IP, `AdministratorAccess`가 없습니다. 셸 접속은 SSM Session Manager를 씁니다.
- <strong>검증</strong>: 세 템플릿 모두 `us-west-2`에 실제로 배포해 확인했습니다 (2026-12). CloudFront로 접속과 로그인이 되고, 오리진에는 인터넷에서 직접 닿지 않습니다.

## 파라미터

주요 파라미터는 배포 방식에 따라 다음과 같습니다.

| 파라미터 | CDK 기본값 | CloudFormation 직접 배포 기본값 |
|---------|------------|-------------------------------|
| CloudFrontPrefixListId | 필수, 배포 스크립트가 조회. 내부 ALB의 유일한 인바운드 소스 | 필수, 배포 리전에서 조회 |
| InstanceType | `t4g.2xlarge` (현재 ARM64 AMI) | `m7i.2xlarge` (현재 x86_64 AMI) |
| CreateBpaExclusion | 컨텍스트 `createBpaExclusion`. 새 VPC는 `true`, 기존 VPC는 `false` | `true` (기존 VPC용 템플릿은 `false`) |
| 비밀번호 | 파라미터 없음. Secrets Manager가 생성 | 파라미터 없음. Secrets Manager가 생성 |
| ExistingVpcId | 빈 문자열. 기존 VPC로 바꾸려면 `useExistingVpc` / `vpcId` 컨텍스트도 필요 | 미지원 |
| VpcName | `mgmt-vpc` | 미지원 |
| AvailabilityZoneA / B | CDK가 선택 | `ap-northeast-2a` / `ap-northeast-2b` |
| AmazonLinux2023AmiId | CDK가 ARM64 AMI 조회 | `/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-6.1-x86_64` |

## 출력

| CDK Output | CloudFormation Output | 설명 |
|------------|-----------------------|------|
| VPCId | VPCId | VPC ID |
| CloudFrontURL | CloudFrontURL | VSCode Server 접속 URL (HTTPS) |
| InstanceId | VSCodeServerInstanceId | EC2 Instance ID (SSM 접속용) |
| PrivateIP | VSCodeServerPrivateIP | EC2 Private IP |
| InternalALBEndpoint | InternalALBEndpoint | 내부 ALB DNS. 사설 IP로만 해석되어 인터넷에서 접근할 수 없음 |
| VpcOriginId | VpcOriginId | CloudFront VPC 오리진 ID |
| PasswordCommand | PasswordCommand | code-server 비밀번호를 출력하는 명령 (`secretsmanager:GetSecretValue` 권한 필요) |
| SSMAccess | AccessInstructions | SSM 접속 명령 또는 접속 안내 |

## 스택 삭제

### CDK 배포 삭제

먼저 배포할 때 쓴 스택 이름과 리전을 설정합니다. 값이 다르면 다른 스택이 삭제될 수 있으니 꼭 확인하세요.

```bash
export STACK_NAME=VscodeServerStack   # 배포할 때 쓴 스택 이름
export REGION=ap-northeast-2          # 배포한 리전
```

그다음 두 방법 중 하나로 삭제합니다.

```bash
# 방법 1: AWS CLI
aws cloudformation delete-stack --stack-name "$STACK_NAME" --region "$REGION"
```

```bash
# 방법 2: CDK CLI (삭제할 스택은 STACK_NAME 환경변수로 정해집니다. 이 앱의 스택은 하나뿐입니다)
cd ~/ec2_vscode/infra-cdk
npm install
AWS_REGION="$REGION" npx cdk destroy --all --region "$REGION" --force
```

> CloudFront 배포와 VPC 오리진이 포함되어 있어 삭제에 10~15분 이상 걸릴 수 있습니다.

### CDK Bootstrap 리소스 정리 (선택)

스택 삭제 후에도 CDK bootstrap 리소스(`CDKToolkit` 스택, S3 버킷)는 남아있습니다.
더 이상 CDK를 사용하지 않는다면 정리할 수 있습니다.

```bash
# 먼저 S3 콘솔의 "비우기"로 모든 객체 버전과 삭제 마커를 제거합니다.
# 버전 관리 버킷은 aws s3 rm --recursive만으로 완전히 비워지지 않습니다.
# 비우기가 끝난 버킷 삭제
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
aws s3api delete-bucket --bucket "cdk-hnb659fds-assets-${ACCOUNT_ID}-${REGION}" --region "$REGION"

# CDKToolkit 스택 삭제
aws cloudformation delete-stack --stack-name CDKToolkit --region "$REGION"
```

기본 bootstrap 템플릿의 S3 자산 버킷에는 `Retain`이 설정되어 있어 스택 삭제 후에도 보존됩니다.
사용을 종료했다면 ECR 자산 저장소 등 다른 리소스가 남아 있는지도 확인합니다.
참고: [CDK bootstrap 템플릿](https://github.com/aws/aws-cdk-cli/blob/main/packages/aws-cdk/lib/api/bootstrap/bootstrap-template.yaml), [S3 버전 관리 버킷 비우기](https://docs.aws.amazon.com/AmazonS3/latest/userguide/empty-bucket.html).

### CloudFormation 직접 배포 삭제

```bash
export STACK_NAME=mgmt-vpc     # 배포할 때 쓴 스택 이름 (대체 템플릿 예시는 my-vscode-single)
export REGION=ap-northeast-2   # 배포한 리전
aws cloudformation delete-stack --stack-name "$STACK_NAME" --region "$REGION"
```
