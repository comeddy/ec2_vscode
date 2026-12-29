#!/usr/bin/env node
import 'source-map-support/register';
import * as cdk from 'aws-cdk-lib';
import { VscodeStack } from '../lib/vscode-stack';

const app = new cdk.App();

const env = {
  account: process.env.CDK_DEFAULT_ACCOUNT,
  region: process.env.CDK_DEFAULT_REGION || 'ap-northeast-2',
};

// The same stack name works in every region. Override it only to deploy a second
// stack in one region. The construct ID stays the same.
const stackName = process.env.STACK_NAME || 'VscodeServerStack';

new VscodeStack(app, 'VscodeServerStack', {
  stackName,
  env,
  description: 'Secure VSCode Server - CloudFront VPC Origin, Internal ALB, Private EC2 with Claude Code',
});

app.synth();
