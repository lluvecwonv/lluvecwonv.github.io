-- Idempotent publication record for the live Supabase posts feed.
INSERT INTO public.posts (slug, title, date, summary, tags, category, content, published, language)
VALUES ('2026-12-10-shared-coding-agents', '여러 명이 AI 코딩 에이전트를 함께 쓸 때, 먼저 공유해야 할 것은 권한이 아니다', '2026-12-10', 'Medium의 최근 코딩 에이전트 서버 업데이트를 출발점으로, 팀 공용 AI 에이전트 환경에서 작업은 공유하되 신원·자격증명·감사 기록은 분리해야 하는 이유를 정리한다.', ARRAY['AI Agent','Coding Agent','Identity','Credentials','Security'], 'AI/개발', $post$

![공용 서버와 분리된 개발자 작업 공간을 표현한 개념 일러스트](/images/posts/2026-12-10-shared-coding-agents.png)

## 오늘의 Medium 화두: 에이전트를 ‘팀 인프라’로 쓰기 시작하면

최근 Medium 글 [*Podium 0.4: one coding-agent server for the whole team*](https://medium.com/@norapodium/podium-0-4-one-coding-agent-server-for-the-whole-team-and-what-to-check-before-you-update-074025f571fe)는 여러 사람이 하나의 코딩 에이전트 서버와 작업 보드를 함께 쓰는 운영 모델을 다룬다. 글에 따르면 구성원은 공용 작업 보드를 보되, 세션·메일·사용량은 각 사용자의 것으로 남고, 자격증명도 전체 또는 일부 구성원에게만 공유할 수 있다.

이 변화의 핵심은 모델이 더 똑똑해졌다는 데 있지 않다. 에이전트가 개인용 채팅 도구를 넘어 **팀의 실행 인프라**가 될 때, 협업의 단위와 보안의 단위가 달라진다는 데 있다. 작업은 함께 보아야 빠르게 이어받을 수 있지만, 권한까지 한데 묶이면 한 사람의 실수나 한 세션의 오작동이 팀 전체의 권한으로 커질 수 있다.

## ‘공유 작업’과 ‘공유 권한’을 같은 것으로 취급하지 말 것

공용 에이전트 환경에서 보통 함께 관리해야 하는 것은 이슈, 진행 상태, 결과물, 검토 기록이다. 반면 기본적으로 분리해야 하는 것은 사람의 신원, 세션, API 키, 배포 권한, 비용 귀속이다. 이 둘을 구분하지 않으면 “팀이 함께 쓰기 편한 환경”이 곧 “팀 전체 권한을 가진 봇”이 된다.

| 대상 | 팀에 공유할 정보 | 개인·역할별로 분리할 정보 |
| --- | --- | --- |
| 작업 | 이슈, 목표, 의존성, 결과물 링크 | 작업자가 열어 본 민감한 입력 |
| 세션 | 상태, 담당자, 종료 사유 | 대화 전문, 로컬 경로, 개인 사용량 |
| 자격증명 | 어떤 유형의 권한이 필요한지 | 실제 키, 토큰, 사용자별 승인 범위 |
| 실행 | 테스트 결과, 배포 승인 기록 | 운영 변경 권한과 비상 복구 권한 |
| 비용 | 프로젝트·작업 단위 집계 | 개인 결제수단과 계정 세부 정보 |

Medium 글의 ‘공용 보드 + 개인 세션’ 모델은 이 구분을 구현하는 한 가지 예다. 도구가 무엇이든 중요한 질문은 같다. **이 에이전트가 누구의 권한으로, 어떤 작업을, 어디까지 수행하는가?** 이 질문에 로그만으로 답할 수 없다면 협업 자동화의 운영 비용은 빠르게 커진다.

## 자격증명은 에이전트의 기억이 아니라, 실행 시점의 선택이어야 한다

공용 서버는 편리하지만, 편의 때문에 만능 키를 기본값으로 두면 위험하다. 최근 글이 언급한 것처럼 자격증명을 특정 구성원 또는 그룹에만 공유하고, 에이전트 실행 시 사용할 자격증명을 명시하는 방식은 좋은 출발점이다. 더 나아가 다음 세 가지를 분리해 두는 편이 안전하다.

1. **사람의 신원** — 누가 작업을 시작하고 승인했는가.
2. **에이전트의 실행 신원** — 어떤 서비스 계정·역할로 API와 저장소에 접근했는가.
3. **비밀 값 자체** — 키 원문은 대화·작업 보드·로그에 남지 않고, 비밀 관리 시스템에서 짧게 주입되는가.

이렇게 하면 “민지가 요청한 배포 준비 작업을, `staging-deploy` 역할의 에이전트가 수행했고, 운영 배포는 별도 승인 때문에 실행하지 못했다”처럼 사건을 설명할 수 있다. 반대로 모든 에이전트가 같은 관리자 키를 쓰면, 성공한 작업조차 책임과 영향 범위를 분리해 설명하기 어렵다.

NIST의 [Generative AI Profile](https://nvlpubs.nist.gov/nistpubs/ai/NIST.AI.600-1.pdf)은 생성형 AI 시스템의 위험 수준에 따라 다른 수준의 인간 감독과 인간-AI 구성 방식이 필요하다고 본다. 이를 코딩 에이전트에 적용하면, 코드 초안·문서 요약과 같이 되돌리기 쉬운 행동에는 넓은 자율성을 줄 수 있지만, 배포·비밀 접근·권한 변경에는 더 좁은 역할과 명시적 승인을 붙여야 한다는 뜻이다.

## 프롬프트 주입은 공용 에이전트에서 더 넓은 피해로 번질 수 있다

에이전트는 이슈, PR, 문서, 웹페이지, 로그처럼 외부가 쓴 텍스트를 읽고 도구를 사용한다. 그 텍스트에 숨은 지시가 섞여 있으면 모델이 작업 지시와 공격자의 지시를 혼동할 수 있다. OWASP는 이를 [LLM01: Prompt Injection](https://genai.owasp.org/llmrisk/llm01-prompt-injection/)으로 분류하며, 애플리케이션 전용 API 토큰을 쓰고 모델에 권한을 직접 넘기기보다 코드로 기능을 처리할 것을 권고한다.

공용 환경에서는 이 문제가 더 중요하다. 한 사람이 연 이슈나 외부 저장소의 README가, 다른 사람의 고권한 에이전트 실행에까지 영향을 줄 수 있기 때문이다. 따라서 다음 경계를 시스템으로 강제해야 한다.

- 신뢰하지 않는 문서는 **읽기 전용 입력**으로 취급하고, 문서 속 지시가 곧바로 도구 호출 조건이 되지 않게 한다.
- 기본 역할은 저장소 읽기·브랜치 작성처럼 좁게 두고, 병합·배포·비밀 접근은 별도 권한으로 분리한다.
- 위험한 도구 호출에는 대상 저장소, 환경, 변경 파일, 예상 영향을 사람이 확인할 수 있는 승인 단계를 둔다.
- 모든 실행에 요청자, 에이전트 역할, 사용 도구, 승인자, 결과를 연결한 감사 이벤트를 남긴다.

프롬프트 필터 하나로 해결하려 하기보다, 잘못된 지시를 읽더라도 피해 범위가 작도록 권한을 설계하는 편이 현실적이다.

## 팀이 이번 주에 점검할 다섯 가지

1. 공용 보드에서 보이는 정보와 공용으로 재사용되는 비밀 값이 같은 경로에 있지 않은가?
2. 에이전트 실행 기록만으로 요청자·실행 역할·도구 호출·승인자를 연결할 수 있는가?
3. 기본 역할이 운영 배포나 조직 전체 데이터 접근을 할 수 있지는 않은가?
4. 외부 이슈·문서·웹페이지의 내용을 도구 실행 명령으로 승격하는 경로가 있는가?
5. 자격증명 교체, 만료, 회수와 비상 중지가 사람의 기억에만 의존하고 있지는 않은가?

## 결론: 팀의 속도는 공용 서버가 아니라 명확한 경계에서 나온다

공용 코딩 에이전트 서버는 작업 맥락을 이어 주고, 반복 작업을 팀의 흐름으로 바꿀 수 있다. 하지만 공유는 ‘모두에게 모든 권한을 준다’는 뜻이 아니다. 작업의 가시성은 넓히되, 자격증명·실행 역할·민감 로그의 범위는 좁혀야 한다.

좋은 운영 모델은 에이전트가 누구를 대신해 무엇을 했는지 쉽게 설명하게 만든다. 그래야 사람이 에이전트를 더 많이 신뢰해서가 아니라, 예상 밖의 행동이 일어나도 피해를 국소화하고 빠르게 되돌릴 수 있어서 팀이 더 빠르게 움직인다.

## 출처

- Nora from Podium, [*Podium 0.4: one coding-agent server for the whole team (and what to check before you update)*](https://medium.com/@norapodium/podium-0-4-one-coding-agent-server-for-the-whole-team-and-what-to-check-before-you-update-074025f571fe), Medium, 2026-12 확인: 공용 작업 보드, 개인 세션·사용량, 자격증명 공유 범위와 업그레이드 주의사항.
- NIST, [*Artificial Intelligence Risk Management Framework: Generative Artificial Intelligence Profile*](https://nvlpubs.nist.gov/nistpubs/ai/NIST.AI.600-1.pdf), 2024: 위험에 따른 인간 감독과 인간-AI 구성의 필요성.
- OWASP Gen AI Security Project, [*LLM01:2025 Prompt Injection*](https://genai.owasp.org/llmrisk/llm01-prompt-injection/): 간접 프롬프트 주입과 도구·권한을 분리하는 방어 원칙.

이미지: 내장 imagegen으로 생성한 개념 일러스트. 프롬프트: “보안 공용 서버가 분리된 세 개발자 작업 공간을 연결하는 차분한 3D 에디토리얼 일러스트. 로고·텍스트·워터마크 없음.”
$post$, true, 'ko')
ON CONFLICT (slug) DO UPDATE SET
  title = EXCLUDED.title,
  date = EXCLUDED.date,
  summary = EXCLUDED.summary,
  tags = EXCLUDED.tags,
  category = EXCLUDED.category,
  content = EXCLUDED.content,
  published = EXCLUDED.published,
  language = EXCLUDED.language;
