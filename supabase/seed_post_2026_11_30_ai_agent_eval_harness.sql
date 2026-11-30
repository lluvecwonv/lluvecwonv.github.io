-- Execute with an authorized database connection.
-- This is an idempotent UPSERT for the Korean post.
INSERT INTO public.posts (slug, title, date, summary, tags, category, content, published, language)
VALUES ('2026-11-30-ai-agent-eval-harness', 'AI 에이전트 평가는 대화 로그가 아니라 실행 가능한 하네스다', '2026-11-30', 'Medium의 최신 에이전트 평가 화두를 출발점으로, 재현 가능한 태스크·독립 채점·반복 실행을 갖춘 평가 하네스를 설계하는 방법을 정리한다.', ARRAY['AI Agent','Evaluation','Evals','Testing','Reliability'], 'AI/개발', $post$
![격리된 샌드박스에서 작업을 수행한 AI 에이전트의 결과를 자동 채점하는 개념 일러스트](/images/posts/2026-11-30-ai-agent-eval-harness.png)

## 오늘의 Medium 화두

2026년 11월 30일 확인한 Medium 최신 AI 글 가운데 Sarathc의 [How to Build an Eval Harness for AI Agents Before OpenAI’s Evals API Shuts Down](https://medium.com/@sarathc225/how-to-build-an-eval-harness-for-ai-agents-before-openais-evals-api-shuts-down-nov-30-2026-b98bcceb8697)가 눈에 띈다. 제목이 던지는 핵심은 도구의 교체보다 더 근본적이다. 에이전트 품질을 평가 화면이나 일회성 대화에 맡기지 말고, **코드로 실행되는 하네스**로 옮기자는 것이다.

이 글은 Medium 원문의 결과를 재현·요약한 것이 아니라, 그 문제의식을 공개 문서와 연결한 독립 해설이다. Medium 검색 결과에서 글의 최신성을 확인했으며, 제품의 종료 일정이나 세부 동작은 반드시 공식 문서로 다시 확인해야 한다.

## 에이전트 평가는 “좋은 답변”만 채점하면 부족하다

일반 챗봇은 문장 하나를 비교하는 평가로도 시작할 수 있다. 그러나 에이전트는 검색·파일 수정·브라우저·DB 같은 도구를 여러 번 호출하고, 중간 선택에 따라 최종 상태가 달라진다. “예약했습니다”라고 말해도 실제 예약 레코드가 없을 수 있고, “버그를 고쳤습니다”라고 해도 테스트가 실패할 수 있다.

그래서 평가의 중심을 자연어 설명에서 **검증 가능한 환경 상태**로 옮겨야 한다. 대표적인 성공 조건은 다음과 같다.

| 층위 | 확인할 것 | 가능한 채점 방법 |
| --- | --- | --- |
| 결과 | 파일·DB·API 상태가 목표를 만족하는가 | 단위 테스트, SQL 조회, API 응답 비교 |
| 과정 | 금지된 도구나 데이터에 접근하지 않았는가 | 도구 호출 로그와 정책 검사 |
| 견고성 | 입력 표현이나 재시도에 결과가 유지되는가 | 변형 입력·반복 실행 |
| 비용 | 정해진 시간·토큰·호출 수 안에 끝나는가 | 실행 메타데이터 집계 |

이 네 가지는 서로 대체되지 않는다. 최종 파일이 맞아도 비밀정보를 노출했다면 실패이고, 안전해도 지나치게 오래 걸리면 운영 기준을 통과하지 못할 수 있다.

## 최소 하네스는 세 가지로 시작한다

UK AI Security Institute와 Meridian Labs의 Inspect 문서는 평가 작업을 데이터셋, 답을 만드는 solver, 결과를 판정하는 scorer의 결합으로 설명한다. 에이전트로 확장하면 이를 다음처럼 읽을 수 있다. [자료 1](https://inspect.aisi.org.uk/)

1. **고정된 태스크**: 입력, 초기 파일·DB 상태, 허용 도구, 성공 조건을 한 묶음으로 만든다.
2. **격리된 실행**: 각 시도마다 깨끗한 샌드박스 또는 되돌릴 수 있는 테스트 계정을 사용한다.
3. **독립된 채점**: 모델의 자기평가가 아니라 테스트·쿼리·규칙·사람 검토로 결과를 판정한다.

예를 들어 “고객의 배송지 변경” 태스크라면 프롬프트만 저장해서는 부족하다. 주문 테이블의 초기 레코드, 허용된 고객 식별 정보, 변경 뒤 기대되는 행, 다른 주문이 바뀌면 안 된다는 불변조건까지 버전 관리해야 한다. 이때 에이전트의 장황한 설명은 디버깅 자료가 될 수 있지만 합격 판정의 근거는 아니다.

## 실패 사례는 곧 평가 데이터가 된다

처음부터 거대한 벤치마크를 만들 필요는 없다. 운영 중 발견한 실패 하나를 재현 가능한 태스크로 바꾸는 편이 더 가치 있다. Promptfoo의 문서도 핵심 사용 사례와 실패 모드에서 테스트를 정의하고, 결과와 피드백이 쌓이면 사례를 계속 확장하는 흐름을 권한다. [자료 2](https://www.promptfoo.dev/docs/intro/)

좋은 실패 사례에는 “정답”뿐 아니라 실패의 경계가 있다. 가령 문서 검색 에이전트라면 다음을 함께 저장한다.

- 질문과 당시 허용된 문서 집합
- 정답에 필요한 근거 문서와 인용 위치
- 그럴듯하지만 오래됐거나 권한 밖인 함정 문서
- 인용 없이 단정하면 실패라는 판정 규칙

이렇게 쌓인 태스크는 프롬프트 변경, 모델 교체, 도구 업데이트가 이전에 막았던 오류를 되살리는지 확인하는 회귀 테스트가 된다.

## 반복 실행과 추적을 기본값으로

에이전트 출력은 확률적이다. 단 한 번의 통과는 우연일 수 있으므로, 위험하거나 비용이 큰 경로는 여러 번 실행해 통과율과 실패 양상을 함께 본다. 각 실행에는 모델·프롬프트·도구 버전, 입력, 환경 이미지, 도구 호출, 최종 채점 결과를 남긴다. 그래야 다음 주의 실패가 모델 변경 때문인지 데이터 변경 때문인지 분리할 수 있다.

Harbor도 에이전트 평가·최적화를 위해 샌드박스 태스크를 명세하는 프레임워크로 자신을 소개한다. [자료 3](https://www.harborframework.com/) 도구 선택은 바뀔 수 있지만, **격리된 태스크 → 외부 상태 검증 → 반복 가능한 로그**라는 구조는 오래 남는다.

오늘 바로 시작한다면 최근 실제 장애 하나를 고르고, 성공 상태를 테스트 코드나 쿼리로 적은 뒤, 같은 조건에서 5회 실행해 보자. 점수보다 먼저 봐야 할 것은 “어떤 실패가 반복되는가”다. 그 목록이 곧 제품의 신뢰성 로드맵이 된다.

## 출처

- Medium 화두: Sarathc, [How to Build an Eval Harness for AI Agents Before OpenAI’s Evals API Shuts Down](https://medium.com/@sarathc225/how-to-build-an-eval-harness-for-ai-agents-before-openais-evals-api-shuts-down-nov-30-2026-b98bcceb8697). 검색 확인일 2026-11-30.
- 자료 1: UK AI Security Institute & Meridian Labs, [Inspect: an open-source framework for large language model evaluations](https://inspect.aisi.org.uk/).
- 자료 2: Promptfoo, [Intro: evaluating and red-teaming LLM apps](https://www.promptfoo.dev/docs/intro/).
- 자료 3: Harbor, [evaluate agents in sandboxed environments](https://www.harborframework.com/).

이미지: 내장 imagegen으로 생성한 개념 일러스트이며, 특정 제품의 화면이나 실측 결과가 아니다.

생성 프롬프트: Use case: stylized-concept. Asset type: wide hero illustration for a Korean technology blog post. Primary request: illustrate a robust evaluation harness for AI agents: a small autonomous agent in a contained glass sandbox runs a task, produces a trace card, and is checked by an automated scoring panel with a green checkmark. Style/medium: polished tactile 3D editorial illustration. Constraints: no words, no logos, no watermark, no fake charts.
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
