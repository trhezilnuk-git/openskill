# Skill Excludes

`install.sh`가 다른 툴 디렉토리(`~/.agents/skills`, `~/.gemini/antigravity/skills`, `~/.cursor/skills`, `<프로젝트>/.agents/skills`, 스킬 폴더형의 `.claude/skills`)에 **링크하지 않는** 스킬 목록이다. 형식은 한 줄에 `- <저장소>/<스킬 이름>`이며, 이 형식의 줄만 읽는다(`lib/common.sh`의 `skill_excluded`).

- 이유: Codex의 스킬 예산 초과(`Exceeded skills context budget`)를 줄이고, 쓰지 않는 분야의 스킬을 빼기 위해서다(2026-10-25 결정).
- Claude는 ECC를 플러그인(`ecc@ecc`)으로 설치하므로 플러그인 안의 스킬은 빠지지 않는다. Claude에서는 그대로 `ecc:<스킬>`로 보인다.
- 다시 넣으려면 해당 줄을 지우고 `./install.sh --link-only`를 실행한다. 이미 만들어진 링크는 지우지 않으므로, 빼려면 `./uninstall.sh` 후 다시 설치한다.

## Django (5)

- ECC/django-celery
- ECC/django-patterns
- ECC/django-security
- ECC/django-tdd
- ECC/django-verification

## 기타 언어 (21)

- ECC/golang-patterns
- ECC/golang-testing
- ECC/rust-patterns
- ECC/rust-testing
- ECC/cpp-coding-standards
- ECC/cpp-testing
- ECC/csharp-testing
- ECC/dotnet-patterns
- ECC/fsharp-testing
- ECC/perl-patterns
- ECC/perl-security
- ECC/perl-testing
- ECC/laravel-patterns
- ECC/laravel-plugin-discovery
- ECC/laravel-security
- ECC/laravel-tdd
- ECC/laravel-verification
- ECC/rails-patterns
- ECC/dart-flutter-patterns
- ECC/flutter-dart-code-review
- ECC/tinystruct-patterns

## 네트워크 / 홈랩 (10)

- ECC/cisco-ios-patterns
- ECC/netmiko-ssh-automation
- ECC/network-bgp-diagnostics
- ECC/network-config-validation
- ECC/network-interface-health
- ECC/homelab-network-readiness
- ECC/homelab-network-setup
- ECC/homelab-pihole-dns
- ECC/homelab-vlan-segmentation
- ECC/homelab-wireguard-vpn

## ML / 벤치마크 / 리서치 (13)

- ECC/benchmark
- ECC/benchmark-methodology
- ECC/benchmark-optimization-loop
- ECC/ml-adoption-playbook
- ECC/mle-workflow
- ECC/recsys-pipeline-architect
- ECC/ito-baskets
- ECC/ito-compute
- ECC/ito-inference
- ECC/ito-training
- ECC/exa-search
- ECC/deep-research
- ECC/data-scraper-agent

## 콘텐츠 / 마케팅 / 비즈니스 (34)

- ECC/article-writing
- ECC/content-engine
- ECC/crosspost
- ECC/social-publisher
- ECC/social-graph-ranker
- ECC/seo
- ECC/marketing-campaign
- ECC/market-research
- ECC/competitive-platform-analysis
- ECC/competitive-report-structure
- ECC/lead-intelligence
- ECC/investor-materials
- ECC/investor-outreach
- ECC/product-capability
- ECC/product-lens
- ECC/growth-log
- ECC/connections-optimizer
- ECC/email-ops
- ECC/messages-ops
- ECC/mailtrap-email-integration
- ECC/unified-notifications-ops
- ECC/google-workspace-ops
- ECC/x-api
- ECC/counterparty-channel-discipline
- ECC/research-ops
- ECC/customer-billing-ops
- ECC/finance-billing-ops
- ECC/master-agreement-generator
- ECC/esign-field-placement
- ECC/nutrient-document-processing
- ECC/visa-doc-translate
- ECC/prediction-market-oracle-research
- ECC/prediction-market-risk-review
- ECC/bengali-nlp

## 산업 운영 / 의료 / 과학 (16)

- ECC/carrier-relationship-management
- ECC/customs-trade-compliance
- ECC/energy-procurement
- ECC/inventory-demand-planning
- ECC/logistics-exception-management
- ECC/production-scheduling
- ECC/quality-nonconformance
- ECC/returns-reverse-logistics
- ECC/healthcare-cdss-patterns
- ECC/healthcare-emr-patterns
- ECC/healthcare-eval-harness
- ECC/scientific-db-pubmed-database
- ECC/scientific-db-uspto-database
- ECC/scientific-pkg-gget
- ECC/scientific-thinking-literature-review
- ECC/scientific-thinking-scholar-evaluation

