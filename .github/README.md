# GitHub Actions & CI/CD (`.github/`)

This directory contains GitHub Actions automation workflows for building the KitchenOS Flutter Android APK and deploying the AWS SAM serverless backend.

## Contents

- [`workflows/build-and-sync-apk.yml`](workflows/build-and-sync-apk.yml) — Builds the release Flutter APK from `flutterapp/`, signs it, and publishes it to GitHub Releases. Supports manual `workflow_dispatch` with `bump_type` (`auto`, `patch`, `minor`) and triggers on pushes to `flutterapp/**`.
- [`workflows/deploy-aws-backend.yml`](workflows/deploy-aws-backend.yml) — Builds and deploys all 4 AWS Lambda functions and infrastructure from `aws/`. Supports `workflow_dispatch` with `deploy_mode` (`sam` for full CloudFormation/SAM deploy or `fast_lambda` for quick code-only Lambda updates) and triggers on pushes to `aws/**`.

> **Note:** Both workflows currently list `work-from-8e09dc8`, `admin-portal`, and `main` under `on.push.branches`. Add `production` if you want automatic CI/CD runs on pushes to the `production` branch.
